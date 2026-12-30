import 'package:dabbler/core/navigation/back_or_tab.dart';
import 'package:dabbler/features/auth_onboarding/domain/location/service_region.dart';
import 'package:dabbler/features/auth_onboarding/presentation/service_region_labels.dart';
import 'package:dabbler/utils/transitions/app_sheet_route.dart';
import 'package:dabbler/core/providers/locale_provider.dart';
import 'package:dabbler/features/auth_onboarding/presentation/providers/selected_country_provider.dart';
import 'package:dabbler/features/profile/presentation/widgets/settings/settings_top_bar.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Language & region — `Settings.dc.html` route `region`: the app language and
/// the app country, each chosen in a sheet and applied at once.
class LanguageSelectionScreen extends ConsumerStatefulWidget {
  const LanguageSelectionScreen({super.key});

  @override
  ConsumerState<LanguageSelectionScreen> createState() =>
      _LanguageSelectionScreenState();
}

class _LanguageSelectionScreenState
    extends ConsumerState<LanguageSelectionScreen> {
  String _languageLabel(AppLocalizations l10n, String code) =>
      code == 'ar' ? l10n.region_lang_ar : l10n.region_lang_en;

  String _countryLabel(AppLocalizations l10n, String name) =>
      serviceRegionLabel(l10n, name);

  void _toast(String message, DabblerToastTone tone) {
    DabblerToastProvider.of(
      context,
    ).show(DabblerToastSpec(message: message, tone: tone));
  }

  /// The same switch as the Language & region sheet on the Settings menu.
  void _selectLanguage(String code) {
    ref.read(localeProvider.notifier).setLocale(Locale(code));
    _toast(
      lookupAppLocalizations(Locale(code)).region_language_updated,
      DabblerToastTone.success,
    );
  }

  Future<void> _selectCountry(String country) async {
    final l10n = AppLocalizations.of(context);
    await ref.read(selectedCountryProvider.notifier).setCountry(country);
    if (!mounted) return;
    _toast(l10n.region_country_updated, DabblerToastTone.success);
  }

  void _showOptions({
    required String title,
    required List<(String, String)> options,
    required String current,
    required ValueChanged<String> onSelect,
  }) {
    showAppSheet<void>(
      context: context,
      wide: DabblerSheetWide.menu,
      title: title,
      detent: DabblerSheetDetent.content,
      builder: (sheetContext) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final option in options)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                bottom: DabblerSpacing.space2,
              ),
              child: DabblerOptionRow(
                label: option.$2,
                selected: option.$1.toLowerCase() == current.toLowerCase(),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  onSelect(option.$1);
                },
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final language = ref.watch(localeProvider).languageCode;
    final country = normalizeServiceRegion(
      ref.watch(selectedCountryProvider).valueOrNull,
    );

    return DabblerPage(
      topBar: settingsTopBar(
        context,
        title: l10n.region_title,
        onBack: () => backOrTab(context),
      ),
      body: ListView(
        padding: kSettingsBodyPadding,
        children: [
          DabblerRowGroup(
            children: [
              DabblerInputRow(
                flat: true,
                showDivider: false,
                leading: settingsRowIcon(context, 'translate'),
                title: l10n.region_language,
                subtitle: l10n.region_language_sub,
                value: _languageLabel(l10n, language),
                onTap: () => _showOptions(
                  title: l10n.region_language,
                  options: [
                    ('en', l10n.region_lang_en),
                    ('ar', l10n.region_lang_ar),
                  ],
                  current: language,
                  onSelect: _selectLanguage,
                ),
              ),
              DabblerInputRow(
                flat: true,
                showDivider: false,
                leading: settingsRowIcon(context, 'global'),
                title: l10n.region_country,
                subtitle: l10n.region_country_sub,
                value: country.isEmpty ? null : _countryLabel(l10n, country),
                trailing: country.isEmpty ? const DabblerChevron() : null,
                onTap: () => _showOptions(
                  title: l10n.region_country,
                  options: [
                    ...serviceRegionOptions(
                      l10n,
                      Localizations.localeOf(context).languageCode,
                    ),
                  ],
                  current: country,
                  onSelect: _selectCountry,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
