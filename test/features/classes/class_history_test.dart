// KAN-1116, KAN-1119: the Upcoming row of the Classes page and the Classes history
// screen: what they read, what they hold, where they lead, and how they fail.

import 'package:dabbler/app/routes/classes_routes.dart';
import 'package:dabbler/core/navigation/back_or_tab.dart';
import 'package:dabbler/features/classes/presentation/providers/classes_providers.dart';
import 'package:dabbler/features/classes/presentation/screens/class_history_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/classes_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/my_classes_screen.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_upcoming_row.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_history_card.dart';
import 'package:dabbler/features/explore/domain/history_record.dart';
import 'package:dabbler/features/explore/presentation/widgets/history_boxes.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'class_history_frames.dart';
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
      builder: (_, s) => ClassHistoryScreen(
        filter: HistoryFilter.parse(s.uri.queryParameters['filter']),
      ),
    ),
    GoRoute(
      path: RoutePaths.createClass,
      builder: (_, __) => const Text('CREATE'),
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
  Locale locale = const Locale('en'),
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
    mySports: kMySports,
    locale: locale,
    now: kFrameNow,
    size: size,
  );
  return router;
}

List<DabblerCardUpcoming> _tiles(WidgetTester tester) => tester
    .widgetList<DabblerCardUpcoming>(find.byType(DabblerCardUpcoming))
    .toList();

String _tag(DabblerCardUpcoming t) => t.tag!.label;

Future<GoRouter> _open(
  WidgetTester tester,
  HistoryDs ds, {
  bool partner = false,
  String? filter,
  double height = 1400,
}) => _pump(
  tester,
  ds,
  at: '${RoutePaths.classHistory}${filter == null ? '' : '?filter=$filter'}',
  partner: partner,
  size: Size(393, height),
);

