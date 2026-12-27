// KAN-1116: the Upcoming row of the Classes page and the Classes history
// screen: what they read, what they hold, where they lead, and how they fail.

import 'package:dabbler/app/routes/classes_routes.dart';
import 'package:dabbler/core/navigation/back_or_tab.dart';
import 'package:dabbler/features/classes/presentation/providers/classes_providers.dart';
import 'package:dabbler/features/classes/presentation/screens/class_history_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/classes_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/my_classes_screen.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_upcoming_row.dart';
import 'package:dabbler/features/classes/presentation/widgets/my_class_tile.dart';
import 'package:dabbler/features/explore/providers/history_list.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'class_history_support.dart';
import 'classes_harness.dart';

final _soon = DateTime(2026, 1, 5, 18);
final _later = DateTime(2026, 1, 7, 19, 30);

GoRouter _router(String at) => GoRouter(
  initialLocation: at,
  routes: <RouteBase>[
    GoRoute(
      path: RoutePaths.classes,
      builder: (_, __) => const ClassesScreen(),
    ),
    GoRoute(
      path: RoutePaths.classHistory,
      builder: (_, __) => const ClassHistoryScreen(),
    ),
    GoRoute(
      path: RoutePaths.myClasses,
      builder: (_, __) => const MyClassesScreen(),
    ),
    GoRoute(
      path: '/classes/:id',
      builder: (_, s) => Text('DETAIL ${s.pathParameters['id']}'),
    ),
    GoRoute(
      path: '/classes/:id/manage',
      builder: (_, s) => Text('MANAGE ${s.pathParameters['id']}'),
    ),
  ],
);

Future<GoRouter> _pump(
  WidgetTester tester,
  HistoryDs ds, {
  String at = RoutePaths.classes,
  bool partner = false,
  bool personaPending = false,
  Size size = const Size(393, 1400),
}) async {
  final router = _router(at);
  addTearDown(router.dispose);
  await pumpClasses(
    tester,
    const SizedBox.shrink(),
    ds,
    router: router,
    partner: partner,
    personaPending: personaPending,
    now: kFrameNow,
    size: size,
  );
  return router;
}

List<DabblerCardUpcoming> _tiles(WidgetTester tester) => tester
    .widgetList<DabblerCardUpcoming>(find.byType(DabblerCardUpcoming))
    .toList();

String _tag(DabblerCardUpcoming t) => t.tag!.label;

