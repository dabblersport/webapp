// KAN-1091 QA (D1): the composer's "Sport · Padel · Change" row, in English
// and Arabic.

import 'package:dabbler/features/create_play/presentation/widgets/create_play_sport_summary.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';

void main() {
  for (final (locale, label, name, change) in const [
    (Locale('en'), 'Sport', 'Padel', 'Change'),
    (Locale('ar'), 'الرياضة', 'بادل', 'غيّر'),
  ]) {
    testWidgets('label, sport and Change — ${locale.languageCode}', (
      tester,
    ) async {
      var changed = 0;
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: DabblerDesignSystemTheme.withTokens(renderThemeBase()),
          home: Scaffold(
            body: CreatePlaySportSummary(
              name: name,
              sportKey: 'padel',
              onChange: () => changed++,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(label), findsOneWidget);
      expect(find.text(name), findsOneWidget);
      expect(find.text(change), findsOneWidget);
      await tester.tap(find.byKey(CreatePlaySportSummary.changeKey));
      await tester.pump();
      expect(changed, 1);
    });
  }
}
