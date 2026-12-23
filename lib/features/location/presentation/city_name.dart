// KAN-1092: the location data carries English city names only. The seven UAE
// emirates' cities have their names in the ARB files; any other city (and
// every neighbourhood) is shown as the data spells it.

import 'package:dabbler/l10n/app_localizations.dart';

/// [name] in the viewer's language when it is a known UAE city, else [name].
String localizedCityName(AppLocalizations l, String name) {
  final key = name.trim().toLowerCase().replaceAll(RegExp(r'[\s_-]+'), ' ');
  return switch (key) {
    'dubai' => l.city_dubai,
    'abu dhabi' || 'abudhabi' => l.city_abu_dhabi,
    'sharjah' => l.city_sharjah,
    'ajman' => l.city_ajman,
    'ras al khaimah' || 'ras al-khaimah' => l.city_ras_al_khaimah,
    'fujairah' || 'al fujairah' => l.city_fujairah,
    'umm al quwain' || 'umm al-quwain' => l.city_umm_al_quwain,
    _ => name,
  };
}
