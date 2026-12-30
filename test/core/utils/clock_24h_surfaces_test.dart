// KAN-1096 part 2: the pickers' 24-hour mode, and the surfaces that moved to
// the clock helper last (composer limit, admin, transactions, availability).
import 'package:dabbler/core/services/theme_service.dart';
import 'package:dabbler/features/admin/presentation/screens/moderation_queue_screen.dart';
import 'package:dabbler/features/admin/presentation/screens/safety_overview_screen.dart';
import 'package:dabbler/features/explore/presentation/widgets/upcoming_rail.dart';
import 'package:dabbler/features/games/presentation/screens/game_composer_screen.dart';
import 'package:dabbler/features/misc/presentation/screens/transaction_details_sheet.dart';
import 'package:dabbler/features/profile/presentation/screens/theme_settings_screen.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile_edit/profile_edit_models.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/services/moderation_service.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/profile/settings_render_support.dart';
import '../../support/render_mode.dart';

String _texts(WidgetTester tester) => tester
    .widgetList<RichText>(find.byType(RichText))
    .map((r) => r.text.toPlainText())
    .join('\n')
    .replaceAll('\u202F', ' ');

Future<void> _pump(
  WidgetTester tester,
  Widget home,
  Locale locale, {
  required bool use24h,
  List<Override> overrides = const [],
}) async {
  tester.platformDispatcher.alwaysUse24HourFormatTestValue = use24h;
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  // Tall, so lazily built rows below the fold exist.
  await pumpSettings(
    tester,
    home,
    locale,
    overrides: overrides,
    size: const Size(393, 2400),
  );
}

Finder _hour(String label) => find.descendant(
  of: find.byKey(DabblerTimePicker.hourColumnKey),
  matching: find.text(label),
);

void main() {
  setUpAll(loadRenderFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final locale in const [Locale('en'), Locale('ar')]) {
    final lang = locale.languageCode;
    final pm = lang == 'ar' ? 'م' : 'PM';

    testWidgets('[$lang] composer picker: 24h has no AM/PM, 18 is 18:00', (
      tester,
    ) async {
      final pending = ValueNotifier(const TimeOfDay(hour: 17, minute: 0));
      final sheet = Scaffold(body: ComposerTimeSheet(pending: pending));
      await _pump(tester, sheet, locale, use24h: true);
      expect(find.byKey(DabblerTimePicker.amKey), findsNothing);
      expect(find.byKey(DabblerTimePicker.pmKey), findsNothing);
      await tester.tap(_hour('18'));
      await settleSettings(tester);
      expect(pending.value, const TimeOfDay(hour: 18, minute: 0));
      expect(find.text('18:00'), findsOneWidget);
    });

    testWidgets('[$lang] composer picker: 12h keeps the AM/PM control', (
      tester,
    ) async {
      final pending = ValueNotifier(const TimeOfDay(hour: 17, minute: 0));
      final sheet = Scaffold(body: ComposerTimeSheet(pending: pending));
      await _pump(tester, sheet, locale, use24h: false);
      expect(find.byKey(DabblerTimePicker.pmKey), findsOneWidget);
      await tester.tap(_hour('6'));
      await settleSettings(tester);
      expect(pending.value, const TimeOfDay(hour: 18, minute: 0));
    });

    testWidgets('[$lang] theme schedule picker: 24h saves 18:00', (
      tester,
    ) async {
      final theme = ThemeService();
      final before = theme.nightStartTime;
      await theme.setAutoThemeEnabled(true);
      await theme.setNightStartTime(const TimeOfDay(hour: 17, minute: 0));
      await _pump(tester, const ThemeSettingsScreen(), locale, use24h: true);
      final row = find.text(lookupAppLocalizations(locale).appr_night_title);
      await tester.ensureVisible(row);
      await tester.pump();
      await tester.tap(row);
      await settleSettings(tester);
      expect(find.byKey(DabblerTimePicker.amKey), findsNothing);
      await tester.tap(_hour('18'));
      await tester.pump();
      await tester.tap(find.byKey(DabblerTimePicker.confirmKey));
      await settleSettings(tester);
      expect(theme.nightStartTime, const TimeOfDay(hour: 18, minute: 0));
      await theme.setAutoThemeEnabled(false);
      await theme.setNightStartTime(before);
    });

    testWidgets('[$lang] admin overview and transaction sheet', (tester) async {
      final at = DateTime(2026, 10, 1, 18, 5);
      final overrides = [
        isAdminProvider.overrideWith((ref) async => true),
        safetyOverviewProvider.overrideWith(
          (ref) async => SafetyOverview(
            reportsOpen: 1,
            activeEnforcements: 1,
            takedownsActive: 1,
            audits24h: 1,
            asOf: at,
          ),
        ),
      ];
      final sheet = Scaffold(
        body: TransactionDetailsSheet(
          transaction: {
            'id': 't1',
            'title': 'Court',
            'currency': 'AED',
            'paymentMethod': 'Card',
            'recipient': 'Club',
            'category': 'Games',
            'type': 'game_payment',
            'status': 'completed',
            'amount': 10.0,
            'date': at,
          },
        ),
      );
      for (final (use24h, want) in [(false, '6:05 $pm'), (true, '18:05')]) {
        await _pump(
          tester,
          const SafetyOverviewScreen(),
          locale,
          use24h: use24h,
          overrides: overrides,
        );
        expect(_texts(tester), contains('Oct 01, 2026 $want'));
        await tester.pumpWidget(const SizedBox());
        await _pump(tester, sheet, locale, use24h: use24h);
        expect(_texts(tester), contains('Oct 1, 2026 • $want'));
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('[$lang] the Upcoming row of Play and Games', (tester) async {
      final row = Scaffold(
        body: UpcomingRow(
          now: DateTime(2026, 10, 1, 9),
          items: [
            UpcomingEvent(
              id: 'g1',
              title: 'Game',
              toneIndex: 0,
              onTap: () {},
              startAt: DateTime(2026, 10, 1, 18, 5),
            ),
          ],
        ),
      );
      for (final (use24h, want) in [(false, '6:05 $pm'), (true, '18:05')]) {
        await _pump(tester, row, locale, use24h: use24h);
        expect(_texts(tester).replaceAll('\u00a0', ' '), contains(want));
        await tester.pumpWidget(const SizedBox());
      }
    });

    test('[$lang] availability hours and the daily-limit reset', () {
      String hour(bool h24) =>
          ProfileEditSports.formatHour(18, use24h: h24, locale: lang);
      expect(hour(false), '6:00 $pm');
      expect(hour(true), '18:00');
      final e = GameComposerError(
        GameComposerErrorCode.dailyLimit,
        resetAt: DateTime(2026, 10, 12, 18, 30),
      );
      final l = lookupAppLocalizations(locale);
      String reset(bool h24) =>
          DabblerType.toWesternDigits(e.text(l, lang, use24h: h24));
      expect(reset(false).replaceAll('\u202F', ' '), contains('6:30 $pm'));
      expect(reset(true), contains('18:30'));
    });
  }
}
