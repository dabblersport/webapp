// KAN-1090: the Play tab's filters and the merge of games and meetups into one
// list ordered by start time. Pure where it can be, so the ordering and the
// per-type filters are tested without a widget.

import 'package:dabbler/features/games/data/models/nearby_game_model.dart';
import 'package:dabbler/features/games/presentation/providers/nearby_games_provider.dart';
import 'package:dabbler/features/meetups/domain/models/meetup_models.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_filters.dart';
import 'package:dabbler/features/location/presentation/widgets/nearby_filter_chips.dart'
    show kNearbyRadiusPresets;
import 'package:dabbler/features/location/providers/active_location_provider.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How Play orders its list. Null (the default) is [soonest].
enum PlaySort { soonest, nearest, lowestPrice }

/// Shared: the date window (games' enum, `any` is no filter).
final playDateProvider = StateProvider<GamesDateFilter>(
  (ref) => GamesDateFilter.any,
);

/// Shared: whether the distance filter is on, and its radius in metres.
final playNearbyProvider = StateProvider<bool>((ref) => false);
final playRadiusProvider = StateProvider<int>(
  (ref) => kNearbyRadiusPresets.last,
);

/// Shared: the chosen sort; null is starting soonest.
final playSortProvider = StateProvider<PlaySort?>((ref) => null);

/// Games only: the skill tier.
final playSkillProvider = StateProvider<GamesSkillFilter>(
  (ref) => GamesSkillFilter.any,
);

/// Meetups only: true indoor, false outdoor, null both.
final playIndoorProvider = StateProvider<bool?>((ref) => null);

/// How far Play looks for meetup distances when "Nearest" sorts at any
/// distance: wide enough to cover a whole emirate.
const int kPlayNearestMeetupReach = 100000;

/// Play's meetup distances by id, and whether they are complete: the nearby
/// query answered for Play's own radius (the distance chip on), so a meetup
/// missing from it is outside that radius. Empty without a ready location.
final playMeetupDistancesProvider =
    Provider<({Map<String, double> distances, bool complete})>((ref) {
      const none = (distances: <String, double>{}, complete: false);
      final nearby = ref.watch(playNearbyProvider);
      final nearest = ref.watch(playSortProvider) == PlaySort.nearest;
      if (!nearby && !nearest) return none;
      final loc = ref.watch(activeLocationProvider).valueOrNull;
      if (loc is! ActiveLocationReady) return none;
      final radius = nearby
          ? ref.watch(playRadiusProvider)
          : kPlayNearestMeetupReach;
      final rows = ref
          .watch(
            nearbyMeetupsProvider(
              NearbyMeetupsQuery(
                loc.location.lat,
                loc.location.lng,
                radius.toDouble(),
              ),
            ),
          )
          .valueOrNull;
      if (rows == null) return none;
      return (
        distances: <String, double>{
          for (final n in rows)
            if (n.distanceM != null) n.id: n.distanceM!,
        },
        complete: nearby,
      );
    });

/// Clears every Play filter.
void resetPlayFilters(WidgetRef ref) {
  ref.read(playDateProvider.notifier).state = GamesDateFilter.any;
  ref.read(playNearbyProvider.notifier).state = false;
  ref.read(playSortProvider.notifier).state = null;
  ref.read(playSkillProvider.notifier).state = GamesSkillFilter.any;
  ref.read(playIndoorProvider.notifier).state = null;
}

/// The meetup date window matching [f]; null for `any`.
MeetupDateFilter? meetupDateFor(GamesDateFilter f) => switch (f) {
  GamesDateFilter.any => null,
  GamesDateFilter.today => MeetupDateFilter.today,
  GamesDateFilter.tomorrow => MeetupDateFilter.tomorrow,
  GamesDateFilter.thisWeek => MeetupDateFilter.thisWeek,
  GamesDateFilter.thisWeekend => MeetupDateFilter.thisWeekend,
};

