// KAN-1117: Games history (Organised, Played, empty) and the History button
// of Play. Renders at 393x852, EN, AR and dark; PNGs are written only with
// `--dart-define=HISTORY_SHOTS_DIR=<dir>`.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/core/fp/result.dart';
import 'package:dabbler/core/navigation/back_or_tab.dart';
import 'package:dabbler/data/models/active_location.dart';
import 'package:dabbler/data/models/area.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/games/data/models/nearby_game_model.dart';
import 'package:dabbler/features/games/data/repositories/nearby_games_repository.dart';
import 'package:dabbler/features/games/presentation/providers/nearby_games_provider.dart';
import 'package:dabbler/features/games/presentation/screens/games_history_screen.dart';
import 'package:dabbler/features/location/domain/models/nearby_sort_order.dart';
import 'package:dabbler/features/location/providers/active_location_provider.dart';
import 'package:dabbler/features/location/providers/listing_city.dart';
import 'package:dabbler/features/meetups/domain/models/meetup_models.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_create_entry.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_providers.dart';
import 'package:dabbler/features/play/presentation/screens/play_screen.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/social/providers/post_providers.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../support/render_mode.dart';
import '../home/home_test_harness.dart' show initHomeTestSupabase;
import '../meetups/meetup_screens_harness.dart';

const _dir = String.fromEnvironment('HISTORY_SHOTS_DIR');

const _sports = <Sport>[
  Sport(
    id: 's1',
    nameEn: 'Football',
    nameAr: 'كرة القدم',
    sportKey: 'football',
  ),
  Sport(id: 's2', nameEn: 'Padel', nameAr: 'بادل', sportKey: 'padel'),
  Sport(
    id: 's3',
    nameEn: 'Basketball',
    nameAr: 'كرة السلة',
    sportKey: 'basketball',
  ),
];

NearbyGameModel _tuesday(String id, DateTime at, int joined, int likes) =>
    NearbyGameModel(
      id: id,
      title: 'Tuesday 5-a-side',
      sportName: 'Football',
      scheduledAt: at,
      endAt: at.add(const Duration(minutes: 90)),
      status: 'ended',
      venueName: 'Dubai Sports City',
      distanceMeters: 2100,
      playerCount: joined,
      spotsRemaining: 10 - joined,
      isPublic: true,
      isCreated: true,
      minSkill: 4,
      maxSkill: 6,
      variantNameEn: 'Futsal 5s',
      variantNameAr: 'خماسي صالات',
      hostVerified: true,
      favoriteCount: likes,
      priceAed: 40,
    );

NearbyGameModel _pickup(String id, DateTime at, int joined, int likes) =>
    NearbyGameModel(
      id: id,
      title: 'Half court pickup',
      sportName: 'Basketball',
      scheduledAt: at,
      endAt: at.add(const Duration(minutes: 90)),
      status: 'ended',
      venueName: 'Zayed Sports City',
      distanceMeters: 6300,
      playerCount: joined,
      spotsRemaining: 10 - joined,
      isPublic: true,
      isJoined: true,
      minSkill: 1,
      maxSkill: 3,
      variantNameEn: 'Half court',
      variantNameAr: 'نصف ملعب',
      hostVerified: true,
      favoriteCount: likes,
      priceAed: 0,
    );

final _doubles = NearbyGameModel(
  id: 'hp1',
  title: 'دوري البادل الزوجي',
  sportName: 'Padel',
  scheduledAt: DateTime(2026, 1, 3, 21),
  endAt: DateTime(2026, 1, 3, 22),
  status: 'ended',
  venueName: 'Reform Athletica',
  distanceMeters: 4800,
  playerCount: 4,
  spotsRemaining: 0,
  isPublic: true,
  isJoined: true,
  minSkill: 7,
  maxSkill: 10,
  variantNameEn: 'Doubles',
  variantNameAr: 'زوجي',
  favoriteCount: 5,
  priceAed: 65,
);

