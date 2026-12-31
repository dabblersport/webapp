import 'package:dabbler/data/models/games/venue_model.dart';
import 'package:dabbler/features/auth_onboarding/presentation/service_region_labels.dart';
import 'package:dabbler/features/venues/data/models/venue_with_sport_model.dart';
import 'package:dabbler/features/venues/domain/venue_address.dart';
import 'package:dabbler/features/venues/presentation/providers/venues_with_sports_providers.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// KAN-1143: the venue page's address, and the country's short forms.
/// KAN-1147: one card per venue.
VenueModel _venue(String en, String? ar, String area) => VenueModel.fromJson({
  'id': 'v1',
  'name_en': 'V',
  'address_en': en,
  'address_ar': ar,
  'area': area,
  'created_at': '2026-01-01T00:00:00Z',
  'updated_at': '2026-01-01T00:00:00Z',
});

String _line(VenueModel v, String lang, [Map<String, String> ar = const {}]) =>
    venuePlaceParts(
      v,
      languageCode: lang,
      localize: (p) => lang == 'ar' ? ar[p] ?? p : p,
    ).join(' · ');

void main() {
  const downtown = {'Downtown Dubai': 'وسط مدينة دبي'};
  const en = 'Mall, Downtown Dubai, Dubai, UAE';

  test('Arabic reads address_ar and does not repeat the area', () {
    final v = _venue(
      en,
      'المول، وسط مدينة دبي، دبي، الإمارات',
      'Downtown Dubai',
    );
    expect(_line(v, 'ar', downtown), 'المول، وسط مدينة دبي، دبي، الإمارات');
    expect(_line(v, 'en'), en);
  });

  test('the area spelled another way in Arabic is still not repeated', () {
    final v = _venue(
      'Alserkal, Al Quoz Industrial Area 1, Dubai',
      'السركال، المنطقة الصناعية القوز 1، دبي',
      'Al Quoz Industrial Area 1',
    );
    expect(
      _line(v, 'ar', {'Al Quoz Industrial Area 1': 'القوز الصناعية 1'}),
      'السركال، المنطقة الصناعية القوز 1، دبي',
    );
  });

  test('no Arabic address falls back; a missing area is added', () {
    expect(
      _line(_venue('Sector 3', null, 'Downtown Dubai'), 'ar', downtown),
      'Sector 3 · وسط مدينة دبي',
    );
    expect(
      _line(_venue('Sector 3', ' ', 'Al Barsha 2'), 'en'),
      'Sector 3 · Al Barsha 2',
    );
  });

  test('an "A / B" area is compared name by name', () {
    const en = 'Muscat Street, Nad Al Sheba 1, Meydan, Dubai, UAE';
    const ar = 'شارع مسقط، ند الشبا 1، ميدان، دبي، الإمارات';
    final v = _venue(en, ar, 'Nad Al Sheba / Meydan');
    expect(_line(v, 'en'), en);
    // No Arabic name for the area at all, for one half, and for the whole.
    expect(_line(v, 'ar'), ar);
    expect(_line(v, 'ar', {'Nad Al Sheba': 'ند الشبا'}), ar);
    expect(_line(v, 'ar', {'Nad Al Sheba / Meydan': 'ند الشبا / الميدان'}), ar);
    // Only the half the address lacks is added.
    expect(
      _line(_venue('Street 1, Meydan', null, 'Nad Al Sheba / Meydan'), 'en'),
      'Street 1, Meydan · Nad Al Sheba',
    );
    expect(
      _line(_venue('Street 1', null, 'Nad Al Sheba / Meydan'), 'en'),
      'Street 1 · Nad Al Sheba / Meydan',
    );
  });

  test('an English-only area does not follow an Arabic address', () {
    final v = _venue('Street 1', 'شارع 1', 'Hartland');
    expect(_line(v, 'ar'), 'شارع 1');
    expect(_line(v, 'ar', {'Hartland': 'هارتلاند'}), 'شارع 1 · هارتلاند');
    expect(_line(_venue('Street 1', null, 'Hartland'), 'ar'), contains('Hart'));
  });

  test('a number tells two areas apart', () {
    expect(addressNames('X, Al Barsha 2, Dubai', 'Al Barsha 2'), isTrue);
    expect(addressNames('X, Al Barsha 2, Dubai', 'Al Barsha 1'), isFalse);
  });

  test('country short forms and codes read in the app language', () {
    final ar = lookupAppLocalizations(const Locale('ar'));
    for (final s in ['UAE', 'U.A.E.', 'AE', 'United Arab Emirates']) {
      expect(countryName(ar, s), ar.region_country_UAE, reason: s);
    }
    for (final s in ['KSA', 'SA', 'sa']) {
      expect(countryName(ar, s), ar.region_country_KSA, reason: s);
    }
    expect(countryName(ar, 'EG'), ar.region_country_Egypt);
    expect(countryName(ar, 'MA'), ar.region_country_Morocco);
    expect(countryName(ar, 'QA'), ar.region_country_Qatar);
    expect(countryName(ar, 'France'), 'France');
    final en = lookupAppLocalizations(const Locale('en'));
    expect(countryName(en, 'UAE'), 'UAE');
    expect(countryName(en, 'AE'), en.region_country_UAE);
  });

  test('indoor and outdoor rows of one venue are one card', () {
    VenueWithSportModel row(String id, bool indoor) => VenueWithSportModel(
      id: id,
      sportId: 's',
      nameEn: id,
      city: 'Dubai',
      isIndoor: indoor,
    );
    final rows = onePerVenue([row('a', true), row('a', false), row('b', true)]);
    expect(rows.map((v) => v.id), ['a', 'b']);
  });
}