/// One row of the Play list: a game or a meetup, keeping its own card.
sealed class PlayItem {
  const PlayItem();
  String get id;
  DateTime? get startAt;
  double? get distanceMeters;

  /// The price per player in AED, or null when unknown (every meetup: the
  /// meetup list carries no price).
  double? get priceAed => null;
}

class PlayGame extends PlayItem {
  const PlayGame(this.game);
  final NearbyGameModel game;
  @override
  String get id => game.id;
  @override
  DateTime? get startAt => game.scheduledAt;
  @override
  double? get distanceMeters =>
      game.distanceMeters > 0 ? game.distanceMeters : null;
  @override
  double? get priceAed => game.priceAed;
}

class PlayMeetup extends PlayItem {
  const PlayMeetup(this.meetup, {this.distance});
  final MeetupListItem meetup;
  final double? distance;
  @override
  String get id => meetup.id;
  @override
  DateTime? get startAt => meetup.startAt;
  @override
  double? get distanceMeters => distance;
}

/// Whether a game survives Play's filters: never ended or cancelled, in the
/// date window, and (games only) in the skill tier.
bool playGamePasses(
  NearbyGameModel g, {
  required GamesDateFilter date,
  required GamesSkillFilter skill,
  required DateTime now,
}) {
  if (g.status == 'ended' || g.status == 'cancelled') return false;
  if (!skill.matches(g.minSkill, g.maxSkill)) return false;
  return date.matches(g.scheduledAt, now);
}

int _bySoonest(PlayItem a, PlayItem b) {
  final x = a.startAt, y = b.startAt;
  if (x == null) return y == null ? 0 : 1;
  if (y == null) return -1;
  return x.compareTo(y);
}

/// Merges [games] and [meetups] into one list, by start time (or by distance
/// under [PlaySort.nearest], or by price under [PlaySort.lowestPrice]; unknown
/// distances or prices last, then by time). Games and
/// meetups with the same id are kept apart by type.
///
/// [meetupsHaveMore]: the meetups list is paged and more pages exist. Games
/// that start after the last loaded meetup then wait for "Load more", so the
/// merged order never jumps back in time once the next page arrives.
List<PlayItem> mergePlayItems({
  required List<NearbyGameModel> games,
  required List<MeetupListItem> meetups,
  Map<String, double> meetupDistances = const <String, double>{},
  PlaySort sort = PlaySort.soonest,
  bool meetupsHaveMore = false,
}) {
  final seen = <String>{};
  final gameItems = <PlayItem>[
    for (final g in games)
      if (seen.add(g.id)) PlayGame(g),
  ];
  final meetupItems = <PlayItem>[
    for (final m in meetups) PlayMeetup(m, distance: meetupDistances[m.id]),
  ];
  var keptGames = gameItems;
  if (sort == PlaySort.soonest && meetupsHaveMore && meetups.isNotEmpty) {
    final last = meetups
        .map((m) => m.startAt)
        .reduce((a, b) => a.isAfter(b) ? a : b);
    keptGames = [
      for (final g in gameItems)
        if (g.startAt == null || !g.startAt!.isAfter(last)) g,
    ];
  }
  final out = <PlayItem>[...keptGames, ...meetupItems];
  out.sort((a, b) {
    if (sort == PlaySort.nearest) {
      final da = a.distanceMeters, db = b.distanceMeters;
      if (da != null && db != null && da != db) return da.compareTo(db);
      if (da != null && db == null) return -1;
      if (da == null && db != null) return 1;
    }
    if (sort == PlaySort.lowestPrice) {
      final pa = a.priceAed, pb = b.priceAed;
      if (pa != null && pb != null && pa != pb) return pa.compareTo(pb);
      if (pa != null && pb == null) return -1;
      if (pa == null && pb != null) return 1;
    }
    return _bySoonest(a, b);
  });
  return out;
}