void main() {
  group('the Upcoming row', () {
    testWidgets('none: no row at all', (tester) async {
      await _pump(tester, listDs(false));
      expect(find.byKey(ClassUpcomingRow.rowKey), findsNothing);
      expect(find.text('Upcoming'), findsNothing);
      // The waitlisted and the cancelled class are the list's.
      expect(find.text('Padel Fundamentals'), findsOneWidget);
    });

    testWidgets('one: the date-first tile, out of the list below', (
      tester,
    ) async {
      final ds = listDs(false);
      ds.my['booked:upcoming']!.add(junior(false, _soon, my: 'booked'));
      await _pump(tester, ds);
      final tile = _tiles(tester).single;
      expect(tile.rail, isFalse);
      expect((tile.month, tile.day), ('JAN', '5'));
      expect((tile.countdownValue, tile.countdownUnit), ('8', 'hours'));
      expect(_tag(tile), 'Booked');
      expect(find.text('Junior Football Skills'), findsOneWidget);
    });

    testWidgets('several: a partner sees hosted and booked, soonest first', (
      tester,
    ) async {
      final ds = listDs(false);
      ds.my['booked:upcoming']!.insert(
        0,
        hoops(false, _soon.add(const Duration(hours: 1)), my: 'booked'),
      );
      ds.my['hosting:upcoming'] = <Map<String, dynamic>>[
        junior(false, _soon),
        kids(false, _later, id: 'k9', status: 'open'),
        kids(false, _soon, id: 'k10', status: 'cancelled'),
      ];
      await _pump(tester, ds, partner: true);
      final tiles = _tiles(tester);
      expect(tiles.every((t) => t.rail), isTrue);
      expect(tiles.map((t) => t.title), <String>[
        'Junior Football Skills',
        'Basketball Shooting Clinic',
        'Kids football, ages 10–14',
      ]);
      expect(tiles.map(_tag), <String>['Hosting', 'Booked', 'Hosting']);
      expect(tiles.map((t) => t.tone), DabblerCardUpcomingTone.values);
    });

    testWidgets('a class both hosted and booked shows once, as Hosting', (
      tester,
    ) async {
      final ds = listDs(false);
      ds.my['booked:upcoming'] = [junior(false, _soon, my: 'booked')];
      ds.my['hosting:upcoming'] = [junior(false, _soon)];
      await _pump(tester, ds, partner: true);
      expect(_tag(_tiles(tester).single), 'Hosting');
    });

    testWidgets('a contributor never reads hosted classes', (tester) async {
      final ds = listDs(false);
      await _pump(tester, ds);
      expect(ds.reads.map((r) => r.$1).toSet(), {'booked'});
    });

    testWidgets('a hosted tile opens its management, a booked one its page', (
      tester,
    ) async {
      final ds = listDs(false);
      ds.my['booked:upcoming']!.insert(
        0,
        swim(false, DateTime(2026, 1, 6, 8), my: 'booked'),
      );
      ds.my['hosting:upcoming'] = [junior(false, _soon)];
      final router = await _pump(tester, ds, partner: true);
      await tester.tap(find.text('Junior Football Skills'));
      await settle(tester);
      expect(find.text('MANAGE junior'), findsOneWidget);
      router.go(RoutePaths.classes);
      await settle(tester);
      final booked = find.descendant(
        of: find.byKey(ClassUpcomingRow.rowKey),
        matching: find.text('Adult Learn-to-Swim'),
      );
      await tester.ensureVisible(booked);
      await tester.tap(booked);
      await settle(tester);
      expect(find.text('DETAIL swim'), findsOneWidget);
    });

    testWidgets('its read failing leaves the page as it is', (tester) async {
      final ds = listDs(false)..fails = (_, __, ___) => true;
      await _pump(tester, ds);
      expect(find.byKey(ClassUpcomingRow.rowKey), findsNothing);
      expect(find.text('Junior Football Skills'), findsOneWidget);
    });

    testWidgets('the calendar view has no row', (tester) async {
      final ds = listDs(false);
      ds.my['booked:upcoming'] = [junior(false, _soon, my: 'booked')];
      await _pump(tester, ds);
      ProviderScope.containerOf(
        tester.element(find.byType(ClassesScreen)),
      ).read(classesViewProvider.notifier).state = ClassesView.calendar;
      await settle(tester);
      expect(find.byKey(ClassUpcomingRow.rowKey), findsNothing);
      expect(find.bySemanticsLabel('History'), findsOneWidget);
    });
  });

  group('Classes history', () {
    testWidgets('the header button opens it, back returns to Classes', (
      tester,
    ) async {
      final router = await _pump(tester, historyDs(false), partner: true);
      await tester.tap(find.bySemanticsLabel('History'));
      await settle(tester);
      expect(find.text('Classes history'), findsOneWidget);
      await tester.tap(find.byType(DabblerPageHeaderButton));
      await settle(tester);
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        RoutePaths.classes,
      );
      expect(fallbackTabFor(RoutePaths.classHistory), RoutePaths.classes);
    });

    testWidgets('partner: Hosted manages, Attended opens the class', (
      tester,
    ) async {
      final router = await _pump(
        tester,
        historyDs(false),
        at: RoutePaths.classHistory,
        partner: true,
      );
      expect(find.text('Hosted'), findsOneWidget);
      expect(find.text('10/12'), findsOneWidget);
      expect(find.text('Cancelled by coach'), findsOneWidget);
      await tester.tap(find.text('Junior Football Skills'));
      await settle(tester);
      expect(find.text('MANAGE junior'), findsOneWidget);
      router.pop();
      await settle(tester);
      await tester.tap(find.text('Attended'));
      await settle(tester);
      expect(find.text('10/12'), findsNothing);
      await tester.tap(find.text('Adult Learn-to-Swim'));
      await settle(tester);
      expect(find.text('DETAIL swim'), findsOneWidget);
    });

    testWidgets('contributor: no tabs, attended classes only', (tester) async {
      final ds = historyDs(false);
      ds.my['booked:past']!.addAll(<Map<String, dynamic>>[
        tennis(false, DateTime(2025, 12, 28, 9)),
        padel(
          false,
          DateTime(2025, 12, 27, 9),
          id: 'waited',
          my: 'waitlisted',
          position: 1,
        ),
      ]);
      await _pump(tester, ds, at: RoutePaths.classHistory);
      expect(find.byType(DabblerTabs), findsNothing);
      expect(find.text('Adult Learn-to-Swim'), findsOneWidget);
      expect(find.text('Padel Fundamentals'), findsOneWidget);
      expect(find.text('Tennis: Match Play'), findsNothing);
      expect(ds.reads.map((r) => (r.$1, r.$2)).toSet(), {('booked', 'past')});
    });

    testWidgets('waits for the persona before it draws or reads', (
      tester,
    ) async {
      final ds = historyDs(false);
      await _pump(
        tester,
        ds,
        at: RoutePaths.classHistory,
        personaPending: true,
      );
      expect(find.byType(DabblerTabs), findsNothing);
      expect(ds.reads, isEmpty);
    });

    testWidgets('empty', (tester) async {
      await _pump(tester, HistoryDs(false), at: RoutePaths.classHistory);
      expect(find.text('No past classes yet'), findsOneWidget);
    });

    testWidgets('a failed read is an error with a retry, not empty', (
      tester,
    ) async {
      final ds = historyDs(false)..fails = (_, __, ___) => true;
      await _pump(tester, ds, at: RoutePaths.classHistory);
      expect(find.text('No past classes yet'), findsNothing);
      ds.fails = (_, __, ___) => false;
      await tester.tap(find.text('Try again'));
      await settle(tester);
      expect(find.text('Adult Learn-to-Swim'), findsOneWidget);
    });

    testWidgets('pages back in time, and retries a page that failed', (
      tester,
    ) async {
      final ds = HistoryDs(false);
      ds.my['booked:past'] = <Map<String, dynamic>>[
        for (var i = 0; i < 40; i++)
          swim(
            false,
            // Rows 29 and 30 start together, across the page's end.
            DateTime(2026, 1, 4, 8).subtract(Duration(days: i == 30 ? 29 : i)),
            id: 's$i',
            my: 'booked',
            status: 'ended',
          ),
      ];
      ds.fails = (_, __, before) => before != null;
      await _pump(tester, ds, at: RoutePaths.classHistory);
      expect(ds.reads, hasLength(1));
      final list = find.byType(Scrollable).last;
      await tester.scrollUntilVisible(
        find.text('Try again'),
        900,
        scrollable: list,
        maxScrolls: 60,
      );
      await settle(tester);
      expect(ds.reads, hasLength(2));
      expect(ds.reads.last.$3, DateTime(2025, 12, 6, 8, 0, 1));
      ds.fails = (_, __, ___) => false;
      await tester.ensureVisible(find.text('Try again'));
      await settle(tester);
      await tester.tap(find.text('Try again'));
      await settle(tester);
      await tester.scrollUntilVisible(
        find.byWidgetPredicate(
          (w) => w is MyClassTile && w.row.classId == 's39',
        ),
        900,
        scrollable: list,
        maxScrolls: 60,
      );
      expect(ds.reads, hasLength(3));
    });
  });

  test('the cursor overlaps by a second, moves on, and ends', () {
    final a = DateTime(2026, 1, 3, 8);
    final past = a.add(const Duration(seconds: 1));
    expect(historyCursor([a], 2, null), isNull);
    expect(historyCursor([a, a], 2, null), past);
    expect(historyCursor([a, a], 2, past), a);
  });

  testWidgets('an old link to My classes still opens it', (tester) async {
    await _pump(tester, historyDs(false), at: RoutePaths.myClasses);
    expect(find.byType(MyClassesScreen), findsOneWidget);
  });

  test('the history route is a page of its own, not a class id', () {
    expect((classHistoryRoute as GoRoute).path, RoutePaths.classHistory);
  });
}
