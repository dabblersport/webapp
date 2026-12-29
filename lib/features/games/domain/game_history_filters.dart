import 'package:dabbler/features/explore/domain/history_record.dart';
import 'package:dabbler/features/games/data/models/nearby_game_model.dart';

/// The boxes of Games history that count [game] at [now] (KAN-1119).
///
/// A Partner's history holds the games they organised, so it knows nothing of
/// playing. A cancelled game is in Cancelled alone. [missed]: the viewer's
/// confirmed outcome is a no-show.
Set<HistoryFilter> gameHistoryFilters(
  NearbyGameModel game, {
  required DateTime now,
  required bool partner,
  bool missed = false,
}) {
  final cancelled = game.status == 'cancelled';
  final start = game.scheduledAt;
  final end = game.endAt ?? start;
  final ended = end != null && !end.isAfter(now);
  final started = start != null && !start.isAfter(now);
  final took = !partner && game.isJoined && !cancelled;
  return <HistoryFilter>{
    if (!partner && game.isCreated && !cancelled) HistoryFilter.organised,
    if (cancelled) HistoryFilter.cancelled,
    if (!cancelled && !ended) HistoryFilter.upcoming,
    if (!cancelled && ended) HistoryFilter.completed,
    if (took && missed) HistoryFilter.missed,
    if (took && !missed && (started || ended)) HistoryFilter.played,
  };
}

/// The status a game's card carries, out of its [filters]: Cancelled, then
/// Missed, Played, and Completed for one organised but not played. Null for a
/// coming game.
HistoryFilter? gameHistoryStatus(Set<HistoryFilter> filters) {
  const order = <HistoryFilter>[
    HistoryFilter.cancelled,
    HistoryFilter.missed,
    HistoryFilter.upcoming,
    HistoryFilter.played,
    HistoryFilter.completed,
  ];
  for (final f in order) {
    if (filters.contains(f)) return f == HistoryFilter.upcoming ? null : f;
  }
  return null;
}
