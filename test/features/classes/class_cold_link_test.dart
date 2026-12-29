import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/features/classes/presentation/screens/class_detail_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/course_detail_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'classes_harness.dart';

/// KAN-1093 D1: a cold load of `/classes/<id>` (a deep link) opens before
/// anything has loaded the profile. Every action must still act as the
/// signed-in profile, never answer "Sign in to continue.".
void main() {
  Finder inAction(String text) => find.descendant(
    of: find.byKey(ClassDetailScreen.actionKey),
    matching: find.text(text),
  );

  Future<FakeClassesDataSource> pumpClass(
    WidgetTester tester,
    Map<String, dynamic> row,
  ) async {
    final ds = FakeClassesDataSource()..classes = {'c1': row};
    await pumpClasses(
      tester,
      const ClassDetailScreen(classId: 'c1'),
      ds,
      coldProfile: true,
      size: const Size(600, 1400),
    );
    return ds;
  }

  testWidgets('Book on a cold link calls rpc_book_class as the profile', (
    tester,
  ) async {
    final ds = await pumpClass(tester, classRow());
    await tester.tap(inAction('Book'));
    await settle(tester);
    expect(find.text('Sign in to continue.'), findsNothing);
    final call = ds.calls.firstWhere(
      (c) => c.$1 == SupabaseConfig.rpcBookClassFn,
    );
    expect(call.$2, {'p_class_id': 'c1', 'p_profile_id': 'me'});
  });

  testWidgets('Join waitlist on a cold link calls the RPC', (tester) async {
    final ds = await pumpClass(tester, classRow(spotsLeft: 0));
    await tester.tap(inAction('Join waitlist'));
    await settle(tester);
    expect(find.text('Sign in to continue.'), findsNothing);
    expect(ds.fns, contains(SupabaseConfig.rpcBookClassFn));
  });

  testWidgets('Leave on a cold link calls rpc_leave_class', (tester) async {
    final ds = await pumpClass(
      tester,
      classRow(myStatus: 'booked', start: DateTime(2030, 1, 6, 10)),
    );
    await tester.tap(inAction('Leave class'));
    await settle(tester);
    await tester.tap(find.text('Leave').last);
    await settle(tester);
    expect(find.text('Sign in to continue.'), findsNothing);
    final call = ds.calls.firstWhere(
      (c) => c.$1 == SupabaseConfig.rpcLeaveClassFn,
    );
    expect(call.$2['p_profile_id'], 'me');
  });

  testWidgets('Book full course on a cold link calls rpc_book_course', (
    tester,
  ) async {
    final ds = FakeClassesDataSource()..courses = {'co1': courseRow()};
    await pumpClasses(
      tester,
      const CourseDetailScreen(courseId: 'co1'),
      ds,
      coldProfile: true,
      size: const Size(600, 1400),
    );
    await tester.tap(find.byKey(CourseDetailScreen.bookCourseKey));
    await settle(tester);
    expect(find.text('Sign in to continue.'), findsNothing);
    final call = ds.calls.firstWhere(
      (c) => c.$1 == SupabaseConfig.rpcBookCourseFn,
    );
    expect(call.$2['p_profile_id'], 'me');
  });
}
