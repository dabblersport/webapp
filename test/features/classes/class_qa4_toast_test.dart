// KAN-1093 re-QA 4, D2: the class toasts sit on the 18 margin and 12 above
// the pinned action bar under the app's real toast host
// (ShellAwareToastProvider), which used to drop the placement.

import 'package:dabbler/core/feedback/shell_toast_bridge.dart';
import 'package:dabbler/features/classes/presentation/screens/class_detail_screen.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_bottom_bar.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'classes_harness.dart';

void main() {
  Finder inAction(String text) => find.descendant(
    of: find.byKey(ClassDetailScreen.actionKey),
    matching: find.text(text),
  );

  Future<void> expectPlaced(WidgetTester tester) async {
    // The shell-aware host shows the toast after the frame.
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final toast = tester.getRect(find.byType(DabblerToast));
    final bar = tester.getRect(find.byType(ClassBottomBar));
    expect(toast.left, DabblerSpacing.space6);
    expect(toast.right, 390 - DabblerSpacing.space6);
    expect(toast.bottom, moreOrLessEquals(bar.top - DabblerSpacing.space4));
    await settle(tester);
    await tester.pump(const Duration(seconds: 6));
  }

  for (final ar in [false, true]) {
    final lang = ar ? 'AR' : 'EN';
    testWidgets('$lang: "You left" sits above the bar on the margin', (
      tester,
    ) async {
      final ds = FakeClassesDataSource()
        ..classes['c1'] = classRow(
          myStatus: 'booked',
          start: DateTime(2030, 1, 6, 10),
        );
      await pumpClasses(
        tester,
        const ClassDetailScreen(classId: 'c1'),
        ds,
        locale: Locale(ar ? 'ar' : 'en'),
        size: const Size(390, 844),
        toastHost: (child) => ShellAwareToastProvider(child: child),
      );
      await tester.tap(inAction(ar ? 'مغادرة الحصة' : 'Leave class'));
      await settle(tester);
      await tester.tap(find.text(ar ? 'مغادرة' : 'Leave').last);
      await expectPlaced(tester);
    });
  }

  testWidgets('"Book this class to chat" sits above the bar on the margin', (
    tester,
  ) async {
    final ds = FakeClassesDataSource()
      ..classes['c1'] = classRow(start: DateTime(2030, 1, 7, 18));
    await pumpClasses(
      tester,
      const ClassDetailScreen(classId: 'c1'),
      ds,
      size: const Size(390, 844),
      toastHost: (child) => ShellAwareToastProvider(child: child),
    );
    await tester.tap(find.byKey(ClassBottomBar.chatKey));
    await expectPlaced(tester);
  });
}
