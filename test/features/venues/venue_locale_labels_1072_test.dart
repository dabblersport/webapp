// KAN-1072: facility labels and distances follow the locale (EN + AR); never a
// raw snake_case key, never a Latin "km" in Arabic.
import 'package:dabbler/features/venues/presentation/utils/venue_distance_label.dart';
import 'package:dabbler/features/venues/presentation/widgets/venue_amenity_chips.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every key in `amenities_catalog` / `venues.amenities` on 2026-12-01.
const List<String> _dataKeys = [
  'equipment_rental',
  'showers',
  'accessibility',
  'members_lounge',
  'changing_rooms',
  'first_aid',
  'cricket_nets',
  'prayer_room',
  'pro_shop',
  'parking',
  'spa',
  'outdoor',
  'vending',
  'steam_room',
  'jacuzzi',
  'kids_area',
  'wifi',
  'juice_bar',
  'sauna',
  'air_conditioned',
  'water',
  'lighting',
  'washrooms',
  'gym',
  'ice_bath',
  'cafeteria',
  'valet_parking',
  'swimming_pool',
  'indoor',
];

final RegExp _latin = RegExp('[A-Za-z]');

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final ar = lookupAppLocalizations(const Locale('ar'));

  test('every data facility key has an EN and AR label', () {
    for (final k in _dataKeys) {
      expect(knownAmenityLabel(en, k), isNotNull, reason: k);
      final a = knownAmenityLabel(ar, k)!;
      expect(_latin.hasMatch(a), isFalse, reason: '$k -> $a');
    }
  });

  test('label: ARB for known keys, fallback for unknown, never raw', () {
    expect(amenityLabel(ar, 'changing_rooms'), ar.venue_amenity_changing_rooms);
    expect(
      amenityLabel(ar, 'equipment_rental', fallback: 'Equipment Rental'),
      ar.venue_amenity_equipment_rental,
    );
    expect(amenityLabel(ar, 'brand_new', fallback: 'جديد'), 'جديد');
    expect(amenityLabel(en, 'brand_new'), 'Brand new');
  });

  test('distance: one decimal, km / كم', () {
    expect(formatVenueDistance(en, 2800), '2.8 km');
    expect(formatVenueDistance(en, 850), '850 m');
    final a = formatVenueDistance(ar, 2800);
    expect(a, contains('كم'));
    expect(a.contains('km'), isFalse);
    expect(ar.listing_km_away(a), isNot(contains('km')));
  });

  testWidgets('facility chips rebuild on a locale switch', (tester) async {
    Widget app(Locale l) => MaterialApp(
      locale: l,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: DabblerDesignSystemTheme.withTokens(ThemeData()),
      home: const VenueAmenityChips(amenities: ['changing_rooms']),
    );
    await tester.pumpWidget(app(const Locale('en')));
    await tester.pumpAndSettle();
    expect(
      find.text(en.venue_amenity_changing_rooms, findRichText: true),
      findsOneWidget,
    );
    await tester.pumpWidget(app(const Locale('ar')));
    await tester.pumpAndSettle();
    expect(
      find.text(ar.venue_amenity_changing_rooms, findRichText: true),
      findsOneWidget,
    );
    expect(find.text('changing_rooms', findRichText: true), findsNothing);
  });
}
