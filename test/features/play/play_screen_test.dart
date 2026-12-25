// KAN-1090: the Play screen renders games and meetups as one list, in start
// order, in English (LTR) and Arabic (RTL); indoor/outdoor narrows meetups
// only.

import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/games/data/models/nearby_game_model.dart';
import 'package:dabbler/features/games/presentation/providers/nearby_games_provider.dart';
import 'package:dabbler/features/location/providers/active_location_provider.dart';
import 'package:dabbler/features/location/providers/listing_city.dart';
import 'package:dabbler/features/meetups/domain/models/meetup_models.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_create_entry.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_providers.dart';
import 'package:dabbler/features/play/presentation/providers/play_filters.dart';
import 'package:dabbler/features/play/presentation/screens/play_screen.dart';
import 'package:dabbler/features/play/presentation/utils/open_play.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/social/providers/post_providers.dart';
import 'package:dabbler/features/sports/presentation/providers/my_sports_provider.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../meetups/meetup_screens_harness.dart';
import '../../support/render_mode.dart';
import '../home/home_test_harness.dart' show initHomeTestSupabase;

class _Location extends ActiveLocationNotifier {
  @override
  Future<ActiveLocationState> build() async => ActiveLocationDenied();
}

const List<Sport> _sports = <Sport>[
  Sport(
    id: 's1',
    nameEn: 'Football',
    nameAr: 'كرة القدم',
    sportKey: 'football',
  ),
];

List<NearbyGameModel> _games() => <NearbyGameModel>[
  for (final h in [1, 4])
    NearbyGameModel(
      id: 'g$h',
      title: 'Game at $h',
      sportName: 'Football',
      scheduledAt: DateTime.now().add(Duration(hours: h)),
      status: 'upcoming',
      venueName: 'Dubai Sports City',
      distanceMeters: 0,
      playerCount: 6,
      spotsRemaining: 4,
      isPublic: true,
    ),
];

Future<void> _pump(
  WidgetTester tester,
  Locale locale, {
  bool? indoor,
  MySports? mine,
  Provider<MySports?>? nav,
}) async {
  tester.view.physicalSize = const Size(393, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = FakeMeetupRepository()
    ..list = <MeetupListItem>[
      meetupRow('m2', title: 'Meetup at 2', startsIn: const Duration(hours: 2)),
    ];
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        meetupActorProfileIdProvider.overrideWithValue(null),
        meetupsEnabledProvider.overrideWithValue(true),
        activeLocationProvider.overrideWith(_Location.new),
        listingCityMissingProvider.overrideWithValue(false),
        listingCityPendingProvider.overrideWithValue(false),
        activeChallengeSportsByProfileCountryProvider.overrideWith(
          (ref) async => _sports,
        ),
        nearbyGamesProvider.overrideWith((ref, p) async => _games()),
        meetupRepositoryProvider.overrideWithValue(repo),
        isFollowingProvider.overrideWith((ref, p) async => false),
        myProfileIdProvider.overrideWith((ref) async => 'me'),
        if (mine != null) mySportsProvider.overrideWith((ref) async => mine),
        if (nav != null)
          mySportsNavProvider.overrideWith((ref) => ref.watch(nav)),
        if (indoor != null) playIndoorProvider.overrideWith((ref) => indoor),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: DabblerDesignSystemTheme.withTokens(renderThemeBase()),
        home: const DabblerToastProvider(child: PlayScreen()),
      ),
    ),
  );
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() async {
    await initHomeTestSupabase();
    await loadRenderFonts();
  });

  for (final (locale, title, dir) in [
    (const Locale('en'), 'Play', TextDirection.ltr),
    (const Locale('ar'), 'العب', TextDirection.rtl),
  ]) {
    testWidgets('one list in start order — ${locale.languageCode}', (t) async {
      await _pump(t, locale);
      // QA RTL: in Arabic a user's Latin title sits in a first-strong
      // isolate, so its words keep their own order.
      String iso(String v) => dir == TextDirection.rtl ? '\u2068$v\u2069' : v;
      expect(find.text(title), findsWidgets);
      final g1 = find.text(iso('Game at 1'));
      final m2 = find.text(iso('Meetup at 2'));
      final g4 = find.text(iso('Game at 4'));
      expect(g1, findsOneWidget);
      expect(m2, findsOneWidget);
      expect(g4, findsOneWidget);
      expect(t.getTopLeft(g1).dy, lessThan(t.getTopLeft(m2).dy));
      expect(t.getTopLeft(m2).dy, lessThan(t.getTopLeft(g4).dy));
      // KAN-1102: the Latin title reads in its own direction (LTR), on the
      // Arabic page too.
      expect(Directionality.of(t.element(g1)), TextDirection.ltr);
      expect(t.takeException(), isNull);
    });
  }

  // KAN-1097: Play is tappable before the viewer's sports load.
  testWidgets('loading sports: the loading state, then the content', (t) async {
    final gate = StateProvider<MySports?>((ref) => null);
    final nav = Provider<MySports?>((ref) => ref.watch(gate));
    await _pump(t, const Locale('en'), nav: nav);
    expect(find.byType(DabblerSpinner), findsOneWidget);
    expect(find.text('Game at 1'), findsNothing);
    ProviderScope.containerOf(
      t.element(find.byType(PlayScreen)),
    ).read(gate.notifier).state = MySports.none;
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(DabblerSpinner), findsNothing);
    expect(find.text('Game at 1'), findsOneWidget);
  });

  testWidgets('indoor narrows meetups only', (t) async {
    await _pump(t, const Locale('en'), indoor: true);
    expect(find.text('Game at 1'), findsOneWidget);
    expect(find.text('Meetup at 2'), findsNothing);
  });

  // QA KAN-1090 (HIGH): Play lists the viewer's own sports. A viewer with
  // only challenge sports sees no other sport's meetups, and (CEO
  // 2026-12-24) there is no way to browse other sports.
  testWidgets('challenge-only viewer: own sports only, no globe', (t) async {
    await _pump(
      t,
      const Locale('en'),
      mine: const MySports(<Sport>[
        Sport(
          id: 'padel',
          nameEn: 'Padel',
          nameAr: 'بادل',
          sportKey: 'padel',
          isChallengeSport: true,
        ),
      ]),
    );
    expect(find.text('Game at 1'), findsOneWidget);
    expect(find.text('Meetup at 2'), findsNothing);
    expect(find.bySemanticsLabel('Browse all sports'), findsNothing);
    final header = t.widget<DabblerPageHeader>(find.byType(DabblerPageHeader));
    expect(header.actions.map((a) => a.icon), isNot(contains('global')));
  });

  // KAN-1103: Classes' "Join a football game" opens Play on that sport.
  testWidgets('opens on the requested sport tab, once', (t) async {
    await _pump(t, const Locale('en'));
    String? tab() => t.widget<DabblerTabs>(find.byType(DabblerTabs)).value;
    final c = ProviderScope.containerOf(t.element(find.byType(PlayScreen)));
    expect(tab(), kPlayAllTab);
    for (final (ask, want) in [
      ('s1', 's1'),
      ('gone', 's1'),
      (kPlayAllTab, kPlayAllTab),
    ]) {
      c.read(playOpenTabProvider.notifier).state = ask;
      for (var i = 0; i < 5; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(tab(), want);
      expect(c.read(playOpenTabProvider), isNull);
    }
  });
}