/// A game open to the viewer, [joined] in and [spots] left.
NearbyGameModel _open(int joined, int spots, Duration starts) {
  final at = DateTime.now().add(starts);
  return NearbyGameModel(
    id: 'open$joined',
    title: 'Open game $joined',
    sportName: 'Football',
    scheduledAt: at,
    endAt: at.add(const Duration(minutes: 90)),
    status: 'upcoming',
    venueName: 'Dubai Sports City',
    distanceMeters: 2100,
    playerCount: joined,
    spotsRemaining: spots,
    isPublic: true,
    minSkill: 4,
    maxSkill: 6,
    variantNameEn: 'Futsal 5s',
    variantNameAr: 'خماسي صالات',
    hostVerified: true,
    favoriteCount: 14,
    priceAed: 40,
  );
}

final _organised = <NearbyGameModel>[
  _tuesday('ho1', DateTime(2025, 12, 30, 19, 30), 10, 14),
  _pickup('ho2', DateTime(2025, 12, 27, 18), 8, 22),
  _tuesday('ho3', DateTime(2025, 12, 23, 19, 30), 9, 9),
];
final _played = <NearbyGameModel>[
  _doubles,
  _tuesday('hp2', DateTime(2025, 12, 30, 19, 30), 10, 14),
  _pickup('hp3', DateTime(2025, 12, 20, 18), 10, 12),
];

/// Answers the past games by tab, paged as the server does.
class _Repo implements NearbyGamesRepository {
  _Repo({this.organised = const [], this.played = const []});

  final List<NearbyGameModel> organised;
  final List<NearbyGameModel> played;
  bool Function(DateTime? before) fails = (_) => false;

  /// The viewer's coming games, for the Play tab.
  List<NearbyGameModel> upcoming = const [];
  final reads = <({bool organised, DateTime? before, double? lat})>[];

  @override
  Future<Result<List<NearbyGameModel>, Failure>> getMyPastGames({
    required bool organised,
    required int limit,
    DateTime? before,
    double? originLat,
    double? originLng,
  }) async {
    reads.add((organised: organised, before: before, lat: originLat));
    if (fails(before)) {
      return const Err(
        Failure(category: FailureCode.network, message: 'offline'),
      );
    }
    return Ok(
      (organised ? this.organised : played)
          .where((g) => before == null || g.scheduledAt!.isBefore(before))
          .take(limit)
          .toList(),
    );
  }

  @override
  Future<Result<List<NearbyGameModel>, Failure>> getMyUpcomingGames({
    String? sportId,
    double? originLat,
    double? originLng,
  }) async => Ok(upcoming);

  @override
  Future<Result<List<NearbyGameModel>, Failure>> getAllGames({
    String? sportId,
    List<String>? areaIds,
    double? originLat,
    double? originLng,
  }) async => const Ok([]);

  @override
  Future<Result<List<NearbyGameModel>, Failure>> getNearbyGames({
    required double lat,
    required double lng,
    required int radiusMeters,
    String? sportId,
    NearbySortOrder sortOrder = NearbySortOrder.nearest,
  }) async => const Ok([]);
}

class _Location extends ActiveLocationNotifier {
  @override
  Future<ActiveLocationState> build() async => ActiveLocationReady(
    ActiveLocation(
      lat: 25.2,
      lng: 55.27,
      source: ActiveLocationSource.saved,
      savedLocationLabel: 'Sheikha Fatima Bint Mubarak Street',
      area: const Area(
        id: 'a1',
        name: 'Dubai Marina',
        district: 'Marina',
        city: 'Dubai',
        country: 'AE',
        centerLat: 25.2,
        centerLng: 55.27,
      ),
    ),
  );
}

