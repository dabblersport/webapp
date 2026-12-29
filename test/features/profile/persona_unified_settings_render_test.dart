import 'package:dabbler/features/profile/presentation/screens/settings/settings_profiles.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';

/// KAN-647 / KAN-1084: every account has one profile, so the Settings
/// Profiles group offers Edit profile and nothing else — no add, switch or
/// convert entry. Pumped LTR and RTL.
class _Host extends ConsumerStatefulWidget {
  const _Host();
  @override
  ConsumerState<_Host> createState() => _HostState();
}

class _HostState extends ConsumerState<_Host>
    with SettingsProfilesMixin<_Host> {
  @override
  Widget build(BuildContext context) => DabblerPage(
    body: SingleChildScrollView(child: buildProfileSection(context)),
  );
}

Future<void> _pump(WidgetTester tester, Locale locale) async {
  tester.view.physicalSize = const Size(393, 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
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
        home: const _Host(),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  setUpAll(loadRenderFonts);

  for (final locale in const [Locale('en'), Locale('ar')]) {
    final dir = locale.languageCode == 'ar' ? 'rtl' : 'ltr';
    final l10n = lookupAppLocalizations(locale);

    testWidgets('Profiles offers Edit profile only, no add-profile — $dir', (
      tester,
    ) async {
      await _pump(tester, locale);
      expect(tester.takeException(), isNull);
      expect(find.text(l10n.profile_btn_edit), findsOneWidget);
      expect(find.text(l10n.settings_organiser_title), findsNothing);
      expect(find.text(l10n.set_username_title_new_profile), findsNothing);
      expect(find.byType(DabblerInputRow), findsOneWidget);
    });
  }
}