/// The dashboard's numbers and words, in order.
List<(String, String)> _boxes(WidgetTester tester) => <(String, String)>[
  for (final t
      in tester.widget<DabblerStatGrid>(find.byType(DabblerStatGrid)).children)
    (t.value, t.label),
];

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
      final router = await _pump(tester, classHistoryDs(), partner: true);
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

    testWidgets('contributor: the frame\'s boxes, booked classes only', (
      tester,
    ) async {
      final ds = classHistoryDs();
      // A place on the waitlist that never came up is not history.
      ds.my['booked:past']!.add(
        frameHistoryClass(
          'waited',
          'padel',
          DateTime(2025, 1, 1, 9),
          my: 'waitlisted',
        ),
      );
      await _open(tester, ds);
      expect(_boxes(tester), <(String, String)>[
        ('14', 'All classes'),
        ('2', 'Upcoming'),
        ('10', 'Completed'),
        ('8', 'Paid'),
        ('3', 'Not paid'),
        ('2', 'Cancelled'),
      ]);
      expect(ds.reads.map((r) => (r.$1, r.$2)), [
        ('booked', 'upcoming'),
        ('booked', 'past'),
      ]);
      await tester.tap(find.text('Adult Learn-to-Swim').first);
      await settle(tester);
      expect(find.text('DETAIL u0'), findsOneWidget);
    });

    testWidgets('partner: the frame\'s boxes, a card opens its management', (
      tester,
    ) async {
      final ds = classHistoryDs();
      await _open(tester, ds, partner: true);
      expect(_boxes(tester), <(String, String)>[
        ('46', 'All classes'),
        ('2', 'Upcoming'),
        ('40', 'Completed'),
        ('33', 'Everyone paid'),
        ('6', 'Payment missing'),
        ('4', 'Cancelled'),
      ]);
      expect(ds.reads.map((r) => r.$1).toSet(), {'hosting'});
      await tester.tap(find.text('Junior Football Skills').first);
      await settle(tester);
      expect(find.text('MANAGE u0'), findsOneWidget);
    });

    for (final partner in <bool>[false, true]) {
      testWidgets('every box opens as many cards as it says '
          '(${partner ? 'partner' : 'contributor'})', (tester) async {
        await _open(tester, classHistoryDs(), partner: partner, height: 16000);
        int cards() => find.byType(ClassHistoryCard).evaluate().length;
        final boxes = tester
            .widget<DabblerStatGrid>(find.byType(DabblerStatGrid))
            .children;
        expect('${cards()}', boxes.first.value);
        for (final box in boxes.skip(1)) {
          await tester.tap(find.byKey(box.key!));
          await settle(tester);
          expect('${cards()}', box.value, reason: box.label);
          expect(
            tester
                .widgetList<ClassHistoryCard>(find.byType(ClassHistoryCard))
                .every((c) => c.showDay),
            isTrue,
          );
        }
      });
    }

    testWidgets('sport chips: numbers and cards of one sport at a time', (
      tester,
    ) async {
      final ds = classHistoryDs();
      await _open(tester, ds, height: 16000);
      List<(String, bool)> chips() => <(String, bool)>[
        for (final c in tester.widgetList<DabblerChip>(
          find.byType(DabblerChip),
        ))
          (c.label, c.selected),
      ];
      Future<void> tap(String name) async {
        await tester.tap(find.widgetWithText(DabblerChip, name));
        await settle(tester);
      }

      final whole = _boxes(tester);
      final reads = ds.reads.length;
      expect(chips(), [
        ('Padel', false),
        ('Basketball', false),
        ('Swimming', false),
      ]);
      for (final name in ['Padel', 'Basketball', 'Swimming']) {
        await tap(name);
        expect(chips().where((c) => c.$2).map((c) => c.$1), [name]);
        for (final box
            in tester
                .widget<DabblerStatGrid>(find.byType(DabblerStatGrid))
                .children) {
          if (box.key != HistoryBoxes.keyOf(HistoryFilter.all)) {
            await tester.tap(find.byKey(box.key!));
            await settle(tester);
          }
          final cards = tester
              .widgetList<ClassHistoryCard>(find.byType(ClassHistoryCard))
              .toList();
          expect('${cards.length}', box.value, reason: '$name ${box.label}');
          expect(cards.every((c) => c.event.item.sport.nameEn == name), isTrue);
        }
        await tester.tap(find.byKey(HistoryBoxes.keyOf(HistoryFilter.all)));
        await settle(tester);
      }
      await tap('Swimming');
      expect(chips().any((c) => c.$2), isFalse);
      expect(_boxes(tester), whole);
      expect(ds.reads, hasLength(reads));
    });

    for (final locale in locales) {
      testWidgets('a card names its sport, at 360 with a long name '
          '(${locale.languageCode})', (tester) async {
        final ar = locale.languageCode == 'ar';
        final ds = HistoryDs(ar)
          ..my['booked:past'] = <Map<String, dynamic>>[
            hoops(ar, DateTime(2026, 1, 2, 19), my: 'booked'),
            swim(ar, DateTime(2026, 1, 1, 8), my: 'booked')
              ..['sport_name_en'] = 'Synchronised open-water swimming'
              ..['sport_name_ar'] = 'السباحة التوقيعية في المياه المفتوحة',
          ];
        await _pump(
          tester,
          ds,
          at: '${RoutePaths.classHistory}?filter=completed',
          locale: locale,
          size: const Size(360, 1400),
        );
        final name = ar ? 'كرة السلة' : 'Basketball';
        expect(find.widgetWithText(DabblerListingTag, name), findsOneWidget);
        expect(
          find.widgetWithText(
            DabblerListingTag,
            ar
                ? 'السباحة التوقيعية في المياه المفتوحة'
                : 'Synchronised open-water swimming',
          ),
          findsOneWidget,
        );
        expect(
          tester
              .widgetList<DabblerCard>(find.byType(DabblerCard))
              .map((c) => c.semanticLabel)
              .whereType<String>()
              .where((s) => s.contains(', $name, ')),
          hasLength(1),
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('tags: paid or not, how many paid, none for a free class', (
      tester,
    ) async {
      Future<Map<String, List<String>>> tags({required bool partner}) async {
        await _open(tester, classHistoryDs(), partner: partner, height: 16000);
        final out = <String, List<String>>{
          for (final e in find.byType(ClassHistoryCard).evaluate())
            (e.widget as ClassHistoryCard).event.id: <String>[
              for (final t
                  in find
                      .descendant(
                        of: find.byWidget(e.widget),
                        matching: find.byType(DabblerListingTag),
                      )
                      .evaluate()
                      .skip(3))
                (t.widget as DabblerListingTag).label,
            ],
        };
        await tester.pumpWidget(const SizedBox.shrink());
        return out;
      }

      final mine = await tags(partner: false);
      expect(mine['u1'], ['Not paid']);
      expect(mine['c0'], ['Completed', 'Paid']);
      expect(mine['c3'], ['Completed']);
      expect(mine['c5'], ['Cancelled']);
      final hosted = await tags(partner: true);
      expect(hosted['u1'], ['6/8 paid']);
      expect(hosted['p1'], ['Completed', '6/8 paid']);
      expect(hosted['p4'], ['Cancelled']);
    });

    testWidgets('a link opens its box; one of the other account opens All', (
      tester,
    ) async {
      for (final (name, partner, title) in <(String, bool, String?)>[
        ('notPaid', false, 'Classes not paid'),
        ('everyonePaid', true, 'Everyone paid'),
        ('paid', true, null),
        ('organised', false, null),
      ]) {
        await _open(tester, classHistoryDs(), partner: partner, filter: name);
        expect(
          find.bySemanticsLabel('Clear filter'),
          title == null ? findsNothing : findsOneWidget,
          reason: name,
        );
        if (title != null) {
          expect(find.text(title), findsWidgets);
          await tester.tap(find.bySemanticsLabel('Clear filter'));
          await settle(tester);
          expect(find.bySemanticsLabel('Clear filter'), findsNothing);
        }
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });

    testWidgets('waits for the persona before it draws or reads', (
      tester,
    ) async {
      final ds = classHistoryDs();
      await _pump(
        tester,
        ds,
        at: RoutePaths.classHistory,
        personaPending: true,
      );
      expect(find.byType(DabblerStatGrid), findsNothing);
      expect(ds.reads, isEmpty);
    });

    testWidgets('empty: browse the classes, or create one', (tester) async {
      final router = await _pump(
        tester,
        HistoryDs(false),
        at: RoutePaths.classHistory,
      );
      expect(find.text('No classes yet'), findsOneWidget);
      expect(find.byType(DabblerStatGrid), findsNothing);
      await tester.tap(find.text('Browse classes'));
      await settle(tester);
      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        RoutePaths.classes,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await _open(tester, HistoryDs(false), partner: true);
      await tester.tap(find.text('Create class'));
      await settle(tester);
      expect(find.text('CREATE'), findsOneWidget);
    });

    testWidgets('a failed read is an error with a retry, not empty', (
      tester,
    ) async {
      final ds = classHistoryDs()..fails = (_, when, __) => when == 'past';
      await _open(tester, ds);
      expect(find.text('No classes yet'), findsNothing);
      expect(find.byType(DabblerStatGrid), findsNothing);
      ds.fails = (_, __, ___) => false;
      await tester.tap(find.text('Try again'));
      await settle(tester);
      expect(_boxes(tester).first, ('14', 'All classes'));
    });

    testWidgets('reads every page, and builds only the cards in view', (
      tester,
    ) async {
      final ds = HistoryDs(false);
      ds.my['booked:past'] = <Map<String, dynamic>>[
        for (var i = 0; i < 230; i++)
          frameHistoryClass(
            's$i',
            'swim',
            // Rows 99 and 100 start together, across the page's end.
            DateTime(2026, 1, 4, 8).subtract(Duration(days: i == 100 ? 99 : i)),
            my: 'booked',
            paid: true,
          ),
      ];
      await _open(tester, ds);
      expect(_boxes(tester).first, ('230', 'All classes'));
      expect(ds.reads, hasLength(4));
      expect(find.byType(ClassHistoryCard).evaluate().length, lessThan(20));
    });
  });

  testWidgets('an old link to My classes still opens it', (tester) async {
    await _pump(tester, classHistoryDs(), at: RoutePaths.myClasses);
    expect(find.byType(MyClassesScreen), findsOneWidget);
  });

  test('the history route is a page of its own, not a class id', () {
    expect((classHistoryRoute as GoRoute).path, RoutePaths.classHistory);
  });
}
