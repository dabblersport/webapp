import 'package:intl/intl.dart';

import 'package:dabbler/l10n/app_localizations.dart';

/// KAN-1072: a venue distance in the user's language: "850 m" / "2.8 km" in
/// English, "850 م" / "2.8 كم" in Arabic. One decimal under 10 km, whole km
/// above; the number is formatted for the locale.
String formatVenueDistance(AppLocalizations l, double meters) {
  final locale = l.localeName;
  if (meters < 1000) {
    return l.venue_distance_m(NumberFormat('0', locale).format(meters.round()));
  }
  final km = meters / 1000;
  final pattern = km < 10 ? '0.0' : '0';
  return l.venue_distance_km(NumberFormat(pattern, locale).format(km));
}
