// KAN-1102 (10): on the signed-out screens, picking Arabic inside the open
// language sheet turns the sheet's own title Arabic too ("اللغة"), not only
// the rows behind it.
import 'package:dabbler/core/providers/locale_provider.dart';
import 'package:dabbler/features/auth_onboarding/presentation/providers/selected_country_provider.dart';
import 'package:dabbler/features/auth_onboarding/presentation/widgets/auth_entry_parts.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _SwitchLocale extends StateNotifier<Locale> implements LocaleNotifier {
  _SwitchLocale() : super(const Locale('en'));

  @override
  Future<void> setLocale(Locale locale) async => state = locale;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Country extends StateNotifier<AsyncValue<String>>
    implements SelectedCountryNotifier {
  _Country() : super(const AsyncValue<String>.data('AE'));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('the language sheet title follows the language picked in it', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localeProvider.overrideWith((ref) => _SwitchLocale()),
          selectedCountryProvider.overrideWith((ref) => _Country()),
        ],
        child: Consumer(
          builder: (context, ref, _) => MaterialApp(
            locale: ref.watch(localeProvider),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: DabblerDesignSystemTheme.withTokens(ThemeData.light()),
            home: const Scaffold(body: Center(child: AuthLocaleChips())),
          ),
        ),
      ),
    );
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Language'), findsOneWidget);

    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();
    expect(find.text('اللغة'), findsOneWidget);
    expect(find.text('Language'), findsNothing);
  });
}
