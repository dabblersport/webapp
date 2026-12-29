import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/features/classes/presentation/screens/class_detail_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/course_detail_screen.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_detail_parts.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_outcome_screens.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_tags.dart';
import 'package:dabbler/features/classes/presentation/widgets/course_parts.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';
import 'classes_harness.dart';

/// KAN-1093 design rework: the structure of the §2, §3 and §7 frames.
void main() {
  // On a large window 7B is a column of 640 (KAN-1129), too narrow for the
  // test font's em-wide glyphs.
  setUpAll(loadRenderFonts);

  const wide = Size(800, 1400);

  for (final locale in locales) {
    final ar = locale.languageCode == 'ar';
    final tag = locale.languageCode;

    testWidgets('2A detail: accent band, tags, host and share ($tag)', (
      tester,
    ) async {
      await pumpClasses(
        tester,
        const ClassDetailScreen(classId: 'c1'),
        FakeClassesDataSource()..classes = {'c1': classRow()},
        locale: locale,
        size: wide,
      );
      expect(find.byType(ClassDetailBand), findsOneWidget);
      expect(find.byKey(ClassDetailBand.shareKey), findsOneWidget);
      expect(find.byType(ClassCourseTag), findsNothing);
      expect(find.text('Coach Karim'), findsWidgets);
    });

    testWidgets('3A course: schedule, price tiles, sessions ($tag)', (
      tester,
    ) async {
      await pumpClasses(
        tester,
        const CourseDetailScreen(courseId: 'co1'),
        FakeClassesDataSource()..courses = {'co1': courseRow()},
        locale: locale,
        size: wide,
      );
      expect(find.byType(ClassDetailBand), findsOneWidget);
      // The brand pill of the head, not the cards' accent tag.
      expect(find.byType(ClassCourseTag), findsNothing);
      expect(find.text(ar ? 'كورس' : 'Course'), findsOneWidget);
      expect(find.byType(CourseScheduleCard), findsOneWidget);
      expect(find.byType(CoursePriceTile), findsNWidgets(2));
      expect(find.byType(CourseSessionsCard), findsOneWidget);
      expect(find.text(ar ? 'الجدول' : 'Schedule'), findsOneWidget);
      expect(find.text(ar ? 'الكورس كامل' : 'full course'), findsOneWidget);
      expect(find.text(ar ? 'حضور فردي' : 'drop-in'), findsOneWidget);
    });

    testWidgets('7B steps and position on the art screen ($tag)', (
      tester,
    ) async {
      final ds = _WaitlistDs()..classes = {'c1': classRow(spotsLeft: 0)};
      await pumpClasses(
        tester,
        const ClassDetailScreen(classId: 'c1'),
        ds,
        locale: locale,
        size: wide,
      );
      await tester.tap(
        find.descendant(
          of: find.byKey(ClassDetailScreen.actionKey),
          matching: find.text(ar ? 'انضم لقائمة الانتظار' : 'Join waitlist'),
        ),
      );
      await settle(tester);
      expect(find.byType(ClassOutcomeFrame), findsOneWidget);
      expect(find.byType(ClassSummaryCard), findsOneWidget);
      expect(find.byKey(ClassWaitlistScreen.positionKey), findsOneWidget);
      expect(find.text(ar ? 'تمام' : 'Got it'), findsOneWidget);
      // Close returns to the class.
      await tester.tap(find.byKey(ClassOutcomeFrame.closeKey));
      await settle(tester);
      expect(find.byType(ClassOutcomeFrame), findsNothing);
    });
  }

  testWidgets('7A Booked shows the art screen with both buttons', (
    tester,
  ) async {
    await pumpClasses(
      tester,
      const ClassDetailScreen(classId: 'c1'),
      FakeClassesDataSource()
        ..classes = {'c1': classRow(start: DateTime(2030, 1, 7, 18))},
      size: wide,
    );
    await tester.tap(
      find.descendant(
        of: find.byKey(ClassDetailScreen.actionKey),
        matching: find.text('Book'),
      ),
    );
    await settle(tester);
    expect(find.byType(ClassBookedScreen), findsOneWidget);
    expect(find.text('Booked! See you Monday'), findsOneWidget);
    expect(find.byKey(ClassBookedScreen.calendarKey), findsOneWidget);
    final button = tester.widget<DabblerButton>(
      find.byKey(ClassBookedScreen.calendarKey),
    );
    expect(button.tone, DabblerButtonTone.secondary);
  });
}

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
