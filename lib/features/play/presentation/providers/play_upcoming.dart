// KAN-1117: the Upcoming row of Play (`Listings.dc.html`): the viewer's own
// coming games and meetups, soonest first.

import 'package:dabbler/core/config/feature_flags.dart';
import 'package:dabbler/features/games/presentation/providers/nearby_games_provider.dart';
import 'package:dabbler/features/location/providers/active_location_provider.dart';
import 'package:dabbler/features/meetups/domain/models/meetup_models.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_filters.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_providers.dart';
import 'package:dabbler/features/play/presentation/providers/play_filters.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The row's items on [sportId]'s tab (null: the All tab, every sport of the
/// viewer's own). Null until both reads have answered, so an item never shows
/// in the list first and then jumps to the row. A read that failed gives
/// nothing: its items stay in the list below. Play's filters do not narrow it.
final playUpcomingProvider = Provider.autoDispose
    .family<List<PlayItem>?, String?>((ref, sportId) {
      final games = ref.watch(myPinnedGamesProvider(sportId));
      final meetups = FeatureFlags.enableMeetups
          ? ref.watch(myUpcomingMeetupsProvider(sportId))
          : const AsyncValue<List<MeetupListItem>>.data(<MeetupListItem>[]);
      bool waits(AsyncValue<Object?> v) => !v.hasValue && !v.hasError;
      if (waits(games) || waits(meetups)) return null;
      final now = ref.watch(meetupClockProvider)();
      // A kept answer can be older than the end of what it lists.
      bool ahead(DateTime? start, DateTime? end) =>
          (end ?? start)?.isAfter(now) ?? true;
      return mergePlayItems(
        games: [
          for (final g in games.valueOrNull ?? const [])
            if (g.status != 'ended' &&
                g.status != 'cancelled' &&
                ahead(g.scheduledAt, g.endAt))
              g,
        ],
        meetups: [
          for (final m in meetups.valueOrNull ?? const <MeetupListItem>[])
            if (!m.isCancelled && ahead(m.startAt, m.endAt)) m,
        ],
      );
    });

/// How far each meetup of the row is, by id; empty without a location. Read
/// apart from the filters' own distances, which only run while one is on.
final playUpcomingDistancesProvider = Provider.autoDispose<Map<String, double>>(
  (ref) {
    final at = ref.watch(activeLocationProvider).valueOrNull;
    if (at is! ActiveLocationReady) return const <String, double>{};
    final rows = ref
        .watch(
          nearbyMeetupsProvider(
            NearbyMeetupsQuery(
              at.location.lat,
              at.location.lng,
              kPlayNearestMeetupReach.toDouble(),
            ),
          ),
        )
        .valueOrNull;
    return <String, double>{
      for (final n in rows ?? const <NearbyMeetup>[]) n.id: ?n.distanceM,
    };
  },
);
