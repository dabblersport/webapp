// KAN-1093 QA rework: the free/paid booked screen (D8), the listing head
// (D9), the empty card (D11) and the Latin title on an Arabic page (D13).
// Renders: --dart-define=CLASSES_SHOTS_DIR=<dir>.

import 'package:dabbler/features/classes/presentation/providers/classes_providers.dart';
import 'package:dabbler/features/classes/presentation/screens/class_detail_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/classes_screen.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_detail_parts.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_outcome_screens.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';
import 'classes_harness.dart';
import 'classes_render_support.dart';

final DateTime _now = DateTime(2032, 1, 5, 3);

Finder _action(String text) => find.descendant(
  of: find.byKey(ClassDetailScreen.actionKey),
  matching: find.text(text),
);

void main() {
  setUpAll(loadRenderFonts);

  for (final locale in locales) {
    final ar = locale.languageCode == 'ar';
    final tag = ar ? 'AR' : 'EN';

    for (final paid in <bool>[true, false]) {
      final name = paid ? 'paid' : 'free';
      testWidgets('7A $name: pay at venue and the cash step ($tag)', (
        tester,
      ) async {
        final ds = FakeClassesDataSource()
          ..classes = {
            'c1': classRow(
              start: DateTime(2032, 1, 5, 18),
              price: paid ? 60 : 0,
            ),
          };
        await pumpFrame(
          tester,
          const ClassDetailScreen(classId: 'c1'),
          ds,
          locale,
          now: _now,
        );
        expect(
          find.textContaining(ar ? 'الدفع في المكان' : 'Pay at venue'),
          paid ? findsOneWidget : findsNothing,
        );
        await shootClasses(tester, '2A_${name}_$tag');
        await tester.tap(_action(ar ? 'احجز' : 'Book'));
        await settle(tester);
        expect(find.byType(ClassBookedScreen), findsOneWidget);
        expect(
          find.textContaining(
            ar ? 'أحضر نقدًا أو بطاقة للمدرب' : 'Bring cash or card',
          ),
          paid ? findsOneWidget : findsNothing,
        );
        expect(
          find.textContaining(
            ar ? 'يمكنك المغادرة حتى' : 'You can leave until',
          ),
          findsOneWidget,
        );
        await shootClasses(tester, '7A_${name}_$tag');
      });
    }

    testWidgets('1A-1C head: muted tabs, band ends at the rail ($tag)', (
      tester,
    ) async {
      await pumpFrame(
        tester,
        ClassesScreen(onOpen: (_) {}),
        // KAN-1103: 1C is the calendar's day without classes, so the sport
        // has one on another date.
        FakeClassesDataSource()
          ..listRows = [classRow(start: DateTime(2032, 1, 20, 18))],
        locale,
        now: _now,
      );
      ProviderScope.containerOf(
        tester.element(find.byType(ClassesScreen)),
      ).read(classesViewProvider.notifier).state = ClassesView.calendar;
      await settle(tester);
      final tabs = tester.widget<DabblerTabs>(find.byType(DabblerTabs));
      expect(tabs.mutedInactive, isTrue);
      final page = tester.widget<DabblerListingPage>(
        find.byType(DabblerListingPage),
      );
      // KAN-1116: the frames end the band at the tab line.
      expect(page.bandBottom, 0);
      // 1C: the plain well and the one-line copy, with Clear filters.
      final empty = tester.widget<DabblerEmptyState>(
        find.byType(DabblerEmptyState),
      );
      expect(empty.plainWell, isTrue);
      expect(find.text(ar ? 'مسح الفلاتر' : 'Clear filters'), findsOneWidget);
      final copy = tester.renderObject<RenderParagraph>(
        find.text(
          ar
              ? 'لا شيء بالقرب منك هذا الأسبوع. جرّب رياضة أو أسبوعًا آخر.'
              : 'Nothing near you this week. Try another sport or week.',
        ),
      );
      expect(
        copy.getMaxIntrinsicWidth(double.infinity),
        lessThanOrEqualTo(copy.size.width + 0.5),
        reason: 'the empty copy holds one line',
      );
    });
  }

  testWidgets('a Latin title on an Arabic page keeps the Latin display face', (
    tester,
  ) async {
    final ds = FakeClassesDataSource()
      ..classes = {'c1': classRow(title: 'Junior Football Skills')};
    await pumpFrame(
      tester,
      const ClassDetailScreen(classId: 'c1'),
      ds,
      const Locale('ar'),
      now: _now,
    );
    final title = find.descendant(
      of: find.byType(ClassDisplayTitle),
      matching: find.text('Junior Football Skills'),
    );
    expect(Directionality.of(tester.element(title)), TextDirection.ltr);
    final para = tester.renderObject<RenderParagraph>(title);
    expect(
      para.text.style?.fontFamily,
      DabblerType.displaySection.resolve(DabblerTypeScript.latin).fontFamily,
    );
  });
}
