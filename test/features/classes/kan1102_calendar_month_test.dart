// KAN-1102 (7, 2): moving the calendar to another month without picking a
// day lists that month's sessions grouped by date, each under the day
// heading 1B uses, and nothing from other months. A Latin class title on an
// Arabic page reads left to right.
import 'package:dabbler/features/classes/presentation/providers/classes_providers.dart';
import 'package:dabbler/features/classes/presentation/screens/classes_screen.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_calendar_view.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'classes_harness.dart';

void main() {
  for (final locale in locales) {
    final ar = locale.languageCode == 'ar';
    final tag = locale.languageCode;

    testWidgets('next month, no day picked: grouped by date ($tag)', (
      tester,
    ) async {
      final ds = FakeClassesDataSource()
        ..listRows = <Map<String, dynamic>>[
          classRow(
            id: 'jan',
            title: 'January class',
            start: DateTime(2030, 1, 6, 18),
          ),
          classRow(id: 'a', title: 'Feb one', start: DateTime(2030, 2, 3, 18)),
          classRow(id: 'b', title: 'Feb two', start: DateTime(2030, 2, 3, 20)),
          classRow(
            id: 'c',
            title: 'Feb three',
            start: DateTime(2030, 2, 10, 18),
          ),
        ];
      await pumpClasses(
        tester,
        ClassesScreen(onOpen: (_) {}),
        ds,
        locale: locale,
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(ClassesScreen)),
      );
      container.read(classesMonthProvider.notifier).state = DateTime(2030, 1);
      container.read(classesViewProvider.notifier).state = ClassesView.calendar;
      await settle(tester);

      // The next-month arrow, as a person would move.
      await tester.tap(
        find
            .descendant(
              of: find.byKey(ClassesScreen.calendarKey),
              matching: find.byType(DabblerRoundIconButton),
            )
            .last,
      );
      await settle(tester);
      expect(container.read(classesCalendarDayProvider), isNull);

      String header(DateTime d) => tester
          .widget<DabblerText>(find.byKey(ClassesScreen.monthDayHeaderKey(d)))
          .data!;
      expect(header(DateTime(2030, 2, 3)), ar ? 'كلاسين' : '2 classes');
      expect(header(DateTime(2030, 2, 10)), ar ? 'كلاس واحد' : '1 class');
      expect(find.byType(ClassTimelineRow), findsNWidgets(3));
      // Another month's session is not in this month's list.
      expect(find.text('January class'), findsNothing);
      // Each group's date heading comes before its rows.
      final feb3 = tester.getTopLeft(
        find.byKey(ClassesScreen.monthDayHeaderKey(DateTime(2030, 2, 3))),
      );
      final feb10 = tester.getTopLeft(
        find.byKey(ClassesScreen.monthDayHeaderKey(DateTime(2030, 2, 10))),
      );
      expect(tester.getTopLeft(find.text('Feb one')).dy, greaterThan(feb3.dy));
      expect(
        tester.getTopLeft(find.text('Feb three')).dy,
        greaterThan(feb10.dy),
      );
      expect(tester.getTopLeft(find.text('Feb two')).dy, lessThan(feb10.dy));

      // KAN-1102 (2): the Latin title reads LTR on an Arabic page.
      expect(
        Directionality.of(tester.element(find.text('Feb one'))),
        TextDirection.ltr,
      );
    });
  }
}
