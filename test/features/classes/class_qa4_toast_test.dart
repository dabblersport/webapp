// KAN-1093 re-QA 4, D2: the class toasts sit on the 18 margin and 12 above
// the pinned action bar under the app's real toast host
// (ShellAwareToastProvider), which used to drop the placement.

import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/core/feedback/shell_toast_bridge.dart';
import 'package:dabbler/features/classes/presentation/screens/class_detail_screen.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_bottom_bar.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'classes_harness.dart';

/// Leaving really drops the booking, and the class comes back a moment
/// later (a network read): the booked bar, with its "You're booked" line,
/// shrinks only after the leave toast is up (QA round 4, A1).
class _LeavingDataSource extends FakeClassesDataSource {
  @override
  Future<Map<String, dynamic>> getClass(String classId) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return super.getClass(classId);
  }

  @override
  Future<Map<String, dynamic>> call(
    String fn,
    Map<String, dynamic> params,
  ) async {
    final r = await super.call(fn, params);
    if (fn == SupabaseConfig.rpcLeaveClassFn) {
      classes['c1'] = classRow(start: DateTime(2030, 1, 6, 10));
    }
    return r;
  }
}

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

  for (final ar in [false, true]) {
    final lang = ar ? 'AR' : 'EN';
    testWidgets('$lang: "You left" stays 12 above the bar once it shrinks', (
      tester,
    ) async {
      final ds = _LeavingDataSource()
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
      final booked = tester.getRect(find.byType(ClassBottomBar));
      await tester.tap(inAction(ar ? 'مغادرة الحصة' : 'Leave class'));
      await settle(tester);
      await tester.tap(find.text(ar ? 'مغادرة' : 'Leave').last);
      // The leave, then the 250 ms read of the class.
      await settle(tester);
      await expectPlaced(tester);
      // The bar did shrink: the toast followed it.
      expect(
        tester.getRect(find.byType(ClassBottomBar)).top,
        greaterThan(booked.top),
      );
    });
  }

  testWidgets('Undo on "You left" answers a tap and books again', (
    tester,
  ) async {
    final ds = _LeavingDataSource()
      ..classes['c1'] = classRow(
        myStatus: 'booked',
        start: DateTime(2030, 1, 6, 10),
      );
    await pumpClasses(
      tester,
      const ClassDetailScreen(classId: 'c1'),
      ds,
      size: const Size(390, 844),
      toastHost: (child) => ShellAwareToastProvider(child: child),
    );
    await tester.tap(inAction('Leave class'));
    await settle(tester);
    await tester.tap(find.text('Leave').last);
    await settle(tester);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    int bookings() =>
        ds.calls.where((c) => c.$1 == SupabaseConfig.rpcBookClassFn).length;
    expect(bookings(), 0);
    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(bookings(), 1);
    await tester.pump(const Duration(seconds: 6));
  });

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
