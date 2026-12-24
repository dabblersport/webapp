import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/features/classes/domain/class_models.dart';
import 'package:dabbler/features/classes/presentation/screens/class_detail_screen.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_action.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_outcome_sheets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'classes_harness.dart';

ClassDetail _c(Map<String, dynamic> row) => ClassDetail.fromJson(row);

void main() {
  group('classActionFor', () {
    test('book, waitlist, owner, cancelled, started, course-only', () {
      expect(classActionFor(_c(classRow()), kNow), ClassActionKind.book);
      expect(
        classActionFor(_c(classRow(spotsLeft: 0)), kNow),
        ClassActionKind.joinWaitlist,
      );
      expect(
        classActionFor(_c(classRow(owner: true)), kNow),
        ClassActionKind.manage,
      );
      expect(
        classActionFor(_c(classRow(cancelled: true)), kNow),
        ClassActionKind.cancelled,
      );
      expect(
        classActionFor(_c(classRow(start: DateTime(2030, 1, 5, 9))), kNow),
        ClassActionKind.started,
      );
      expect(
        classActionFor(
          _c(classRow(courseId: 'co1', sessionIndex: 1)),
          kNow,
          mode: CourseBookingMode.courseOnly,
        ),
        ClassActionKind.courseOnly,
      );
    });

    test('cancelled wins over ownership', () {
      expect(
        classActionFor(_c(classRow(owner: true, cancelled: true)), kNow),
        ClassActionKind.cancelled,
      );
    });

    test('booked: leave until 12 h before, locked after', () {
      final far = _c(
        classRow(myStatus: 'booked', start: DateTime(2030, 1, 6, 10)),
      );
      expect(classActionFor(far, kNow), ClassActionKind.booked);
      expect(classHoursToLeave(far.startAt, kNow), 12);
      final near = _c(classRow(myStatus: 'booked'));
      expect(classActionFor(near, kNow), ClassActionKind.leaveLocked);
      expect(
        classActionFor(_c(classRow(myStatus: 'waitlisted', position: 2)), kNow),
        ClassActionKind.onWaitlist,
      );
    });
  });

  Future<FakeClassesDataSource> pump(
    WidgetTester tester,
    Map<String, dynamic> row, {
    Locale locale = const Locale('en'),
  }) async {
    final ds = FakeClassesDataSource()..classes = {'c1': row};
    await pumpClasses(
      tester,
      const ClassDetailScreen(classId: 'c1'),
      ds,
      locale: locale,
      // The test font draws every glyph a full em wide; the bottom bar's
      // labels beside the chat button need more than 393 to fit it.
      size: const Size(600, 1400),
    );
    return ds;
  }

  Finder inAction(String text) => find.descendant(
    of: find.byKey(ClassDetailScreen.actionKey),
    matching: find.text(text),
  );

  for (final locale in locales) {
    final ar = locale.languageCode == 'ar';
    testWidgets('primary action states (${locale.languageCode})', (
      tester,
    ) async {
      await pump(tester, classRow(), locale: locale);
      expect(inAction(ar ? 'احجز' : 'Book'), findsOneWidget);
      expect(
        find.text(
          ar
              ? 'الدفع في المكان · تدفع للمدرب عند الوصول. لا تحتاج إلى بطاقة في التطبيق.'
              : 'Pay at venue · You pay the coach on arrival. No card needed in the app.',
        ),
        findsOneWidget,
      );

      await pump(tester, classRow(spotsLeft: 0), locale: locale);
      expect(
        inAction(ar ? 'انضم لقائمة الانتظار' : 'Join waitlist'),
        findsOneWidget,
      );

      await pump(
        tester,
        classRow(myStatus: 'waitlisted', position: 2, spotsLeft: 0),
        locale: locale,
      );
      expect(
        inAction(
          ar ? 'أنت رقم 2 في قائمة الانتظار' : "You're #2 on the waitlist",
        ),
        findsOneWidget,
      );
      expect(
        inAction(ar ? 'مغادرة قائمة الانتظار' : 'Leave waitlist'),
        findsOneWidget,
      );

      await pump(
        tester,
        classRow(myStatus: 'booked', start: DateTime(2030, 1, 6, 10)),
        locale: locale,
      );
      expect(inAction(ar ? 'تم حجزك' : "You're booked"), findsOneWidget);
      expect(
        inAction(ar ? 'باقي 12 ساعة للمغادرة' : '12 h left to leave'),
        findsOneWidget,
      );
      expect(inAction(ar ? 'مغادرة الحصة' : 'Leave class'), findsOneWidget);

      await pump(tester, classRow(myStatus: 'booked'), locale: locale);
      expect(inAction(ar ? 'المغادرة مقفلة' : 'Leave locked'), findsOneWidget);

      await pump(
        tester,
        classRow(cancelled: true, reason: 'Pitch closed for maintenance'),
        locale: locale,
      );
      // The banner, and the 7E sheet over it.
      expect(
        find.text(ar ? 'تم إلغاء هذه الحصة' : 'This class was cancelled'),
        findsWidgets,
      );
      expect(find.text('Pitch closed for maintenance'), findsWidgets);
      expect(
        inAction(ar ? 'ابحث عن حصة أخرى' : 'Find another class'),
        findsOneWidget,
      );
    });
  }

  testWidgets('a cancelled class shows the banner, not Manage or chat', (
    tester,
  ) async {
    await pump(
      tester,
      classRow(
        cancelled: true,
        reason: 'Coach unwell',
        myStatus: 'booked',
        conversationId: 'conv1',
      ),
    );
    // The banner and the 7E sheet over it both say so.
    expect(find.text('This class was cancelled'), findsWidgets);
    expect(find.text('Coach unwell'), findsWidgets);
    expect(inAction('Find another class'), findsOneWidget);
    expect(find.text('Open chat'), findsNothing);
    // The player's 7E sheet: close it before the owner's view.
    Navigator.of(tester.element(find.byType(ClassCancelledSheet))).pop();
    await settle(tester);

    await pump(
      tester,
      classRow(
        owner: true,
        cancelled: true,
        reason: 'Coach unwell',
        conversationId: 'conv1',
      ),
    );
    expect(find.text('This class was cancelled'), findsWidgets);
    expect(find.text('Manage class'), findsNothing);
    expect(find.text('Open chat'), findsNothing);
    expect(find.text('Find another class'), findsNothing);
  });

  testWidgets('a pinned location reads in the viewer language', (tester) async {
    await pump(tester, <String, dynamic>{
      ...classRow(),
      'place_label': 'Selected location',
    }, locale: const Locale('ar'));
    expect(find.text('الموقع المحدد'), findsOneWidget);
    expect(find.text('Selected location'), findsNothing);
  });

  testWidgets('Book calls rpc_book_class with the profile', (tester) async {
    final ds = await pump(tester, classRow());
    await tester.tap(inAction('Book'));
    await settle(tester);
    final call = ds.calls.firstWhere(
      (c) => c.$1 == SupabaseConfig.rpcBookClassFn,
    );
    expect(call.$2, {'p_class_id': 'c1', 'p_profile_id': 'me'});
  });

  testWidgets('Leave class asks, then calls rpc_leave_class', (tester) async {
    final ds = await pump(
      tester,
      classRow(myStatus: 'booked', start: DateTime(2030, 1, 6, 10)),
    );
    await tester.tap(inAction('Leave class'));
    await settle(tester);
    expect(find.text('Leave this class?'), findsOneWidget);
    await tester.tap(find.text('Leave').last);
    await settle(tester);
    expect(ds.fns, contains(SupabaseConfig.rpcLeaveClassFn));
  });

  testWidgets('a course session shows Session x of y and View course', (
    tester,
  ) async {
    final ds = FakeClassesDataSource()
      ..classes = {
        'c1': classRow(courseId: 'co1', sessionIndex: 2, price: null),
      }
      ..courses = {'co1': courseRow(mode: 'course_only')};
    await pumpClasses(tester, const ClassDetailScreen(classId: 'c1'), ds);
    expect(find.text('Session 2 of 3'), findsOneWidget);
    expect(find.text('View course'), findsNWidgets(2));
  });
}