Future<GoRouter> _pump(
  WidgetTester tester,
  _Repo repo, {
  String at = RoutePaths.gamesHistory,
  Locale locale = const Locale('en'),
  Brightness brightness = Brightness.light,
}) async {
  tester.view
    ..physicalSize = const Size(393, 852)
    ..devicePixelRatio = 1
    ..padding = const FakeViewPadding(top: 50, bottom: 34);
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: at,
    routes: <RouteBase>[
      GoRoute(path: RoutePaths.play, builder: (_, __) => const PlayScreen()),
      GoRoute(
        path: RoutePaths.gamesHistory,
        builder: (_, __) => const GamesHistoryScreen(),
      ),
      GoRoute(
        path: '/sports/games/:id',
        builder: (_, s) => Text('GAME ${s.pathParameters['id']}'),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        nearbyGamesRepositoryProvider.overrideWithValue(repo),
        activeLocationProvider.overrideWith(_Location.new),
        activeChallengeSportsByProfileCountryProvider.overrideWith(
          (ref) async => _sports,
        ),
        myProfileIdProvider.overrideWith((ref) async => 'me'),
        // What the Play tab reads.
        meetupActorProfileIdProvider.overrideWithValue(null),
        meetupsEnabledProvider.overrideWithValue(true),
        listingCityMissingProvider.overrideWithValue(false),
        listingCityPendingProvider.overrideWithValue(false),
        nearbyGamesProvider.overrideWith(
          (ref, p) async => <NearbyGameModel>[
            _open(9, 1, const Duration(hours: 3)),
            _open(4, 6, const Duration(hours: 5)),
          ],
        ),
        listingCityAreaIdsProvider.overrideWith((ref, c) async => ['a1']),
        meetupRepositoryProvider.overrideWithValue(
          FakeMeetupRepository()..list = <MeetupListItem>[],
        ),
        isFollowingProvider.overrideWith((ref, p) async => false),
      ],
      child: RepaintBoundary(
        key: const Key('shot'),
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: DabblerDesignSystemTheme.withFonts(
            DabblerDesignSystemTheme.withTokens(
              brightness == Brightness.dark
                  ? ThemeData.dark()
                  : ThemeData.light(),
            ),
            locale: locale,
          ),
          builder: (_, child) => DabblerToastProvider(child: child!),
          routerConfig: router,
        ),
      ),
    ),
  );
  await _settle(tester);
  return router;
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _shoot(WidgetTester tester, String name) async {
  expect(tester.takeException(), isNull);
  if (_dir.isEmpty) return;
  await settleImages(tester);
  await tester.runAsync(() async {
    final b =
        tester.renderObject(find.byKey(const Key('shot')))
            as RenderRepaintBoundary;
    final image = await b.toImage(pixelRatio: 2);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_dir/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(() async {
    await initHomeTestSupabase();
    await loadRenderFonts();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/connectivity_status'),
          (_) async => null,
        );
  });

  for (final locale in const [Locale('en'), Locale('ar')]) {
    for (final brightness in Brightness.values) {
      final ar = locale.languageCode == 'ar';
      final tag =
          '${ar ? 'ar' : 'en'}${brightness == Brightness.dark ? '-dark' : ''}';

      testWidgets('Organised and Played frames ($tag)', (tester) async {
        await _pump(
          tester,
          _Repo(organised: _organised, played: _played),
          locale: locale,
          brightness: brightness,
        );
        expect(find.byType(DabblerCardGame), findsNWidgets(3));
        expect(
          find.text(ar ? '10 من 10 لاعبين' : '10 of 10 players'),
          findsOneWidget,
        );
        expect(find.text(ar ? 'خلصت' : 'Ended'), findsNWidgets(3));
        expect(
          find.text(ar ? 'الثلاثاء 30 ديسمبر' : 'Tue 30 Dec'),
          findsOneWidget,
        );
        // Nothing to join.
        expect(find.byType(DabblerButton), findsNothing);
        await _shoot(tester, 'games-organised-$tag');
        await tester.tap(find.text(ar ? 'لعبتها' : 'Played'));
        await _settle(tester);
        expect(find.text(ar ? 'السبت 3 يناير' : 'Sat 3 Jan'), findsOneWidget);
        await _shoot(tester, 'games-played-$tag');
      });

      testWidgets('empty frame ($tag)', (tester) async {
        await _pump(tester, _Repo(), locale: locale, brightness: brightness);
        expect(
          find.text(ar ? 'لسه مفيش ماتشات سابقة' : 'No past games yet'),
          findsOneWidget,
        );
        expect(find.byType(DabblerTabs), findsOneWidget);
        await _shoot(tester, 'games-empty-$tag');
      });

      testWidgets('Play header: History first ($tag)', (tester) async {
        final soon = DateTime.now().add(const Duration(hours: 8));
        await _pump(
          tester,
          _Repo()
            ..upcoming = <NearbyGameModel>[
              _tuesday('u1', soon, 9, 14),
              _pickup('u2', soon.add(const Duration(days: 2)), 6, 5),
            ],
          at: RoutePaths.play,
          locale: locale,
          brightness: brightness,
        );
        final header = tester.widget<DabblerPageHeader>(
          find.byType(DabblerPageHeader),
        );
        expect(header.actions.map((a) => a.icon), <String>[
          'clock',
          'heart',
          'search-normal',
          'filter',
        ]);
        await _shoot(tester, 'play-$tag');
      });
    }
  }

  testWidgets('Play opens the history, and back returns to Play', (
    tester,
  ) async {
    await _pump(tester, _Repo(organised: _organised), at: RoutePaths.play);
    await tester.tap(find.bySemanticsLabel('History'));
    await _settle(tester);
    expect(find.text('Games history'), findsOneWidget);
    await tester.tap(find.byType(DabblerPageHeaderButton));
    await _settle(tester);
    expect(find.byType(PlayScreen), findsOneWidget);
    expect(fallbackTabFor(RoutePaths.gamesHistory), RoutePaths.play);
  });

  testWidgets('a card opens the game page; each tab reads its own games', (
    tester,
  ) async {
    final repo = _Repo(organised: _organised, played: _played);
    final router = await _pump(tester, repo);
    expect(repo.reads.map((r) => r.organised), [true]);
    await tester.tap(find.text('Half court pickup'));
    await _settle(tester);
    expect(find.text('GAME ho2'), findsOneWidget);
    router.pop();
    await _settle(tester);
    await tester.tap(find.text('Played'));
    await _settle(tester);
    expect(repo.reads.map((r) => r.organised), [true, false]);
  });

  testWidgets('a failed read is an error with a retry, not empty', (
    tester,
  ) async {
    final repo = _Repo(organised: _organised)..fails = (_) => true;
    await _pump(tester, repo);
    expect(find.text('No past games yet'), findsNothing);
    expect(find.text("Couldn't load your past games"), findsOneWidget);
    repo.fails = (_) => false;
    await tester.tap(find.byType(DabblerButton));
    await _settle(tester);
    expect(find.text('Tue 30 Dec'), findsOneWidget);
  });

  testWidgets('pages back in time, and retries a page that failed', (
    tester,
  ) async {
    final repo = _Repo(
      organised: <NearbyGameModel>[
        for (var i = 0; i < 40; i++)
          _tuesday(
            'g$i',
            DateTime(2025, 12, 30, 19, 30).subtract(Duration(days: i)),
            10,
            0,
          ),
      ],
    )..fails = (before) => before != null;
    await _pump(tester, repo);
    expect(repo.reads, hasLength(1));
    final list = find.byType(Scrollable).last;
    final failed = find.text("Couldn't load more games");
    await tester.scrollUntilVisible(
      failed,
      600,
      scrollable: list,
      maxScrolls: 60,
    );
    await _settle(tester);
    expect(repo.reads, hasLength(2));
    repo.fails = (_) => false;
    await tester.ensureVisible(find.byType(DabblerButton));
    await tester.tap(find.byType(DabblerButton));
    await _settle(tester);
    // The 40th game, 39 days before Tue 30 Dec.
    await tester.scrollUntilVisible(
      find.text('Fri 21 Nov'),
      600,
      scrollable: list,
      maxScrolls: 60,
    );
    expect(repo.reads, hasLength(3));
  });
}
