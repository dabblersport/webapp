// KAN-1067: Dabbler rating, else Google, else nothing, on the venue card.
import 'package:dabbler/data/models/active_location.dart';
import 'package:dabbler/data/models/area.dart';
import 'package:dabbler/data/models/games/venue_model.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/explore/presentation/screens/venues_screen.dart';
import 'package:dabbler/features/home/presentation/widgets/section_themed.dart';
import 'package:dabbler/features/location/providers/active_location_provider.dart';
import 'package:dabbler/features/social/providers/post_providers.dart';
import 'package:dabbler/features/venues/data/models/nearby_venue_model.dart';
import 'package:dabbler/features/venues/data/models/venue_with_sport_model.dart';
import 'package:dabbler/features/venues/domain/venue_rating_display.dart';
import 'package:dabbler/features/venues/presentation/providers/venues_with_sports_providers.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_harness.dart';

class _Location extends ActiveLocationNotifier {
  @override
  Future<ActiveLocationState> build() async => ActiveLocationReady(
    const ActiveLocation(
      lat: 25.08,
      lng: 55.14,
      area: Area(
        id: 'a1',
        name: 'Dubai Marina',
        district: 'Marina',
        city: 'Dubai',
        country: 'AE',
        centerLat: 25.08,
        centerLng: 55.14,
      ),
      source: ActiveLocationSource.manual,
    ),
  );
}

const _sports = <Sport>[
  Sport(
    id: 's1',
    nameEn: 'Football',
    nameAr: 'كرة القدم',
    sportKey: 'football',
  ),
];

VenueWithSportModel _venue(String id, {double? r, int n = 0, double? g}) =>
    VenueWithSportModel(
      id: id,
      sportId: 's1',
      nameEn: 'Venue $id',
      city: 'Dubai',
      latitude: 25.1,
      longitude: 55.2,
      rating: r,
      ratingCount: n,
      googleRating: g,
    );

Future<void> _pump(
  WidgetTester tester,
  Locale locale,
  VenueWithSportModel v,
) async {
  tester.view.physicalSize = const Size(393, 852);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        activeLocationProvider.overrideWith(_Location.new),
        activeSportsByProfileCountryProvider.overrideWith(
          (ref) async => _sports,
        ),
        venueAmenityCatalogProvider.overrideWith(
          (ref) async => const <String, VenueAmenityLabel>{},
        ),
        venuesBySportWithFiltersProvider.overrideWith((ref, f) async => [v]),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: DabblerDesignSystemTheme.withTokens(ThemeData()),
        home: SectionThemed(
          theme: DabblerTheme.main,
          child: const DabblerPage(body: VenuesScreen()),
        ),
      ),
    ),
  );
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() async {
    await initHomeTestSupabase();
  });

  group('parsing google_rating', () {
    test('NearbyVenueModel round-trips google_rating', () {
      final v = NearbyVenueModel.fromJson({
        'id': 'x',
        'name_en': 'X',
        'rating': 4.25,
        'rating_count': 3,
        'google_rating': 4.4,
      });
      expect(v.googleRating, 4.4);
      expect(NearbyVenueModel.fromJson(v.toJson()).googleRating, 4.4);
      expect(NearbyVenueModel.fromJson({'id': 'y'}).googleRating, isNull);
    });

    test('VenueWithSportModel reads google_rating', () {
      final v = VenueWithSportModel.fromJson({
        'id': 'x',
        'sport_id': 's1',
        'name_en': 'X',
        'city': 'Dubai',
        'google_rating': 3.9,
      });
      expect(v.googleRating, 3.9);
    });

    test('VenueModel (detail) reads google_rating and the aggregate', () {
      final v = VenueModel.fromJson({
        'id': 'x',
        'name_en': 'X',
        'google_rating': 4.1,
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-01T00:00:00Z',
        'venue_rating_aggregate': {'composite_score': 4.57, 'event_count': 4},
      });
      expect(v.googleRating, 4.1);
      expect(v.rating, 4.57);
      expect(v.totalRatings, 4);
    });
  });

  group('VenueRatingDisplay.resolve', () {
    test('Dabbler wins when it has a rating', () {
      final d = VenueRatingDisplay.resolve(
        dabblerAverage: 4.57,
        dabblerCount: 4,
        googleRating: 3.0,
      );
      expect(d, isA<VenueRatingDabbler>());
      expect(d.starsLabel, '4.6');
    });
    test('Google when Dabbler has none', () {
      final d = VenueRatingDisplay.resolve(
        dabblerAverage: null,
        dabblerCount: 0,
        googleRating: 4.36,
      );
      expect(d, isA<VenueRatingGoogle>());
      expect(d.starsLabel, '4.4');
    });
    test('nothing when neither', () {
      final d = VenueRatingDisplay.resolve(dabblerAverage: 4.0);
      expect(d, isA<VenueRatingNone>());
      expect(d.starsLabel, isNull);
    });
  });

  for (final locale in const [Locale('en'), Locale('ar')]) {
    final ar = locale.languageCode == 'ar';
    group('venue card rating, ${locale.languageCode}', () {
      testWidgets('Dabbler rating shows stars and count', (tester) async {
        await _pump(tester, locale, _venue('v1', r: 4.57, n: 4, g: 3.2));
        expect(find.text('4.6'), findsOneWidget);
        expect(find.text(ar ? '(4 تقييمات)' : '(4 ratings)'), findsOneWidget);
        expect(find.text('3.2'), findsNothing);
        expect(find.text(ar ? 'جوجل' : 'Google'), findsNothing);
        if (ar) {
          expect(
            Directionality.of(tester.element(find.text('4.6'))),
            TextDirection.rtl,
          );
        }
      });

      testWidgets('Google fallback is labelled Google', (tester) async {
        await _pump(tester, locale, _venue('v2', g: 4.36));
        expect(find.text('4.4'), findsOneWidget);
        expect(find.text(ar ? 'جوجل' : 'Google'), findsOneWidget);
      });

      testWidgets('no rating shows nothing', (tester) async {
        await _pump(tester, locale, _venue('v3'));
        expect(find.text(ar ? 'جوجل' : 'Google'), findsNothing);
        expect(find.textContaining(ar ? 'تقييم' : 'rating'), findsNothing);
      });
    });
  }
}
