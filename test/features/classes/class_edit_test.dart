// The partner's Edit (KAN-1086): the composer opens prefilled in edit mode
// and saves only what changed through rpc_update_class / rpc_update_course.

import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/features/classes/data/classes_repository.dart';
import 'package:dabbler/features/classes/domain/class_draft.dart';
import 'package:dabbler/features/classes/domain/class_draft_edit.dart';
import 'package:dabbler/features/classes/domain/class_models.dart';
import 'package:dabbler/features/classes/presentation/screens/class_composer_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/class_edit_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/class_manage_screen.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:postgrest/postgrest.dart';

import 'classes_harness.dart';

Future<void> _next(WidgetTester t) async {
  await t.tap(find.byKey(ClassComposerScreen.continueKey));
  await settle(t);
}

void main() {
  group('ClassEdit', () {
    test('a class: nothing changed sends the id alone', () {
      final e = ClassEdit.ofClass(ClassDetail.fromJson(classRow()));
      expect(e.params(), {'p_class_id': 'c1'});
      expect(e.hasChanges, isFalse);
      expect(e.draft.title, 'Padel Fundamentals');
      expect(e.draft.durationMinutes, 60);
      expect(e.draft.level, ClassLevel.beginner);
    });

    test('a class: changed fields only, cleared level, new schedule', () {
      final e = ClassEdit.ofClass(ClassDetail.fromJson(classRow()));
      e.draft
        ..title = ' Padel Basics '
        ..level = null
        ..capacity = 20
        ..priceAed = 90
        ..durationMinutes = 90;
      // 6:00 PM in Dubai is 14:00Z on any device.
      expect(e.params(), {
        'p_class_id': 'c1',
        'p_title': 'Padel Basics',
        'p_clear_level': true,
        'p_capacity': 20,
        'p_start_at': '2030-01-05T14:00:00.000Z',
        'p_end_at': '2030-01-05T15:30:00.000Z',
        'p_price_aed': 90.0,
      });
    });

    test('a course session: its price stays on the course', () {
      final e = ClassEdit.ofClass(
        ClassDetail.fromJson(classRow(courseId: 'co1', price: null)),
      );
      e.draft.priceAed = 50;
      expect(e.priceLocked, isTrue);
      expect(e.params(), {'p_class_id': 'c1'});
      expect(e.errorsFor(4, kNow), isEmpty);
    });

    test('a course: schedule locked, prices per booking mode', () {
      final e = ClassEdit.ofCourse(CourseDetail.fromJson(courseRow()));
      expect(e.draft.weekdays, {1, 3});
      expect(e.draft.startMinutes, 18 * 60);
      expect(e.scheduleLocked, isTrue);
      // The first session is in the past: no schedule error, it can't change.
      expect(e.errorsFor(3, kNow), isEmpty);
      e.draft
        ..level = ClassLevel.advanced
        ..coursePriceAed = 110
        ..sessionCount = 9;
      expect(e.params(), {
        'p_course_id': 'co1',
        'p_level': 'advanced',
        'p_course_price_aed': 110.0,
      });
    });

    test('a past class: unchanged schedule raises no start error', () {
      final e = ClassEdit.ofClass(
        ClassDetail.fromJson(classRow(start: DateTime(2030, 1, 4, 18))),
      );
      expect(e.errorsFor(3, kNow), isEmpty);
      e.draft.startMinutes = 19 * 60;
      expect(e.errorsFor(3, kNow), [ClassDraftError.startInPast]);
    });

    test('update calls the RPC for the kind', () async {
      final ds = FakeClassesDataSource();
      final e = ClassEdit.ofCourse(CourseDetail.fromJson(courseRow()));
      e.draft.capacity = 18;
      await ClassesRepository(ds).update(e);
      expect(ds.calls.single.$1, SupabaseConfig.rpcUpdateCourseFn);
      expect(ds.calls.single.$2, {'p_course_id': 'co1', 'p_capacity': 18});
    });
  });

  testWidgets('manage shows Edit for a live class', (tester) async {
    final ds = FakeClassesDataSource()..classes = {'c1': classRow(owner: true)};
    await pumpClasses(
      tester,
      const ClassManageScreen(classId: 'c1'),
      ds,
      partner: true,
    );
    expect(find.byKey(ClassManageScreen.editKey), findsOneWidget);
  });

  for (final locale in locales) {
    final ar = locale.languageCode == 'ar';
    testWidgets('edit a class, prefilled, saves the change '
        '(${locale.languageCode})', (tester) async {
      final ds = FakeClassesDataSource()
        ..classes = {'c1': classRow(owner: true)};
      await pumpClasses(
        tester,
        const ClassEditScreen.ofClass(classId: 'c1'),
        ds,
        locale: locale,
        partner: true,
      );
      // Opens on the details, prefilled; sport and location are read-only.
      expect(find.text(ar ? 'تعديل الحصة' : 'Edit class'), findsOneWidget);
      expect(find.text('Padel Fundamentals'), findsWidgets);
      expect(find.text('Padel Pro JLT'), findsOneWidget);
      expect(
        find.text(
          ar ? 'لا يمكن تغييره بعد النشر' : "Can't be changed after publishing",
        ),
        findsNWidgets(2),
      );
      await tester.enterText(find.byType(EditableText).first, 'Padel Basics');
      await settle(tester);
      await _next(tester); // schedule
      await _next(tester); // capacity
      await _next(tester); // review
      expect(find.text(ar ? 'حفظ التغييرات' : 'Save changes'), findsOneWidget);
      expect(
        find.text(ar ? 'مراجعة التغييرات' : 'Review changes'),
        findsOneWidget,
      );
      expect(find.text(ar ? 'مراجعة ونشر' : 'Review & publish'), findsNothing);
      expect(find.bySemanticsLabel(ar ? 'رجوع' : 'Back'), findsWidgets);
      await _next(tester);
      final call = ds.calls.firstWhere(
        (c) => c.$1 == SupabaseConfig.rpcUpdateClassFn,
      );
      expect(call.$2, {'p_class_id': 'c1', 'p_title': 'Padel Basics'});
      expect(ds.fns, isNot(contains(SupabaseConfig.rpcCreateClassFn)));
    });
  }

  testWidgets('capacity below booked shows its message', (tester) async {
    final ds = FakeClassesDataSource()..classes = {'c1': classRow(owner: true)};
    await pumpClasses(
      tester,
      const ClassEditScreen.ofClass(classId: 'c1'),
      ds,
      partner: true,
    );
    await _next(tester);
    await _next(tester);
    await tester.tap(
      find
          .descendant(
            of: find.byType(DabblerStepper),
            matching: find.byType(GestureDetector),
          )
          .first,
    );
    await settle(tester);
    await _next(tester);
    ds.failWith = const PostgrestException(message: 'capacity_below_booked');
    await _next(tester);
    expect(
      find.text("Capacity can't go below the players already booked."),
      findsOneWidget,
    );
  });

  testWidgets('a course opens with its schedule read-only', (tester) async {
    final ds = FakeClassesDataSource()
      ..courses = {'co1': courseRow(owner: true)};
    await pumpClasses(
      tester,
      const ClassEditScreen.ofCourse(courseId: 'co1'),
      ds,
      partner: true,
    );
    expect(find.text('Edit course'), findsOneWidget);
    await _next(tester);
    // Course schedule: locked, no start-date error although it began.
    expect(find.text('The start must be in the future.'), findsNothing);
    await _next(tester);
    await _next(tester);
    // Nothing changed: Save leaves without a call.
    await _next(tester);
    expect(ds.fns, isNot(contains(SupabaseConfig.rpcUpdateCourseFn)));
  });
}
