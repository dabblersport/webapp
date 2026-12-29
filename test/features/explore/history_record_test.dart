// KAN-1119: what a history's boxes count. A box's number is the length of the
// list it opens, for games and for classes, on both kinds of account.

import 'package:dabbler/features/classes/domain/class_history_filters.dart';
import 'package:dabbler/features/classes/domain/class_models.dart';
import 'package:dabbler/features/explore/domain/history_record.dart';
import 'package:dabbler/features/games/data/models/nearby_game_model.dart';
import 'package:dabbler/features/games/domain/game_history_filters.dart';
import 'package:flutter_test/flutter_test.dart';

final _now = DateTime(2026, 1, 5, 10);

NearbyGameModel _game({
  required Duration at,
  bool created = false,
  bool joined = false,
  bool cancelled = false,
}) => NearbyGameModel(
  id: 'g',
  title: 'G',
  scheduledAt: _now.add(at),
  endAt: _now.add(at + const Duration(minutes: 90)),
  status: cancelled ? 'cancelled' : 'any',
  distanceMeters: 0,
  isPublic: true,
  isCreated: created,
  isJoined: joined,
);

MyClassRow _class({
  Duration at = const Duration(days: -1),
  double? price = 60,
  bool? myPaid,
  int booked = 4,
  int paid = 4,
  String status = 'open',
}) => MyClassRow.fromJson(<String, dynamic>{
  'class_id': 'c',
  'title': 'C',
  'sport_id': 's',
  'sport_name_en': 'Padel',
  'start_at': _now.add(at).toUtc().toIso8601String(),
  'end_at': _now.add(at + const Duration(hours: 1)).toUtc().toIso8601String(),
  'capacity': 8,
  'booked_count': booked,
  'paid_count': paid,
  'my_paid': myPaid,
  'price_aed': price,
  'status': status,
});

HistoryEvent<int> _event(int i, DateTime at, Set<HistoryFilter> filters) =>
    HistoryEvent<int>(id: '$i', at: at, item: i, filters: filters);

