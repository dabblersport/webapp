// KAN-1103: whether Play has anything in a sport (the Classes tab's Join),
// and Play opening on the sport it was asked for.

import 'dart:async';

import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/games/data/models/nearby_game_model.dart';
import 'package:dabbler/features/games/presentation/providers/nearby_games_provider.dart';
import 'package:dabbler/features/location/providers/listing_city.dart';
import 'package:dabbler/features/meetups/domain/models/meetup_models.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_providers.dart';
import 'package:dabbler/features/play/presentation/providers/play_scope.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../meetups/meetup_screens_harness.dart' show meetupRow;

const _city = ListingCity('Dubai');

NearbyGameModel _game({String status = 'upcoming', String sport = 'Padel'}) =>
    NearbyGameModel(
      id: 'g1',
      title: 'G',
      sportName: sport,
      scheduledAt: DateTime.now().add(const Duration(hours: 3)),
      status: status,
      distanceMeters: 0,
      playerCount: 1,
      isPublic: true,
    );

Future<bool?> _has(
  String? sportId, {
  FutureOr<List<NearbyGameModel>> Function()? games,
  FutureOr<List<MeetupListItem>> Function()? meetups,
  bool cityMissing = false,
  bool cityPending = false,
  Set<String>? gameScope,
}) async {
  final c = ProviderContainer(
    overrides: [
      playScopeProvider.overrideWithValue(
        AsyncData(
          PlayScope(
            gameSports: const [Sport(id: 'padel', nameEn: 'Padel')],
            meetupSports: const [MeetupSport(id: 'run', nameEn: 'Running')],
            includeGames: true,
            includeMeetups: true,
            soloIds: const {'run'},
            gameScopeNames: gameScope,
          ),
        ),
      ),
      listingCityProvider.overrideWithValue(cityMissing ? null : _city),
      listingCityMissingProvider.overrideWithValue(cityMissing),
      listingCityPendingProvider.overrideWithValue(cityPending),
      listingCityAreaIdsProvider.overrideWith((ref, city) async => ['a1']),
      nearbyGamesProvider.overrideWith(
        (ref, p) async => await games?.call() ?? const <NearbyGameModel>[],
      ),
      meetupListProvider.overrideWith(
        (ref, id) async => await meetups?.call() ?? const <MeetupListItem>[],
      ),
    ],
  );
  addTearDown(c.dispose);
  c.listen(playHasUpcomingProvider(sportId), (_, __) {});
  await pumpEventQueue();
  return c.read(playHasUpcomingProvider(sportId));
}

void main() {
  test('an upcoming game counts, a cancelled one does not', () async {
    expect(await _has('padel', games: () => [_game()]), isTrue);
    expect(
      await _has('padel', games: () => [_game(status: 'cancelled')]),
      isFalse,
    );
    expect(await _has('padel'), isFalse);
  });

  test('a meetup counts only in the viewer\'s city, not cancelled', () async {
    expect(await _has('run', meetups: () => [meetupRow('m')]), isTrue);
    expect(
      await _has('run', meetups: () => [meetupRow('m', areaId: 'other')]),
      isFalse,
    );
    expect(
      await _has('run', meetups: () => [meetupRow('m', cancelled: true)]),
      isFalse,
    );
  });

  test('All: either type, inside the viewer\'s sports', () async {
    expect(await _has(null, meetups: () => [meetupRow('m')]), isTrue);
    expect(
      await _has(null, games: () => [_game()], gameScope: {'football'}),
      isFalse,
    );
  });

  test('a sport without a Play tab has nothing to join', () async {
    expect(await _has('golf', games: () => [_game()]), isFalse);
  });

  test('unknown while loading; no Join on failure or with no city', () async {
    final never = Completer<List<NearbyGameModel>>();
    expect(await _has('padel', games: () => never.future), isNull);
    expect(await _has('padel', cityPending: true), isNull);
    expect(await _has('padel', games: () => throw Exception('x')), isFalse);
    expect(
      await _has('padel', games: () => [_game()], cityMissing: true),
      isFalse,
    );
  });
}
