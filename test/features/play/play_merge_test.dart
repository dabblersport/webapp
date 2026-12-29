// KAN-1090: the Play list's merge order, per-type filters and sport union.

import 'package:dabbler/features/games/data/models/nearby_game_model.dart';
import 'package:dabbler/features/games/presentation/providers/nearby_games_provider.dart';
import 'package:dabbler/features/meetups/domain/models/meetup_models.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_filters.dart';
import 'package:dabbler/features/play/presentation/providers/play_filters.dart';
import 'package:dabbler/features/play/presentation/screens/play_screen.dart';
import 'package:flutter_test/flutter_test.dart';

final DateTime _t0 = DateTime(2026, 12, 21, 10);

NearbyGameModel _g(String id, int h, {double d = 0, int? min, int? max}) =>
    NearbyGameModel(
      id: id,
      title: id,
      scheduledAt: _t0.add(Duration(hours: h)),
      status: 'upcoming',
      distanceMeters: d,
      minSkill: min,
      maxSkill: max,
      isPublic: true,
    );

MeetupListItem _m(String id, int h) => MeetupListItem(
  id: id,
  title: id,
  startAt: _t0.add(Duration(hours: h)),
);

void main() {
  test('games and meetups merge by start time', () {
    final out = mergePlayItems(
      games: [_g('g3', 3), _g('g1', 1)],
      meetups: [_m('m2', 2), _m('m4', 4)],
    );
    expect(out.map((e) => e.id), ['g1', 'm2', 'g3', 'm4']);
    expect(out[0], isA<PlayGame>());
    expect(out[1], isA<PlayMeetup>());
  });

  test('nearest orders by distance, unknown distances last', () {
    final out = mergePlayItems(
      games: [_g('g1', 1, d: 900), _g('g2', 2)],
      meetups: [_m('m1', 3)],
      meetupDistances: {'m1': 300},
      sort: PlaySort.nearest,
    );
    expect(out.map((e) => e.id), ['m1', 'g1', 'g2']);
  });

  // KAN-1092: the `Play · filters` frame's "Lowest price" sort. Meetups carry
  // no price in the list, so they follow the priced games, by time.
  test('lowest price orders priced games first, unknown prices last', () {
    NearbyGameModel priced(String id, int h, double? p) => NearbyGameModel(
      id: id,
      title: id,
      scheduledAt: _t0.add(Duration(hours: h)),
      status: 'upcoming',
      distanceMeters: 0,
      isPublic: true,
      priceAed: p,
    );
    final out = mergePlayItems(
      games: [priced('g1', 1, 80), priced('g2', 2, 0), priced('g3', 3, null)],
      meetups: [_m('m1', 0)],
      sort: PlaySort.lowestPrice,
    );
    expect(out.map((e) => e.id), ['g2', 'g1', 'm1', 'g3']);
  });

  test('games after the last loaded meetup wait while meetups have more', () {
    final games = [_g('g1', 1), _g('g9', 9)];
    final meetups = [_m('m2', 2), _m('m5', 5)];
    expect(
      mergePlayItems(
        games: games,
        meetups: meetups,
        meetupsHaveMore: true,
      ).map((e) => e.id),
      ['g1', 'm2', 'm5'],
    );
    expect(mergePlayItems(games: games, meetups: meetups).map((e) => e.id), [
      'g1',
      'm2',
      'm5',
      'g9',
    ]);
  });

  test('skill narrows games only; date applies to games', () {
    final g = _g('g', 1, min: 7, max: 10);
    expect(
      playGamePasses(
        g,
        date: GamesDateFilter.any,
        skill: GamesSkillFilter.beginner,
        now: _t0,
      ),
      isFalse,
    );
    expect(
      playGamePasses(
        g,
        date: GamesDateFilter.today,
        skill: GamesSkillFilter.advanced,
        now: _t0,
      ),
      isTrue,
    );
    expect(
      playGamePasses(
        g,
        date: GamesDateFilter.tomorrow,
        skill: GamesSkillFilter.any,
        now: _t0,
      ),
      isFalse,
    );
  });

  test('the shared date maps onto the meetup date filter', () {
    expect(meetupDateFor(GamesDateFilter.any), isNull);
    expect(meetupDateFor(GamesDateFilter.today), MeetupDateFilter.today);
    expect(meetupDateFor(GamesDateFilter.thisWeek), MeetupDateFilter.thisWeek);
  });

  test('sport chips are the union of game and meetup sports', () {
    final tabs = unionPlaySports(
      gameSports: [(id: 'a', label: 'Football'), (id: 'b', label: 'Padel')],
      meetupSports: [(id: 'b', label: 'Padel'), (id: 'c', label: 'Running')],
    );
    expect(tabs.map((t) => t.id), ['a', 'b', 'c']);
    expect(
      [for (final t in tabs) (t.games, t.meetups)],
      [(true, false), (true, true), (false, true)],
    );
  });
}
