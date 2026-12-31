// KAN-1102 (4, 5, 2): the venue page writes prices in the venues list's own
// AED format ("د.إ" in Arabic); a venue with no listed price has no bottom
// bar with a lone "—"; a Latin venue name and address on an Arabic page
// read left to right.
import 'package:dabbler/data/models/games/venue.dart';
import 'package:dabbler/data/models/area.dart';
import 'package:dabbler/features/location/providers/area_names_provider.dart';
import 'package:dabbler/features/venues/presentation/screens/venue_detail_screen.dart';
import 'package:dabbler/features/venues/providers.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_harness.dart';
import '../../support/render_mode.dart';

Venue _venue({
  double price = 450,
  Map<String, double> sportPrices = const {},
  String address = 'Sector 3, Silicon Oasis',
  String city = 'Dubai',
  List<String> sports = const ['padel'],
}) => Venue(
  id: 'v1',
  name: 'Elite Arena',
  description: 'Courts.',
  addressLine1: address,
  city: city,
  state: 'Dubai',
  country: 'UAE',
  postalCode: '00000',
  latitude: 25.1,
  longitude: 55.3,
  openingTime: '06:00',
  closingTime: '23:30',
  rating: 4.6,
  totalRatings: 3,
  pricePerHour: price,
  currency: 'AED',
  sportPrices: sportPrices,
  supportedSports: sports,
  amenities: const <String>[],
  createdAt: DateTime(2026, 1, 1),
  updatedAt: DateTime(2026, 1, 1),
);

Future<void> _pump(
  WidgetTester tester,
  Venue venue,
  Locale locale, {
  AreaNames? areas,
}) async {
  tester.view.physicalSize = const Size(393, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        areaNamesProvider.overrideWith((ref) async => areas ?? AreaNames.none),
        venueDetailProvider.overrideWith((ref, id) async => venue),
        favoriteVenueIdsForCurrentUserProvider.overrideWith(
          (ref) async => <String>{},
        ),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: DabblerDesignSystemTheme.withFonts(
          DabblerDesignSystemTheme.withTokens(renderThemeBase()),
          locale: locale,
        ),
        home: const VenueDetailScreen(venueId: 'v1'),
      ),
    ),
  );
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() async {
    await initHomeTestSupabase();
    await loadRenderFonts();
  });

  testWidgets('AR: prices read "د.إ", as the venues list', (tester) async {
    await _pump(
      tester,
      _venue(sportPrices: const {'padel': 450}),
      const Locale('ar'),
    );
    final bar = tester.widget<DabblerActionBar>(find.byType(DabblerActionBar));
    expect(bar.price, '450 د.إ');
    expect(find.text('450 د.إ / ساعة'), findsOneWidget);
    expect(find.textContaining('AED'), findsNothing);
    // KAN-1102 (2): the Latin name and address read LTR; the city's name is
    // Arabic (KAN-1145).
    expect(
      Directionality.of(tester.element(find.text('Elite Arena').first)),
      TextDirection.ltr,
    );
    expect(
      Directionality.of(
        tester.element(find.text('Sector 3, Silicon Oasis · دبي')),
      ),
      TextDirection.ltr,
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('EN: no listed price, no bottom bar with "—"', (tester) async {
    await _pump(tester, _venue(price: 0), const Locale('en'));
    expect(find.byType(DabblerActionBar), findsNothing);
    expect(find.text('—'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  for (final (lang, one) in [('en', '1 space'), ('ar', 'مساحة واحدة')]) {
    testWidgets('$lang: a retired sport is no space, one space is singular', (
      tester,
    ) async {
      final l = lookupAppLocalizations(Locale(lang));
      await _pump(
        tester,
        _venue(sports: const ['hiit', 'yoga', 'gym_training']),
        Locale(lang),
      );
      expect(find.text(one), findsOneWidget);
      expect(find.text(l.venue_sport_other), findsNothing);
      expect(find.text(l.venue_sport_yoga), findsNothing);
      final hero = tester.widget<DabblerGalleryHero>(
        find.byType(DabblerGalleryHero),
      );
      expect(hero.slides.map((s) => s.label), [l.venue_sport_gym]);
      await tester.pumpWidget(const SizedBox());
    });
  }

  test('the space counts have every plural form', () {
    final ar = lookupAppLocalizations(const Locale('ar'));
    expect([1, 2, 3, 11, 100].map(ar.venue_spaces_count), [
      'مساحة واحدة',
      'مساحتين',
      '3 مساحات',
      '11 مساحة',
      '100 مساحة',
    ]);
    final en = lookupAppLocalizations(const Locale('en'));
    expect([1, 2].map(en.venue_spaces_count), ['1 space', '2 spaces']);
    expect(en.venue_spaces_subtitle(1), '1 bookable area');
  });

  testWidgets('an area name reads in Arabic, a street stays', (tester) async {
    final areas = AreaNames([
      Area.fromJson(const {
        'id': 'd',
        'name': 'Downtown Dubai',
        'district': 'Dubai',
        'city': 'Dubai',
        'country': 'UAE',
        'center_lat': 25.0,
        'center_lng': 55.0,
        'name_ar': 'وسط دبي',
      }),
    ]);
    final area = _venue(address: '', city: 'Downtown Dubai');
    await _pump(tester, area, const Locale('ar'), areas: areas);
    expect(find.text('وسط دبي'), findsOneWidget);
    expect(find.textContaining('Downtown Dubai'), findsNothing);
    await tester.pumpWidget(const SizedBox());

    final street = _venue(address: 'Sector 3', city: 'Downtown Dubai');
    await _pump(tester, street, const Locale('ar'), areas: areas);
    expect(find.text('Sector 3 · وسط دبي'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());

    await _pump(tester, area, const Locale('en'), areas: areas);
    expect(find.text('Downtown Dubai'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
