import 'dart:io';
import 'dart:ui' as ui;

import 'package:dabbler/features/auth_onboarding/presentation/screens/welcome_screen.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';
import '../home/home_test_harness.dart';

/// KAN-1103: a new partner's welcome speaks to hosts and coaches, and every
/// line fits on small phones. Renders:
/// `--dart-define=PARTNER_WELCOME_DIR=<dir>`.
const String _dir = String.fromEnvironment('PARTNER_WELCOME_DIR');

void main() {
  setUpAll(() async {
    await initHomeTestSupabase();
    await loadRenderFonts();
  });

  for (final size in const [Size(393, 852), Size(360, 740)]) {
    for (final locale in const [Locale('en'), Locale('ar')]) {
      final name =
          'partner-welcome-${locale.languageCode}-'
          '${size.width.toInt()}x${size.height.toInt()}';
      testWidgets(name, (tester) async {
        DabblerSportBackgroundRegistry.registerConventionalMainArtwork(
          DabblerSportBackgroundRegistry.mainPopulated,
          DabblerSportBackgroundRegistry.assetPackage,
        );
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        tester.view.padding = const FakeViewPadding(top: 50, bottom: 34);
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              locale: locale,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: DabblerDesignSystemTheme.withFonts(
                DabblerDesignSystemTheme.withTokens(renderThemeBase()),
                locale: locale,
              ),
              builder: (context, child) =>
                  RepaintBoundary(key: const Key('shot'), child: child),
              home: WelcomeScreen(
                displayName: 'Marcus Adeyemi',
                personaType: 'partner',
                primarySportKey: 'football',
                savedSportLoader: () async => null,
              ),
            ),
          ),
        );
        for (var i = 0; i < 8; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 60)),
          );
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(tester.takeException(), isNull);

        final l = await AppLocalizations.delegate.load(locale);
        for (final line in [
          l.persona_host_headline,
          l.persona_host_principle,
          l.persona_host_list_title.toUpperCase(),
          l.persona_host_item1,
          l.persona_host_item2,
          l.persona_host_item3,
          l.persona_host_cta,
        ]) {
          final text = find.text(line);
          expect(text, findsOneWidget, reason: line);
          final rect = tester.getRect(text);
          expect(rect.left, greaterThanOrEqualTo(0), reason: line);
          expect(rect.right, lessThanOrEqualTo(size.width), reason: line);
          expect(rect.top, greaterThanOrEqualTo(0), reason: line);
          expect(rect.bottom, lessThanOrEqualTo(size.height), reason: line);
          final paragraph = tester.renderObject<RenderParagraph>(
            find.descendant(of: text, matching: find.byType(RichText)).first,
          );
          expect(paragraph.didExceedMaxLines, isFalse, reason: line);
        }

        if (_dir.isEmpty) return;
        await tester.runAsync(() async {
          final boundary =
              tester.renderObject(find.byKey(const Key('shot')))
                  as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 2);
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          Directory(_dir).createSync(recursive: true);
          File('$_dir/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
        });
      });
    }
  }
}