void main() {
  const past = Duration(days: -1);
  const ahead = Duration(days: 1);

  group('games', () {
    Set<HistoryFilter> of(
      NearbyGameModel g, {
      bool partner = false,
      bool missed = false,
    }) => gameHistoryFilters(g, now: _now, partner: partner, missed: missed);

    test('a past game is played, missed, or only organised', () {
      final played = of(_game(at: past, joined: true));
      expect(played, {HistoryFilter.played, HistoryFilter.completed});
      expect(gameHistoryStatus(played), HistoryFilter.played);
      final missed = of(_game(at: past, joined: true), missed: true);
      expect(missed, {HistoryFilter.missed, HistoryFilter.completed});
      expect(gameHistoryStatus(missed), HistoryFilter.missed);
      final organised = of(_game(at: past, created: true));
      expect(organised, {HistoryFilter.organised, HistoryFilter.completed});
      expect(gameHistoryStatus(organised), HistoryFilter.completed);
      expect(of(_game(at: past, created: true, joined: true)), {
        HistoryFilter.organised,
        HistoryFilter.played,
        HistoryFilter.completed,
      });
    });

    test('a coming game is not played yet and has no status', () {
      final f = of(_game(at: ahead, created: true, joined: true));
      expect(f, {HistoryFilter.organised, HistoryFilter.upcoming});
      expect(gameHistoryStatus(f), isNull);
    });

    test('a game in play is coming and played', () {
      final f = of(_game(at: const Duration(minutes: -30), joined: true));
      expect(f, {HistoryFilter.upcoming, HistoryFilter.played});
      expect(gameHistoryStatus(f), isNull);
    });

    test('cancelled is in Cancelled alone, organised or not', () {
      for (final at in [past, ahead]) {
        final f = of(
          _game(at: at, created: true, joined: true, cancelled: true),
          missed: true,
        );
        expect(f, {HistoryFilter.cancelled});
        expect(gameHistoryStatus(f), HistoryFilter.cancelled);
      }
    });

    test('a partner: upcoming, completed, cancelled', () {
      Set<HistoryFilter> p(Duration at, {bool cancelled = false}) => of(
        _game(at: at, created: true, joined: true, cancelled: cancelled),
        partner: true,
      );
      expect(p(past), {HistoryFilter.completed});
      expect(p(ahead), {HistoryFilter.upcoming});
      expect(p(past, cancelled: true), {HistoryFilter.cancelled});
    });
  });

  group('classes', () {
    Set<HistoryFilter> of(MyClassRow r, {bool partner = false}) =>
        classHistoryFilters(r, now: _now, partner: partner);

    test('contributor: paid by their own booking', () {
      expect(of(_class(myPaid: true)), {
        HistoryFilter.completed,
        HistoryFilter.paid,
      });
      expect(of(_class(at: ahead, myPaid: false)), {
        HistoryFilter.upcoming,
        HistoryFilter.notPaid,
      });
    });

    test('partner: everyone paid, or a payment missing', () {
      expect(of(_class(), partner: true), {
        HistoryFilter.completed,
        HistoryFilter.everyonePaid,
      });
      expect(of(_class(at: ahead, paid: 3), partner: true), {
        HistoryFilter.upcoming,
        HistoryFilter.paymentMissing,
      });
    });

    test('free, cancelled and empty classes have no payment', () {
      for (final partner in [true, false]) {
        for (final price in [0.0, null]) {
          expect(of(_class(price: price, myPaid: false), partner: partner), {
            HistoryFilter.completed,
          });
        }
        expect(
          of(_class(status: 'cancelled', myPaid: false), partner: partner),
          {HistoryFilter.cancelled},
        );
      }
      expect(of(_class(booked: 0, paid: 0), partner: true), {
        HistoryFilter.completed,
      });
    });
  });

  test('coming first, soonest first; then days, newest first', () {
    DateTime d(int day, [int hour = 9]) => DateTime(2026, 1, day, hour);
    const up = {HistoryFilter.upcoming};
    const off = {HistoryFilter.cancelled};
    final events = <HistoryEvent<int>>[
      _event(1, d(2, 9), {HistoryFilter.completed}),
      _event(2, d(8), up),
      _event(3, d(6), up),
      // Cancelled and still ahead: under its day.
      _event(4, d(9), off),
      _event(5, d(2, 20), off),
    ];
    final groups = historyGroups(events);
    expect(groups.map((g) => g.day), [null, DateTime(2026, 1, 9), d(2, 0)]);
    expect(groups.map((g) => g.events.map((e) => e.item)), [
      [3, 2],
      [4],
      [5, 1],
    ]);
    expect(
      historyEventsIn(events, HistoryFilter.cancelled).map((e) => e.item),
      [4, 5],
    );
    expect(historyEventsIn(events, HistoryFilter.all), hasLength(5));
  });

  test('a sport is offered when the viewer has it, it has events and it is '
      'not the only one', () {
    HistoryEvent<int> of(int i, String? sport) => HistoryEvent<int>(
      id: '$i',
      at: DateTime(2026, 1, i),
      sportId: sport,
      item: i,
      filters: const {},
    );
    final events = [of(1, 'a'), of(2, 'b'), of(3, 'a'), of(4, 'x')];
    expect(historySportsIn(events, ['c', 'b', 'a']), ['b', 'a']);
    expect(historySportsIn(events, const []), isEmpty);
    expect(historySportsIn([of(1, 'a'), of(2, 'a')], ['a', 'b']), isEmpty);
    expect(historyEventsOf(events, 'a').map((e) => e.item), [1, 3]);
    expect(historyEventsOf(events, null), events);
  });

  test('a link names a box; anything else is All', () {
    expect(HistoryFilter.parse('notPaid'), HistoryFilter.notPaid);
    expect(HistoryFilter.parse('nope'), HistoryFilter.all);
    expect(HistoryFilter.parse(null), HistoryFilter.all);
  });

  group('reading it all', () {
    final starts = <DateTime>[
      for (var i = 0; i < 9; i++)
        // 3, 4 and 5 start together, across a page's end.
        DateTime(2026).add(Duration(days: i == 4 || i == 5 ? 3 : i)),
    ];

    for (final ascending in [true, false]) {
      test('page after page, nothing skipped or twice ($ascending)', () async {
        final rows =
            <(int, DateTime)>[for (final (i, s) in starts.indexed) (i, s)]
              ..sort(
                (a, b) =>
                    ascending ? a.$2.compareTo(b.$2) : b.$2.compareTo(a.$2),
              );
        var reads = 0;
        final all = await readWholeHistory<(int, DateTime)>(
          read: (c) async {
            reads++;
            return rows
                .where(
                  (r) =>
                      c == null ||
                      (ascending ? r.$2.isAfter(c) : r.$2.isBefore(c)),
                )
                .take(4)
                .toList();
          },
          idOf: (r) => '${r.$1}',
          startOf: (r) => r.$2,
          limit: 4,
          ascending: ascending,
        );
        expect(all.map((r) => r.$1).toSet(), {for (var i = 0; i < 9; i++) i});
        expect(all, hasLength(9));
        expect(reads, lessThan(6));
      });
    }

    test('the cursor overlaps by a second, moves on, and ends', () {
      final a = DateTime(2026, 1, 3, 8);
      final past = a.add(const Duration(seconds: 1));
      expect(historyCursor([a], 2, null), isNull);
      expect(historyCursor([a, a], 2, null), past);
      expect(historyCursor([a, a], 2, past), a);
      expect(
        historyCursor([a, a], 2, null, ascending: true),
        a.subtract(const Duration(seconds: 1)),
      );
    });
  });
}
