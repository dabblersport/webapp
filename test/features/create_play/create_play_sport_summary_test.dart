// KAN-1091 QA (D1): the composer's "Sport · Padel · Change" row, in English
// and Arabic.

import 'package:dabbler/core/navigation/form_close.dart';
import 'package:dabbler/features/create_play/presentation/widgets/create_play_sport_summary.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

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

  for (final (width, asks) in const [(390.0, false), (1440.0, true)]) {
    testWidgets('Change at ${width.toInt()} ${asks ? 'asks' : 'does not ask'} '
        'before it drops what was typed (KAN-1138)', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final typed = TextEditingController();
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, __) => const Text('below')),
          GoRoute(
            path: '/form',
            builder: (_, __) => FormCloseScope(
              child: UnsavedInput(
                values: () => [typed.text],
                child: Scaffold(
                  body: Builder(
                    builder: (context) => CreatePlaySportSummary(
                      name: 'Padel',
                      onChange: () => changeSportFromComposer(context, 's1'),
                    ),
                  ),
                ),
              ),
            ),
          ),
          GoRoute(
            path: RoutePaths.createPlay,
            builder: (_, state) => Text('step 0 ${state.uri.query}'),
          ),
        ],
      );
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: DabblerDesignSystemTheme.withTokens(renderThemeBase()),
        ),
      );
      router.push('/form');
      await tester.pumpAndSettle();
      typed.text = 'Something typed';
      final change = find.byKey(CreatePlaySportSummary.changeKey);
      await tester.tap(change);
      await tester.pumpAndSettle();
      if (asks) {
        expect(find.byType(DabblerDialog), findsOneWidget);
        await tester.tap(find.text('Keep editing'));
        await tester.pumpAndSettle();
        expect(change, findsOneWidget);
        await tester.tap(change);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Discard'));
        await tester.pumpAndSettle();
      }
      expect(find.byType(DabblerDialog), findsNothing);
      expect(find.text('step 0 sport=s1'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      expect(find.text('below'), findsOneWidget);
    });
  }
}
