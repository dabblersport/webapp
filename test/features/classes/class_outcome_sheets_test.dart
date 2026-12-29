import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/features/classes/presentation/screens/class_detail_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/class_manage_screen.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_outcome_screens.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_outcome_sheets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';
import 'classes_harness.dart';

/// KAN-1093: the confirmations and sheets of design §7, and the per-session
/// roster of §5C.
void main() {
  // On a large window 7B is a column of 640 (KAN-1129), too narrow for the
  // test font's em-wide glyphs.
  setUpAll(loadRenderFonts);

  Future<FakeClassesDataSource> pumpDetail(
    WidgetTester tester,
    FakeClassesDataSource ds, {
    Locale locale = const Locale('en'),
  }) async {
    await pumpClasses(
      tester,
      const ClassDetailScreen(classId: 'c1'),
      ds,
      locale: locale,
      // The test font draws every glyph a full em wide; the side-by-side
      // 7A/7B buttons need a wider screen than 393 to fit it.
      size: const Size(800, 1400),
    );
    return ds;
  }

  Finder inAction(String text) => find.descendant(
    of: find.byKey(ClassDetailScreen.actionKey),
    matching: find.text(text),
  );

  for (final locale in locales) {
    final ar = locale.languageCode == 'ar';

    testWidgets('7A booked confirmation (${locale.languageCode})', (
      tester,
    ) async {
      final ds = FakeClassesDataSource()
        ..classes = {'c1': classRow(start: DateTime(2030, 1, 7, 18))};
      await pumpDetail(tester, ds, locale: locale);
      await tester.tap(inAction(ar ? 'احجز' : 'Book'));
      await settle(tester);
      expect(find.byType(ClassBookedScreen), findsOneWidget);
      expect(
        find.text(ar ? 'تم الحجز! نراك الإثنين' : 'Booked! See you Monday'),
        findsOneWidget,
      );
      expect(
        find.textContaining(ar ? 'يمكنك المغادرة حتى' : 'You can leave until'),
        findsOneWidget,
      );
      expect(find.byKey(ClassBookedScreen.calendarKey), findsOneWidget);
    });

    testWidgets('7B waitlist position (${locale.languageCode})', (
      tester,
    ) async {
      final ds = _WaitlistDs()..classes = {'c1': classRow(spotsLeft: 0)};
      await pumpDetail(tester, ds, locale: locale);
      await tester.tap(inAction(ar ? 'انضم لقائمة الانتظار' : 'Join waitlist'));
      await settle(tester);
      expect(find.byType(ClassWaitlistScreen), findsOneWidget);
      expect(find.text('02'), findsOneWidget);
      expect(
        find.text(ar ? 'أنت في قائمة الانتظار' : "You're on the waitlist"),
        findsOneWidget,
      );
      expect(
        find.text(ar ? 'تدخل الكلاس على طول' : "You're moved in automatically"),
        findsOneWidget,
      );
      // Re-QA 4 D3: a rule under every step, step 3 included.
      for (var i = 0; i < 3; i++) {
        expect(find.byKey(ClassWaitlistStepKeys.rule(i)), findsOneWidget);
      }
      final step3 = tester.getRect(
        find.text(ar ? 'تدخل الكلاس على طول' : "You're moved in automatically"),
      );
      expect(
        tester.getRect(find.byKey(ClassWaitlistStepKeys.rule(2))).top,
        greaterThan(step3.bottom),
      );
      await tester.tap(find.byKey(ClassWaitlistScreen.leaveKey));
      await settle(tester);
      expect(ds.fns, contains(SupabaseConfig.rpcLeaveClassFn));
    });

    testWidgets('7C leave sheet (${locale.languageCode})', (tester) async {
      final ds = FakeClassesDataSource()
        ..classes = {
          'c1': classRow(myStatus: 'booked', start: DateTime(2030, 1, 6, 10)),
        };
      await pumpDetail(tester, ds, locale: locale);
      await tester.tap(inAction(ar ? 'مغادرة الحصة' : 'Leave class'));
      await settle(tester);
      expect(find.byType(ClassLeaveSheet), findsOneWidget);
      expect(
        find.text(ar ? 'مغادرة هذه الحصة؟' : 'Leave this class?'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(ClassLeaveSheet.stayKey));
      await settle(tester);
      expect(ds.fns, isNot(contains(SupabaseConfig.rpcLeaveClassFn)));
      await tester.tap(inAction(ar ? 'مغادرة الحصة' : 'Leave class'));
      await settle(tester);
      await tester.tap(find.byKey(ClassLeaveSheet.leaveKey));
      await settle(tester);
      expect(ds.fns, contains(SupabaseConfig.rpcLeaveClassFn));
    });

    testWidgets('7E cancelled sheet for a player (${locale.languageCode})', (
      tester,
    ) async {
      final ds = FakeClassesDataSource()
        ..classes = {
          'c1': classRow(
            cancelled: true,
            reason: 'Pitch closed for maintenance',
            myStatus: 'booked',
          ),
        };
      await pumpDetail(tester, ds, locale: locale);
      expect(find.byType(ClassCancelledSheet), findsOneWidget);
      expect(
        find.text(
          ar
              ? 'ألغى Coach Karim هذه الحصة. لا شيء للدفع.'
              : 'Coach Karim cancelled this class. Nothing to pay.',
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(ClassCancelledSheet),
          matching: find.text('Pitch closed for maintenance'),
        ),
        findsOneWidget,
      );
    });
  }

  testWidgets('7E is not shown to the owner', (tester) async {
    final ds = FakeClassesDataSource()
      ..classes = {'c1': classRow(cancelled: true, owner: true)};
    await pumpDetail(tester, ds);
    expect(find.byType(ClassCancelledSheet), findsNothing);
  });

  for (final locale in locales) {
    final ar = locale.languageCode == 'ar';
    testWidgets('5C per-session roster (${locale.languageCode})', (
      tester,
    ) async {
      final ds = FakeClassesDataSource()
        ..courses = {'co1': courseRow(owner: true)}
        ..roster = <String, dynamic>{
          ...rosterRow(),
          'course_id': 'co1',
          'booked': <Map<String, dynamic>>[
            {
              'booking_id': 'b1',
              'profile_id': 'p1',
              'display_name': 'Sara M.',
              'kind': 'course',
              'paid': true,
            },
            {
              'booking_id': 'b2',
              'profile_id': 'p2',
              'display_name': 'Adam S.',
              'kind': 'drop_in',
              'paid': true,
            },
          ],
        };
      await pumpClasses(
        tester,
        const CourseManageScreen(courseId: 'co1'),
        ds,
        locale: locale,
        partner: true,
      );
      expect(find.text(ar ? 'عرض الشريك' : 'Partner view'), findsOneWidget);
      // The mode pill and the enrolment line (frame 5C).
      expect(
        find.text(ar ? 'كورس أو حضور فردي' : 'Course or drop-in'),
        findsOneWidget,
      );
      expect(
        find.text(ar ? '12 مسجّل · 4 متبقية' : '12 enrolled · 4 left'),
        findsOneWidget,
      );
      // Each player's booking kind under the name; Paid beside the toggle.
      expect(find.text(ar ? 'كورس' : 'Course'), findsOneWidget);
      expect(find.text(ar ? 'حضور فردي' : 'drop-in'), findsOneWidget);
      expect(find.text(ar ? 'مدفوع' : 'Paid'), findsNWidgets(2));
    });
  }
}

/// Answers a booking with a waitlist place, #2.
class _WaitlistDs extends FakeClassesDataSource {
  @override
  Future<Map<String, dynamic>> call(
    String fn,
    Map<String, dynamic> params,
  ) async {
    if (fn == SupabaseConfig.rpcBookClassFn) {
      calls.add((fn, params));
      return {'status': 'waitlisted', 'position': 2};
    }
    return super.call(fn, params);
  }
}
