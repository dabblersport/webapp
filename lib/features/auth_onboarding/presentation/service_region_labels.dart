import 'package:dabbler/features/auth_onboarding/domain/location/service_region.dart';
import 'package:dabbler/l10n/app_localizations.dart';

/// The localized name of a service region (canonical English name in).
String serviceRegionLabel(AppLocalizations l, String canonical) =>
    switch (normalizeServiceRegion(canonical)) {
      'Egypt' => l.region_country_Egypt,
      'Morocco' => l.region_country_Morocco,
      'Qatar' => l.region_country_Qatar,
      'Saudi Arabia' => l.region_country_KSA,
      'United Arab Emirates' => l.region_country_UAE,
      _ => l.region_country_Global,
    };

/// A profile's country in the app's language when the app has its name, else as
/// it is stored (KAN-1142). A short form or an ISO code ("UAE", "SA") is read
/// too: `areas.country` holds "UAE" (KAN-1143). English keeps "UAE" and "KSA",
/// names in their own right there. Display only.
String countryName(AppLocalizations l, String stored) {
  final short = stored.trim().toUpperCase().replaceAll('.', '');
  if (l.localeName.startsWith('en') && (short == 'UAE' || short == 'KSA')) {
    return stored;
  }
  final name = _shortCountryNames[short] ?? stored;
  return normalizeServiceRegion(name) == kGlobalRegion
      ? stored
      : serviceRegionLabel(l, name);
}

const Map<String, String> _shortCountryNames = <String, String>{
  'UAE': 'United Arab Emirates',
  'AE': 'United Arab Emirates',
  'ARE': 'United Arab Emirates',
  'KSA': 'Saudi Arabia',
  'SA': 'Saudi Arabia',
  'SAU': 'Saudi Arabia',
  'EG': 'Egypt',
  'EGY': 'Egypt',
  'MA': 'Morocco',
  'MAR': 'Morocco',
  'QA': 'Qatar',
  'QAT': 'Qatar',
};

/// The name [shown] is stored under: the way back from [countryName].
String storedCountryName(AppLocalizations l, String shown) {
  final name = shown.trim();
  for (final c in kServiceCountries) {
    if (name == serviceRegionLabel(l, c)) return c;
  }
  return name;
}

/// The options every region selector shows, in the one ordering policy:
/// (canonical name, localized label).
List<(String, String)> serviceRegionOptions(AppLocalizations l, String lang) {
  return <(String, String)>[
    for (final String c in orderedServiceRegions(
      lang,
      (String canonical) => serviceRegionLabel(l, canonical),
    ))
      (c, serviceRegionLabel(l, c)),
  ];
}
