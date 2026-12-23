// KAN-1092 QA rework: Nearest at any distance, the meetup radius, the games'
// price, the can-solo empty variant, Arabic city names and chip labels, and
// the create buttons of the empty answers.

import 'package:dabbler/data/models/active_location.dart';
import 'package:dabbler/data/models/area.dart';
import 'package:dabbler/features/games/data/datasources/nearby_games_datasource.dart';
import 'package:dabbler/features/games/presentation/providers/nearby_games_provider.dart';
import 'package:dabbler/features/location/presentation/active_location_label.dart';
import 'package:dabbler/features/location/presentation/city_name.dart';
import 'package:dabbler/features/location/providers/active_location_provider.dart';
import 'package:dabbler/features/location/providers/listing_city.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_filters.dart';
import 'package:dabbler/features/play/presentation/providers/play_filters.dart';
import 'package:dabbler/features/play/presentation/screens/play_screen.dart';
import 'package:dabbler/features/play/presentation/widgets/play_empty_state.dart';
import 'package:dabbler/features/play/presentation/widgets/play_filter_sheet.dart';
import 'package:dabbler/features/play/presentation/widgets/play_list_body.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/l10n/app_localizations_ar.dart';
import 'package:dabbler/l10n/app_localizations_en.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../meetups/meetup_screens_harness.dart' show meetupRow;
import '../../support/render_mode.dart';

const _area = Area(
  id: 'a1',
  name: 'Al Wasl',
  district: 'Al Wasl',
  city: 'Dubai',
  country: 'AE',
  centerLat: 25.2,
  centerLng: 55.27,
);

class _Ready extends ActiveLocationNotifier {
  @override
  Future<ActiveLocationState> build() async => ActiveLocationReady(
    ActiveLocation(
      lat: 25.2,
      lng: 55.27,
      source: ActiveLocationSource.saved,
      area: _area,
    ),
  );
}

Future<void> _host(
  WidgetTester t,
  Widget child, {
  Locale locale = const Locale('en'),
  List<Override> overrides = const <Override>[],
}) async {
  t.view.physicalSize = const Size(393, 1600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: DabblerDesignSystemTheme.withTokens(renderThemeBase()),
        home: child,
      ),
    ),
  );
  await t.pump();
  await t.pump();
}

