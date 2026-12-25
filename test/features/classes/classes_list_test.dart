import 'package:dabbler/features/classes/presentation/providers/classes_providers.dart';
import 'package:dabbler/features/classes/presentation/screens/classes_screen.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_calendar_view.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'classes_harness.dart';

FakeClassesDataSource _ds() =>
    FakeClassesDataSource()
      ..listRows = <Map<String, dynamic>>[
        classRow(
          id: 'c1',
          title: 'Padel Fundamentals',
          myStatus: 'waitlisted',
          spotsLeft: 0,
        ),
        classRow(
          id: 'c2',
          title: 'Junior Football Skills',
          courseId: 'co1',
          sessionIndex: 3,
          sessionCount: 8,
          price: null,
        ),
        classRow(
          id: 'c3',
          title: 'Adult Learn-to-Swim',
          start: DateTime(2030, 1, 6, 8),
          spotsLeft: 3,
        ),
      ];

void main() {
  for (final locale in locales) {
    final ar = locale.languageCode == 'ar';
    testWidgets(
      'list view groups by day with tags and status (${locale.languageCode})',
      (tester) async {
        await pumpClasses(
          tester,
          ClassesScreen(onOpen: (_) {}),
          _ds(),
          locale: locale,
        );
        expect(find.byKey(ClassesScreen.listKey), findsOneWidget);
        expect(find.text('Padel Fundamentals'), findsOneWidget);
        expect(find.text('Adult Learn-to-Swim'), findsOneWidget);
        expect(find.textContaining(ar ? 'اليوم' : 'Today'), findsOneWidget);
        expect(find.textContaining(ar ? 'غدًا' : 'Tomorrow'), findsOneWidget);
        expect(find.text(ar ? 'دورة' : 'Course'), findsOneWidget);
        expect(find.text(ar ? 'حصة' : 'Class'), findsNWidgets(2));
        expect(
          find.text(ar ? 'في قائمة الانتظار' : 'On the waitlist'),
          findsOneWidget,
        );
        expect(
          find.text(ar ? 'الحصة 3 من 8' : 'Session 3 of 8'),
          findsOneWidget,
        );
        expect(
          Directionality.of(tester.element(find.byType(ClassesScreen))),
          ar ? TextDirection.rtl : TextDirection.ltr,
        );
      },
    );

    testWidgets(
      'calendar view shows the month and filters by day (${locale.languageCode})',
      (tester) async {
        await pumpClasses(
          tester,
          ClassesScreen(onOpen: (_) {}),
          _ds(),
          locale: locale,
        );
        final container = ProviderScope.containerOf(
          tester.element(find.byType(ClassesScreen)),
        );
        container.read(classesMonthProvider.notifier).state = DateTime(2030, 1);
        container.read(classesViewProvider.notifier).state =
            ClassesView.calendar;
        await settle(tester);
        expect(find.byKey(ClassesScreen.calendarKey), findsOneWidget);
        // KAN-1093 QA: Arabic month and weekday names in Arabic.
        Finder inCalendar(Finder f) => find.descendant(
          of: find.byKey(ClassesScreen.calendarKey),
          matching: f,
        );
        expect(
          inCalendar(find.text('Mon')),
          ar ? findsNothing : findsOneWidget,
        );
        expect(
          inCalendar(find.textContaining('January')),
          ar ? findsNothing : findsWidgets,
        );
        if (ar) {
          expect(inCalendar(find.textContaining('يناير')), findsWidgets);
        }
        // The legend of design §1B.
        expect(find.byKey(ClassesScreen.legendKey), findsOneWidget);
        expect(find.text('Padel Fundamentals'), findsOneWidget);
        // Picking the 6th leaves only that day's class.
        await tester.tap(
          find.byKey(ClassMonthCard.dayKey(DateTime(2030, 1, 6))),
        );
        await settle(tester);
        expect(find.text('Padel Fundamentals'), findsNothing);
        expect(find.text('Adult Learn-to-Swim'), findsOneWidget);
      },
    );
  }

  // KAN-1103: a sport tab without classes shows the shared empty state.
  testWidgets('a sport tab with no classes: the get-ready answer', (
    tester,
  ) async {
    await pumpClasses(tester, ClassesScreen(onOpen: (_) {}), _ds());
    await tester.tap(find.text('Football').first);
    await settle(tester);
    expect(find.text('No football classes yet'), findsOneWidget);
    expect(find.text('Clear filters'), findsNothing);
  });

  testWidgets('tapping a card opens it', (tester) async {
    String? opened;
    await pumpClasses(
      tester,
      ClassesScreen(onOpen: (c) => opened = c.classId),
      _ds(),
    );
    await tester.tap(find.text('Adult Learn-to-Swim'));
    expect(opened, 'c3');
  });
}
