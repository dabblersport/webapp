import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/features/classes/presentation/screens/course_detail_screen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'classes_harness.dart';

Future<FakeClassesDataSource> _pump(
  WidgetTester tester,
  Map<String, dynamic> course, {
  Locale locale = const Locale('en'),
}) async {
  final ds = FakeClassesDataSource()..courses = {'co1': course};
  await pumpClasses(
    tester,
    const CourseDetailScreen(courseId: 'co1'),
    ds,
    locale: locale,
  );
  return ds;
}

void main() {
  for (final locale in locales) {
    final ar = locale.languageCode == 'ar';
    testWidgets('buttons by booking mode (${locale.languageCode})', (
      tester,
    ) async {
      await _pump(tester, courseRow(mode: 'both'), locale: locale);
      expect(find.byKey(CourseDetailScreen.bookCourseKey), findsOneWidget);
      expect(find.byKey(CourseDetailScreen.dropInKey), findsOneWidget);
      expect(
        find.text(ar ? 'احجز الدورة كاملة' : 'Book full course'),
        findsOneWidget,
      );
      expect(
        find.text(ar ? 'احضر حصة واحدة' : 'Drop in to a session'),
        findsOneWidget,
      );
      // 3 x 60 - 100 = 80 saved.
      expect(
        find.text(
          ar
              ? 'وفّر 80 درهمًا مقارنة بالحضور الفردي'
              : 'Save AED 80 vs drop-in',
        ),
        findsOneWidget,
      );
      expect(find.text(ar ? 'انتهت' : 'Done'), findsOneWidget);
      expect(find.text(ar ? 'التالية' : 'Next'), findsOneWidget);

      await _pump(tester, courseRow(mode: 'course_only'), locale: locale);
      expect(find.byKey(CourseDetailScreen.bookCourseKey), findsOneWidget);
      expect(find.byKey(CourseDetailScreen.dropInKey), findsNothing);

      await _pump(tester, courseRow(mode: 'drop_in_only'), locale: locale);
      expect(find.byKey(CourseDetailScreen.bookCourseKey), findsNothing);
      expect(find.byKey(CourseDetailScreen.dropInKey), findsOneWidget);

      await _pump(tester, courseRow(booked: true), locale: locale);
      expect(find.text(ar ? 'مغادرة الدورة' : 'Leave course'), findsOneWidget);
    });
  }

  testWidgets('Book full course calls rpc_book_course', (tester) async {
    final ds = await _pump(tester, courseRow());
    await tester.tap(find.byKey(CourseDetailScreen.bookCourseKey));
    await settle(tester);
    expect(ds.fns, contains(SupabaseConfig.rpcBookCourseFn));
  });

  testWidgets('a cancelled course shows the banner, not Manage or chat', (
    tester,
  ) async {
    Map<String, dynamic> cancelled({bool owner = false}) => <String, dynamic>{
      ...courseRow(owner: owner),
      'is_cancelled': true,
      'cancel_reason': 'Coach unwell',
      'conversation_id': 'conv1',
    };
    await _pump(tester, cancelled());
    expect(find.text('This course was cancelled'), findsOneWidget);
    expect(find.text('Coach unwell'), findsOneWidget);
    expect(find.text('Find another class'), findsOneWidget);

    await _pump(tester, cancelled(owner: true));
    expect(find.text('This course was cancelled'), findsOneWidget);
    expect(find.text('Manage course'), findsNothing);
    expect(find.text('Open chat'), findsNothing);
    expect(find.text('Find another class'), findsNothing);
  });
}