void main() {
  setUpAll(loadRenderFonts);

  group('1: Nearest at any distance', () {
    testWidgets('the games query gets the location but no radius', (t) async {
      NearbyGamesParams? params;
      await _host(
        t,
        Consumer(
          builder: (context, ref, _) {
            params = playGamesParams(ref, null);
            return const SizedBox();
          },
        ),
        overrides: [
          activeLocationProvider.overrideWith(_Ready.new),
          listingCityProvider.overrideWithValue(const ListingCity('Dubai')),
          playSortProvider.overrideWith((ref) => PlaySort.nearest),
        ],
      );
      expect(params!.lat, 25.2);
      expect(params!.lng, 55.27);
      expect(params!.radiusMeters, isNull);
      expect(params!.city, const ListingCity('Dubai'));
    });

    testWidgets('soonest with no chip asks without a location', (t) async {
      NearbyGamesParams? params;
      await _host(
        t,
        Consumer(
          builder: (context, ref, _) {
            params = playGamesParams(ref, null);
            return const SizedBox();
          },
        ),
        overrides: [activeLocationProvider.overrideWith(_Ready.new)],
      );
      expect(params!.lat, isNull);
      expect(params!.radiusMeters, isNull);
    });

    test('city rows carry their distance from the origin', () {
      final rows = mapGameCardRows(
        <dynamic>[
          {'id': 'near', 'latitude': 25.21, 'longitude': 55.27},
          {'id': 'far', 'latitude': 25.4, 'longitude': 55.27},
          {'id': 'nocoords'},
        ],
        originLat: 25.2,
        originLng: 55.27,
      );
      expect(rows[0].distanceMeters, closeTo(1112, 5));
      expect(rows[1].distanceMeters, greaterThan(20000));
      expect(rows[2].distanceMeters, 0);
      // No origin (the plain city list): no distance.
      final noOrigin = mapGameCardRows(<dynamic>[
        {'id': 'x', 'latitude': 1.0, 'longitude': 1.0},
      ]);
      expect(noOrigin.single.distanceMeters, 0);
    });
  });

  group('2: radius drops meetups outside it', () {
    final all = [
      meetupRow('in', startsIn: const Duration(hours: 1)),
      meetupRow('out', startsIn: const Duration(hours: 2)),
    ];
    test('complete distances drop a meetup missing from them', () {
      final out = applyMeetupFilters(
        all,
        distances: const {'in': 3000},
        radiusMeters: 10000,
        distancesComplete: true,
      );
      expect(out.map((m) => m.id), ['in']);
    });
    test('incomplete distances keep unknowns (no location yet)', () {
      final out = applyMeetupFilters(
        all,
        distances: const {'in': 3000},
        radiusMeters: 10000,
      );
      expect(out.map((m) => m.id), ['in', 'out']);
    });
  });

  test('3: city rows carry price_aed for Lowest price', () {
    final rows = mapGameCardRows(<dynamic>[
      {'id': 'a', 'price_aed': 35},
      {'id': 'b', 'price_aed': 0},
      {'id': 'c'},
    ]);
    expect(rows.map((g) => g.priceAed), [35.0, 0.0, null]);
  });

  group('4: can-solo sports use the meetup variant', () {
    test('a can-solo game sport is marked solo', () {
      final tabs = unionPlaySports(
        gameSports: const [(id: 'swim', label: 'Swimming')],
        meetupSports: const [(id: 'run', label: 'Running')],
        soloIds: const {'swim', 'run'},
      );
      expect(tabs.every((t) => t.canSolo), isTrue);
    });

    testWidgets('swimming empty shows Meetup badge and meetup copy', (t) async {
      await _host(
        t,
        PlayEmpty(
          kind: PlayEmptyKind.sport,
          sport: const PlayEmptySport(
            id: 'swim',
            label: 'Swimming',
            sportKey: 'swimming',
            games: false,
          ),
          onClearFilters: () {},
          onCreate: () {},
        ),
      );
      expect(find.text('Meetup'), findsOneWidget);
      expect(find.text('No swimming meetups yet'), findsOneWidget);
      expect(find.text('Create a swimming meetup'), findsOneWidget);
    });
  });

  group('5: Arabic city names', () {
    final ar = AppLocalizationsAr();
    final en = AppLocalizationsEn();
    test('known UAE cities localize, others stay', () {
      expect(localizedCityName(ar, 'Dubai'), 'دبي');
      expect(localizedCityName(ar, 'Abu Dhabi'), 'أبوظبي');
      expect(localizedCityName(ar, 'Ras Al Khaimah'), 'رأس الخيمة');
      expect(localizedCityName(ar, 'Al Wasl'), 'Al Wasl');
      expect(localizedCityName(en, 'Dubai'), 'Dubai');
    });
    test('the header label localizes a city-only location', () {
      expect(activeLocationLabel(ar, ActiveLocationCityOnly('Dubai')), 'دبي');
    });
    testWidgets('filter sheet city chip in Arabic', (t) async {
      await _host(
        t,
        const SingleChildScrollView(child: PlayFilterBody()),
        locale: const Locale('ar'),
        overrides: [
          listingCityProvider.overrideWithValue(const ListingCity('Dubai')),
        ],
      );
      expect(find.text('دبي'), findsOneWidget);
      expect(find.text('Dubai'), findsNothing);
    });
  });

  testWidgets('6: chip remove label is Arabic', (t) async {
    List<DabblerFilterRailItem>? items;
    await _host(
      t,
      Consumer(
        builder: (context, ref, _) {
          items = playActiveFilters(context, ref);
          return const SizedBox();
        },
      ),
      locale: const Locale('ar'),
      overrides: [
        playDateProvider.overrideWith((ref) => GamesDateFilter.today),
      ],
    );
    final label = items!.single.removeSemanticLabel!;
    expect(label, startsWith('إزالة '));
    expect(label, isNot(contains('Remove')));
  });

  group('create buttons', () {
    testWidgets('empty_all: Create game or meetup', (t) async {
      var taps = 0;
      await _host(
        t,
        PlayEmpty(
          kind: PlayEmptyKind.all,
          onClearFilters: () {},
          onCreate: () => taps++,
        ),
      );
      await t.tap(find.text('Create game or meetup'));
      expect(taps, 1);
    });
    testWidgets('team sport: Create a padel game', (t) async {
      await _host(
        t,
        PlayEmpty(
          kind: PlayEmptyKind.sport,
          sport: const PlayEmptySport(
            id: 'padel',
            label: 'Padel',
            sportKey: 'padel',
            games: true,
          ),
          onClearFilters: () {},
          onCreate: () {},
        ),
      );
      expect(find.text('Create a padel game'), findsOneWidget);
    });
    testWidgets('no onCreate (partner): no button', (t) async {
      await _host(t, PlayEmpty(kind: PlayEmptyKind.all, onClearFilters: () {}));
      expect(find.text('Create game or meetup'), findsNothing);
      expect(find.byType(DabblerButton), findsNothing);
    });
  });
}
