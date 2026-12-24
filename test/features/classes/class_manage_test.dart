import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/features/classes/data/class_failures.dart';
import 'package:dabbler/features/classes/presentation/screens/class_manage_screen.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_cancel_sheet.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_formatters.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_roster_view.dart';
import 'package:dabbler/l10n/app_localizations_ar.dart';
import 'package:dabbler/l10n/app_localizations_en.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'classes_harness.dart';

Future<FakeClassesDataSource> _pump(
  WidgetTester tester, {
  Locale locale = const Locale('en'),
}) async {
  final ds = FakeClassesDataSource()
    ..classes = {'c1': classRow(owner: true, conversationId: 'conv1')};
  await pumpClasses(
    tester,
    const ClassManageScreen(classId: 'c1'),
    ds,
    locale: locale,
    partner: true,
    // Ahem draws every glyph a full em: room for the two buttons.
    size: const Size(800, 1400),
  );
  return ds;
}

void main() {
  for (final locale in locales) {
    final ar = locale.languageCode == 'ar';
    testWidgets('stats, roster and waitlist (${locale.languageCode})', (
      tester,
    ) async {
      await _pump(tester, locale: locale);
      expect(find.text('2/3'), findsOneWidget);
      expect(find.text('1/2'), findsOneWidget);
      expect(find.text('Sara M.'), findsOneWidget);
      expect(find.text('Adam S.'), findsOneWidget);
      expect(find.text(ar ? '1 من 2 دفعوا' : '1 of 2 paid'), findsOneWidget);
      expect(find.text(ar ? 'ترقية' : 'Promote'), findsOneWidget);
      expect(find.text(ar ? 'راسل المجموعة' : 'Message group'), findsOneWidget);
    });
  }

  testWidgets('the Paid toggle marks the booking', (tester) async {
    final ds = await _pump(tester);
    await tester.tap(find.byKey(ClassRosterView.paidKey('b2')));
    await settle(tester);
    final call = ds.calls.firstWhere(
      (c) => c.$1 == SupabaseConfig.rpcClassMarkPaidFn,
    );
    expect(call.$2, {'p_booking_id': 'b2', 'p_paid': true});
  });

  testWidgets('Promote moves a waitlisted player in', (tester) async {
    final ds = await _pump(tester);
    await tester.tap(find.byKey(ClassRosterView.promoteKey('p3')));
    await settle(tester);
    final call = ds.calls.firstWhere(
      (c) => c.$1 == SupabaseConfig.rpcClassPromoteWaitlistFn,
    );
    expect(call.$2, {'p_class_id': 'c1', 'p_profile_id': 'p3'});
  });

  testWidgets('Cancel asks, then sends the reason', (tester) async {
    final ds = await _pump(tester);
    await tester.tap(find.byKey(ClassManageScreen.cancelKey));
    await settle(tester);
    expect(find.text('Cancel this class?'), findsOneWidget);
    expect(find.text('Keep class'), findsOneWidget);
    expect(
      find.text(
        "2 booked players and 1 on the waitlist will be notified. This can't be undone.",
      ),
      findsOneWidget,
    );
    await tester.enterText(
      find.descendant(
        of: find.byKey(ClassCancelSheet.reasonKey),
        matching: find.byType(EditableText),
      ),
      'Pitch closed',
    );
    await tester.tap(find.byKey(ClassCancelSheet.confirmKey));
    await settle(tester);
    final call = ds.calls.firstWhere(
      (c) => c.$1 == SupabaseConfig.rpcCancelClassFn,
    );
    expect(call.$2, {'p_class_id': 'c1', 'p_reason': 'Pitch closed'});
  });

  test('the course sheet keeps the course, in EN and AR', () {
    expect(AppLocalizationsEn().classes_keep_course, 'Keep course');
    expect(AppLocalizationsAr().classes_keep_course, 'إبقاء الدورة');
  });

  testWidgets('the cancel sheet shows the keep label it is given', (
    tester,
  ) async {
    await pumpClasses(
      tester,
      const ClassCancelSheet(
        title: 't',
        description: 'd',
        confirmLabel: 'Cancel course',
        keepLabel: 'Keep course',
      ),
      FakeClassesDataSource(),
      // Ahem draws every glyph a full em: room for the two buttons.
      size: const Size(800, 1400),
    );
    expect(find.text('Keep course'), findsOneWidget);
    expect(find.text('Keep class'), findsNothing);
  });

  test('every RPC error code has EN and AR copy', () {
    final en = AppLocalizationsEn();
    final ar = AppLocalizationsAr();
    for (final code in ClassFailures.codes.keys) {
      final f = ClassFailures.from(Exception(code));
      expect(f.code, code);
      expect(
        classErrorText(en, f),
        isNot(en.classes_err_generic),
        reason: code,
      );
      expect(
        classErrorText(ar, f),
        isNot(ar.classes_err_generic),
        reason: code,
      );
    }
  });
}
