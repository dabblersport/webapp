/// KAN-1095: the composer time picker's screen-reader labels and the sheet
/// scrim's "Dismiss" label speak the viewer's language; English is unchanged.
library;

import 'package:dabbler/features/games/presentation/screens/game_composer_screen.dart'
    show ComposerTimeSheet;
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler/utils/transitions/app_sheet_route.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

late BuildContext _ctx;

Future<void> _pump(WidgetTester tester, Locale locale, Widget child) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: DabblerDesignSystemTheme.withTokens(ThemeData()),
      home: Scaffold(
        body: Builder(
          builder: (context) {
            _ctx = context;
            return SingleChildScrollView(child: child);
          },
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final cases = <Locale, List<String>>{
    const Locale('en'): ['Hour', 'Minute', 'AM or PM', 'Dismiss'],
    const Locale('ar'): ['الساعة', 'الدقيقة', 'صباحًا أو مساءً', 'إخفاء'],
  };

  for (final entry in cases.entries) {
    final locale = entry.key;
    final want = entry.value;

    testWidgets('time picker column labels in ${locale.languageCode}', (
      tester,
    ) async {
      final pending = ValueNotifier(const TimeOfDay(hour: 18, minute: 0));
      await _pump(tester, locale, ComposerTimeSheet(pending: pending));
      final picker = tester.widget<DabblerTimePicker>(
        find.byType(DabblerTimePicker),
      );
      expect(picker.hourColumnLabel, want[0]);
      expect(picker.minuteColumnLabel, want[1]);
      expect(picker.periodLabel, want[2]);
    });

    testWidgets('time picker meridiem in ${locale.languageCode}', (
      tester,
    ) async {
      final pending = ValueNotifier(const TimeOfDay(hour: 18, minute: 0));
      await _pump(tester, locale, ComposerTimeSheet(pending: pending));
      final ar = locale.languageCode == 'ar';
      expect(find.text(ar ? 'ص' : 'AM'), findsOneWidget);
      expect(find.text(ar ? 'م' : 'PM'), findsOneWidget);
      expect(find.byKey(DabblerTimePicker.valueKey), findsOneWidget);
      final readout = tester
          .widget<Text>(find.byKey(DabblerTimePicker.valueKey))
          .data;
      // intl separates with U+202F in English, as the time chip does.
      expect(readout!.replaceAll('\u202f', ' '), ar ? '6:00 م' : '6:00 PM');
    });

    testWidgets('sheet scrim label in ${locale.languageCode}', (tester) async {
      await _pump(tester, locale, const SizedBox());
      showAppSheet<void>(context: _ctx, builder: (_) => const SizedBox());
      await tester.pumpAndSettle();
      final route = tester
          .widget<DabblerSheet>(find.byType(DabblerSheet))
          .scrimLabel;
      expect(route, want[3]);
    });
  }
}
