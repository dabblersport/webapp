// KAN-1093 QA rework: 7E shown once per class, 1B booked marks, and the
// "Pay at venue" note (wraps; hidden on free classes).
import 'package:dabbler/features/classes/data/class_cancel_seen.dart';
import 'package:dabbler/features/classes/presentation/providers/classes_providers.dart';
import 'package:dabbler/features/classes/presentation/screens/class_detail_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/classes_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/course_detail_screen.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_detail_parts.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_outcome_sheets.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'classes_harness.dart';

void main() {
  Map<String, dynamic> cancelled() =>
      classRow(cancelled: true, reason: 'Coach unwell', myStatus: 'booked');

  Future<void> pumpDetail(
    WidgetTester tester,
    Map<String, dynamic> row,
    Locale locale,
  ) => pumpClasses(
    tester,
    const ClassDetailScreen(classId: 'c1'),
    FakeClassesDataSource()..classes = {'c1': row},
    locale: locale,
    cancelSeen: ClassCancelSeen(SharedPreferences.getInstance),
  );

  for (final locale in locales) {
    final ar = locale.languageCode == 'ar';
    final tag = locale.languageCode;

    testWidgets('7E shows once, then only the banner ($tag)', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await pumpDetail(tester, cancelled(), locale);
      expect(find.byType(ClassCancelledSheet), findsOneWidget);
      Navigator.of(tester.element(find.byType(ClassCancelledSheet))).pop();
      await settle(tester);

      // Go away and come back.
      await tester.pumpWidget(const SizedBox());
      await pumpDetail(tester, cancelled(), locale);
      expect(find.byType(ClassCancelledSheet), findsNothing);
      expect(
        find.text(ar ? 'تم إلغاء هذه الحصة' : 'This class was cancelled'),
        findsOneWidget,
      );
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList(ClassCancelSeen.prefsKey), <String>['c1']);
    });

    testWidgets('7E stays dismissed after a restart ($tag)', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        ClassCancelSeen.prefsKey: <String>['c1'],
      });
      await pumpDetail(tester, cancelled(), locale);
      expect(find.byType(ClassCancelledSheet), findsNothing);
      expect(
        find.text(ar ? 'تم إلغاء هذه الحصة' : 'This class was cancelled'),
        findsOneWidget,
      );
    });

    testWidgets('1B marks booked days, legend and day header ($tag)', (
      tester,
    ) async {
      final ds = FakeClassesDataSource()
        ..listRows = <Map<String, dynamic>>[
          classRow(
            id: 'a',
            start: DateTime(2030, 1, 6, 18),
            myStatus: 'booked',
          ),
          classRow(id: 'b', start: DateTime(2030, 1, 6, 20)),
          classRow(id: 'c', start: DateTime(2030, 1, 6, 21)),
          classRow(id: 'd', start: DateTime(2030, 1, 8, 18)),
        ];
      await pumpClasses(
        tester,
        ClassesScreen(onOpen: (_) {}),
        ds,
        locale: locale,
      );
      await tester.tap(find.text(ar ? 'التقويم' : 'Calendar'));
      await settle(tester);

      final cal = tester.widget<DabblerCalendar>(find.byType(DabblerCalendar));
      expect(cal.dayStatus!(DateTime(2030, 1, 6)), ClassesScreen.bookedStatus);
      expect(cal.dayStatus!(DateTime(2030, 1, 8)), ClassesScreen.sportsStatus);
      expect(
        cal.dayStatus!(DateTime(2030, 1, 9)),
        DabblerCalendarDayStatus.none,
      );
      expect(ClassesScreen.bookedStatus, isNot(ClassesScreen.sportsStatus));

      Finder inLegend(String t) => find.descendant(
        of: find.byKey(ClassesScreen.legendKey),
        matching: find.text(t),
      );
      expect(inLegend(ar ? 'محجوز' : 'Booked'), findsOneWidget);
      expect(
        inLegend(ar ? 'رياضات ذلك اليوم' : 'Sports that day'),
        findsOneWidget,
      );

      ProviderScope.containerOf(
        tester.element(find.byType(ClassesScreen)),
      ).read(classesCalendarDayProvider.notifier).state = DateTime(
        2030,
        1,
        6,
      );
      await settle(tester);
      expect(
        tester.widget<DabblerText>(find.byKey(ClassesScreen.dayHeaderKey)).data,
        ar ? '3 حصص · واحدة محجوزة' : '3 classes · 1 booked',
      );

      ProviderScope.containerOf(
        tester.element(find.byType(ClassesScreen)),
      ).read(classesCalendarDayProvider.notifier).state = DateTime(
        2030,
        1,
        8,
      );
      await settle(tester);
      expect(
        tester.widget<DabblerText>(find.byKey(ClassesScreen.dayHeaderKey)).data,
        ar ? 'حصة واحدة' : '1 class',
      );
    });

    testWidgets('Pay at venue wraps, hidden when free ($tag)', (tester) async {
      await pumpDetail(tester, classRow(price: 120), locale);
      final note = find.byKey(PayAtVenueNote.noteKey);
      expect(note, findsOneWidget);
      final text = tester.widget<DabblerText>(note);
      expect(text.maxLines, isNull);
      expect(text.overflow, isNull);
      // Wraps on a narrow phone: taller than one footnote line.
      expect(
        tester.getSize(note).height,
        greaterThan(DabblerType.footnote.fontSize * 2),
      );

      await pumpDetail(tester, classRow(price: 0), locale);
      expect(find.byKey(PayAtVenueNote.noteKey), findsNothing);
    });

    testWidgets('course: note hidden when free, sentence case ($tag)', (
      tester,
    ) async {
      Future<void> course(Map<String, dynamic> row) => pumpClasses(
        tester,
        const CourseDetailScreen(courseId: 'co1'),
        FakeClassesDataSource()..courses = {'co1': row},
        locale: locale,
      );
      await course(courseRow());
      expect(find.byKey(PayAtVenueNote.noteKey), findsOneWidget);
      if (!ar) {
        expect(find.text('Full course'), findsOneWidget);
        expect(find.text('Drop-in'), findsOneWidget);
        expect(find.text('full course'), findsNothing);
      }
      await course(<String, dynamic>{
        ...courseRow(),
        'course_price_aed': 0,
        'drop_in_price_aed': null,
      });
      expect(find.byKey(PayAtVenueNote.noteKey), findsNothing);
    });
  }

  testWidgets('7A offers Open chat when the chat appears once booked', (
    tester,
  ) async {
    final ds = _ChatAfterBooking()..classes = {'c1': classRow()};
    await pumpClasses(tester, const ClassDetailScreen(classId: 'c1'), ds);
    await tester.tap(find.text('Book'));
    await settle(tester);
    expect(
      find.descendant(
        of: find.byType(DabblerSheet),
        matching: find.text('Open chat'),
      ),
      findsOneWidget,
    );
  });
}

class _ChatAfterBooking extends FakeClassesDataSource {
  @override
  Future<Map<String, dynamic>> call(
    String fn,
    Map<String, dynamic> params,
  ) async {
    final r = await super.call(fn, params);
    classes['c1'] = classRow(myStatus: 'booked', conversationId: 'conv1');
    return r;
  }
}
