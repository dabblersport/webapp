/// KAN-1095 QA: the routed Create game sheet's scrim and the top bars' back
/// button speak the viewer's language; English is unchanged.
library;

import 'dart:io';

import 'package:dabbler/app/routes/placeholder_screen.dart';
import 'package:dabbler/features/games/presentation/widgets/game_composer_sheet_page.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

const _delegates = <LocalizationsDelegate<dynamic>>[
  AppLocalizations.delegate,
  GlobalMaterialLocalizations.delegate,
  GlobalWidgetsLocalizations.delegate,
  GlobalCupertinoLocalizations.delegate,
];

Future<void> _pumpRouted(WidgetTester tester, Locale locale) async {
  final router = GoRouter(
    initialLocation: '/create-game',
    routes: [
      GoRoute(path: '/', builder: (_, _) => const SizedBox.expand()),
      GoRoute(
        path: '/create-game',
        pageBuilder: (_, _) =>
            const GameComposerSheetPage(child: Text('composer body')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: _delegates,
      theme: DabblerDesignSystemTheme.withTokens(ThemeData()),
      routerConfig: router,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final cases = <Locale, List<String>>{
    const Locale('en'): ['Dismiss', 'Back'],
    const Locale('ar'): ['إخفاء', 'رجوع'],
  };

  for (final entry in cases.entries) {
    final locale = entry.key;
    final want = entry.value;

    testWidgets('routed composer scrim label in ${locale.languageCode}', (
      tester,
    ) async {
      await _pumpRouted(tester, locale);
      expect(find.text('composer body'), findsOneWidget);
      final sheet = tester.widget<DabblerSheet>(find.byType(DabblerSheet));
      expect(sheet.scrimLabel, want[0]);
    });

    testWidgets('top bar back label in ${locale.languageCode}', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: _delegates,
          theme: DabblerDesignSystemTheme.withTokens(ThemeData()),
          home: const PlaceholderScreen(title: 'X'),
        ),
      );
      await tester.pumpAndSettle();
      final bar = tester.widget<DabblerNavigationTopBar>(
        find.byType(DabblerNavigationTopBar),
      );
      expect(bar.backLabel, want[1]);
    });
  }

  test('every titled top bar with a back button passes a backLabel', () {
    final call = RegExp(r'\bDabblerNavigationTopBar\.titled\s*\(');
    final offenders = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final s = f.readAsStringSync();
      for (final m in call.allMatches(s)) {
        var i = m.end;
        var depth = 1;
        while (depth > 0 && i < s.length) {
          if (s[i] == '(') depth++;
          if (s[i] == ')') depth--;
          i++;
        }
        final body = s.substring(m.end, i);
        if (body.contains('onBack') && !body.contains('backLabel')) {
          offenders.add(f.path);
        }
      }
    }
    expect(offenders, isEmpty);
  });
}
