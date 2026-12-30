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
/// it is stored (KAN-1142).
String countryName(AppLocalizations l, String stored) =>
    normalizeServiceRegion(stored) == kGlobalRegion
    ? stored
    : serviceRegionLabel(l, stored);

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
