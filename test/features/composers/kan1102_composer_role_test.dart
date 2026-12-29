// KAN-1102 (3): Create post shows the role under the name in the app's
// language, with the feed's mapping (a legacy persona reads as Contributor,
// host as Partner).
import 'package:dabbler/data/models/social/vibe.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/social/presentation/screens/post_composer_screen.dart';
import 'package:dabbler/features/social/providers/post_providers.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';
import '../home/home_test_harness.dart';

Future<void> _pump(WidgetTester tester, Locale locale, String persona) async {
  tester.view.physicalSize = const Size(393, 852);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        vibesProvider.overrideWith((ref) async => const <Vibe>[]),
        activeProfileTypeProvider.overrideWith((ref) => persona),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        builder: (context, child) => DabblerToastProvider(child: child!),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: DabblerDesignSystemTheme.withFonts(
          DabblerDesignSystemTheme.withTokens(renderThemeBase()),
          locale: locale,
        ),
        home: const DabblerPage(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: PostComposerScreen(),
          ),
        ),
      ),
    ),
  );
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() async {
    await initHomeTestSupabase();
    await loadRenderFonts();
  });

  final cases = <(Locale, String, String)>[
    (const Locale('ar'), 'player', 'مساهم'),
    (const Locale('ar'), 'contributor', 'مساهم'),
    (const Locale('ar'), 'host', 'شريك'),
    (const Locale('en'), 'partner', 'Partner'),
  ];
  for (final (locale, persona, label) in cases) {
    testWidgets('${locale.languageCode}: $persona reads "$label"', (
      tester,
    ) async {
      await _pump(tester, locale, persona);
      expect(find.text(label), findsOneWidget);
      if (locale.languageCode == 'ar') {
        expect(find.text('Contributor'), findsNothing);
      }
      await tester.pumpWidget(const SizedBox());
    });
  }
}
