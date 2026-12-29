import 'package:flutter/foundation.dart';

/// What a history shows: everything, or the events of one box of its
/// dashboard (KAN-1119). The names are the `?filter=` values of
/// `/games/history` and `/classes/history`; other screens link to them.
enum HistoryFilter {
  all,
  organised,
  played,
  upcoming,
  missed,
  completed,
  paid,
  notPaid,
  everyonePaid,
  paymentMissing,
  cancelled;

  /// The filter called [name]; [all] for a missing or unknown one.
  static HistoryFilter parse(String? name) =>
      values.firstWhere((f) => f.name == name, orElse: () => HistoryFilter.all);
}

/// One game or class of a history, with the boxes that count it.
@immutable
class HistoryEvent<T> {
  const HistoryEvent({
    required this.id,
    required this.at,
    this.sportId,
    required this.item,
    required this.filters,
  });

  final String id;

  /// The start.
  final DateTime at;

  /// `sports.id`.
  final String? sportId;
  final T item;

  /// Every box this event is in, [HistoryFilter.all] left out.
  final Set<HistoryFilter> filters;

  bool get upcoming => filters.contains(HistoryFilter.upcoming);
}

/// The events of [filter], newest first. A box's number is the length of this
/// list, so the two can never differ.
List<HistoryEvent<T>> historyEventsIn<T>(
  List<HistoryEvent<T>> events,
  HistoryFilter filter,
) => <HistoryEvent<T>>[
  for (final e in events)
    if (filter == HistoryFilter.all || e.filters.contains(filter)) e,
]..sort((a, b) => b.at.compareTo(a.at));

/// The events of the sport [sportId], or all of them when it is null. The boxes'
/// numbers and the list both start from these.
List<HistoryEvent<T>> historyEventsOf<T>(
  List<HistoryEvent<T>> events,
  String? sportId,
) => sportId == null
    ? events
    : <HistoryEvent<T>>[
        for (final e in events)
          if (e.sportId == sportId) e,
      ];

/// Which of the viewer's sports, [mine], can narrow [events]: the ones with an
/// event, in the order of [mine]. None when every event is of one sport.
List<String> historySportsIn<T>(
  List<HistoryEvent<T>> events,
  Iterable<String> mine,
) {
  final held = <String?>{for (final e in events) e.sportId};
  if (held.length < 2) return const <String>[];
  return <String>[
    for (final id in mine)
      if (held.contains(id)) id,
  ];
}

/// A heading over [events]: the coming ones ([day] null), or one day's.
typedef HistoryGroup<T> = ({DateTime? day, List<HistoryEvent<T>> events});

/// The whole history as the page lists it with no filter: the coming events,
/// soonest first, then the past and the cancelled ones by day, newest first.
List<HistoryGroup<T>> historyGroups<T>(List<HistoryEvent<T>> events) {
  final newest = historyEventsIn(events, HistoryFilter.all);
  final coming = <HistoryEvent<T>>[
    for (final e in newest.reversed)
      if (e.upcoming) e,
  ];
  final groups = <HistoryGroup<T>>[
    if (coming.isNotEmpty) (day: null, events: coming),
  ];
  for (final e in newest) {
    if (e.upcoming) continue;
    final day = DateTime(e.at.year, e.at.month, e.at.day);
    if (groups.isEmpty || groups.last.day != day) {
      groups.add((day: day, events: <HistoryEvent<T>>[]));
    }
    groups.last.events.add(e);
  }
  return groups;
}

/// Reads a whole list whose source answers [limit] rows at a time, one read
/// after another: [read] gets the cursor, null for the first page. Rows come
/// newest first, or soonest first when [ascending]. What [read] throws passes
/// through.
Future<List<T>> readWholeHistory<T>({
  required Future<List<T>> Function(DateTime? before) read,
  required String Function(T row) idOf,
  required DateTime Function(T row) startOf,
  required int limit,
  bool ascending = false,
}) async {
  final byId = <String, T>{};
  DateTime? cursor;
  while (true) {
    final rows = await read(cursor);
    for (final r in rows) {
      byId.putIfAbsent(idOf(r), () => r);
    }
    final next = historyCursor(
      <DateTime>[for (final r in rows) startOf(r)],
      limit,
      cursor,
      ascending: ascending,
    );
    if (next == null) return byId.values.toList();
    cursor = next;
  }
}

/// The cursor after a page of [starts] read with [limit] rows from [before];
/// null when the page came back short. One second back over the last start, so
/// a row sharing that start time with the page's end is not skipped; if the
/// whole page shares it, the last start itself, to move on.
DateTime? historyCursor(
  List<DateTime> starts,
  int limit,
  DateTime? before, {
  bool ascending = false,
}) {
  if (starts.length < limit) return null;
  final last = starts.last;
  final overlap = last.copyWith(second: last.second + (ascending ? -1 : 1));
  return overlap == before ? last : overlap;
}
