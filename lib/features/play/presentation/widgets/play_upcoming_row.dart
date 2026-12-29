import 'package:dabbler/features/explore/presentation/widgets/upcoming_rail.dart';
import 'package:dabbler/features/play/presentation/providers/play_filters.dart';
import 'package:dabbler/features/play/presentation/providers/play_upcoming.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// The Upcoming row over the Play list (KAN-1117).
class PlayUpcomingRow extends ConsumerWidget {
  const PlayUpcomingRow({super.key, required this.items, required this.now});

  final List<PlayItem> items;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Only the rail's tiles carry a distance.
    final distances = items.length > 1 && items.any((i) => i is PlayMeetup)
        ? ref.watch(playUpcomingDistancesProvider)
        : const <String, double>{};
    // The design colours each kind on its own cycle: games from the first
    // tint, meetups from the third.
    var game = 0, meetup = 2;
    return UpcomingRow(
      now: now,
      items: <UpcomingEvent>[
        for (final item in items)
          switch (item) {
            PlayGame(game: final g) => UpcomingEvent(
              id: g.id,
              title: g.title,
              toneIndex: game++,
              startAt: g.scheduledAt,
              endAt: g.endAt,
              place: g.venueName,
              distanceMeters: g.distanceMeters,
              onTap: () => context.push(RoutePaths.gameDetail(g.id)),
            ),
            PlayMeetup(meetup: final m) => UpcomingEvent(
              id: m.id,
              title: m.title ?? '',
              toneIndex: meetup++,
              startAt: m.startAt,
              endAt: m.endAt,
              // KAN-932: the edited meeting point wins over the venue's name.
              place: m.locationName ?? m.venueName ?? m.areaName,
              distanceMeters: distances[m.id],
              onTap: () => context.push(RoutePaths.meetupDetail(m.id)),
            ),
          },
      ],
    );
  }
}
