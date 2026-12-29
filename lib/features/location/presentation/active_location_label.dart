import 'package:dabbler/features/location/presentation/city_name.dart';
import 'package:dabbler/features/location/providers/active_location_provider.dart';
import 'package:dabbler/data/models/active_location.dart';
import 'package:dabbler/l10n/app_localizations.dart';

/// The text of every location chip (KAN-586, KAN-589, KAN-1022): the label of
/// the saved place that is selected or matched here, else the resolved area or
/// city name of the place (a device fix included), and "Current location" only
/// when a device fix has no resolved name. The city alone after a city change, "<area> · Last known" when
/// Auto is unavailable, otherwise the "Set location" prompt.
String activeLocationLabel(AppLocalizations l, ActiveLocationState? s) {
  if (s is ActiveLocationReady) {
    final String place = s.location.area.name.trim();
    final String? saved = s.location.savedLocationLabel;
    if (s.location.source == ActiveLocationSource.lastKnown) {
      return l.location_last_known_label(
        place.isEmpty ? l.location_current_label : place,
      );
    }
    if (saved != null && saved.trim().isNotEmpty) return saved.trim();
    if (place.isNotEmpty) return localizedCityName(l, place);
    final String city = s.location.area.city.trim();
    if (city.isNotEmpty) return localizedCityName(l, city);
    final String? shown = s.location.displayName?.trim();
    if (shown != null && shown.isNotEmpty) return shown;
    // A device fix with no resolved name: "Current location" stays a fallback.
    return s.location.source == ActiveLocationSource.gps
        ? l.location_current_label
        : l.location_point_selected;
  }
  if (s is ActiveLocationCityOnly) return localizedCityName(l, s.city);
  return l.listing_set_location;
}

/// Whether tapping the chip opens the manual "Set location" drawer rather than
/// the picker: denied, a city without an area, or a last-known location that
/// the user should change by hand. Never asks the OS for permission.
bool activeLocationNeedsManualChange(ActiveLocationState? s) =>
    s is ActiveLocationDenied ||
    s is ActiveLocationCityOnly ||
    (s is ActiveLocationReady &&
        s.location.source == ActiveLocationSource.lastKnown);
