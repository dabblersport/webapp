// KAN-1119: Games history (the dashboard, its filters, empty, failed, links)
// and KAN-1117's History button of Play. Renders at 393x852, EN, AR and dark; PNGs are written only with
// `--dart-define=HISTORY_SHOTS_DIR=<dir>`.

import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:collection/collection.dart';
import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/core/fp/result.dart';
import 'package:dabbler/core/navigation/back_or_tab.dart';
import 'package:dabbler/data/models/active_location.dart';
import 'package:dabbler/data/models/area.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/attendance/data/attendance_repository.dart';
import 'package:dabbler/features/attendance/domain/check_in_models.dart';
import 'package:dabbler/features/auth_onboarding/presentation/providers/auth_profile_providers.dart'
    show currentUserIdProvider;
import 'package:dabbler/features/classes/presentation/providers/classes_providers.dart'
    show classesPersonaPendingProvider, isPartnerProvider;
import 'package:dabbler/features/explore/domain/history_record.dart';
import 'package:dabbler/features/explore/presentation/widgets/history_boxes.dart';
import 'package:dabbler/features/games/data/models/nearby_game_model.dart';
import 'package:dabbler/features/games/data/repositories/nearby_games_repository.dart';
import 'package:dabbler/features/games/presentation/providers/nearby_games_provider.dart';
import 'package:dabbler/features/games/presentation/screens/games_history_screen.dart';
import 'package:dabbler/features/games/presentation/widgets/game_history_card.dart';
import 'package:dabbler/features/games/presentation/widgets/games_listing_card.dart'
    show GameCardCounts;
import 'package:dabbler/features/games/providers/games_history_provider.dart';
import 'package:dabbler/features/location/domain/models/nearby_sort_order.dart';
import 'package:dabbler/features/location/providers/active_location_provider.dart';
import 'package:dabbler/features/location/providers/listing_city.dart';
import 'package:dabbler/features/meetups/domain/models/meetup_models.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_create_entry.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_providers.dart';
import 'package:dabbler/features/play/presentation/screens/play_screen.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/showup_rate/data/showup_rate_repository.dart';
import 'package:dabbler/features/showup_rate/domain/showup_rate.dart';
import 'package:dabbler/features/showup_rate/providers/showup_rate_providers.dart';
import 'package:dabbler/features/social/providers/post_providers.dart';
import 'package:dabbler/features/sports/presentation/providers/my_sports_provider.dart';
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
import 'games_history_frames.dart';

const _dir = String.fromEnvironment('HISTORY_SHOTS_DIR');

const _sports = <Sport>[
  Sport(
    id: 's1',
    nameEn: 'Football',
    nameAr: 'كرة القدم',
    sportKey: 'football',
    isChallengeSport: true,
  ),
  Sport(
    id: 's2',
    nameEn: 'Padel',
    nameAr: 'بادل',
    sportKey: 'padel',
    isChallengeSport: true,
  ),
  Sport(
    id: 's3',
    nameEn: 'Basketball',
    nameAr: 'كرة السلة',
    sportKey: 'basketball',
    isChallengeSport: true,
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

/// Answers the viewer's games, paged as the server does.
class _Repo implements NearbyGamesRepository {
  _Repo([this.games = const []]);

  final List<NearbyGameModel> games;
  bool fails = false;

  /// The viewer's coming games, for the Play tab.
  List<NearbyGameModel> upcoming = const [];
  final reads = <({bool organisedOnly, DateTime? before, double? lat})>[];

  @override
  Future<Result<List<NearbyGameModel>, Failure>> getMyRecord({
    required bool organisedOnly,
    required int limit,
    DateTime? before,
    double? originLat,
    double? originLng,
  }) async {
    reads.add((organisedOnly: organisedOnly, before: before, lat: originLat));
    if (fails) {
      return const Err(
        Failure(category: FailureCode.network, message: 'offline'),
      );
    }
    return Ok(
      <NearbyGameModel>[
            for (final g in games)
              if ((g.isCreated || !organisedOnly) &&
                  (before == null || g.scheduledAt!.isBefore(before)))
                g,
          ]
          .sorted((a, b) => b.scheduledAt!.compareTo(a.scheduledAt!))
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

/// Counts the no-shows and answers each game's outcome.
class _Attendance implements ShowUpRateRepository, AttendanceRepository {
  _Attendance(this.missed);

  final Set<String> missed;
  bool fails = false;
  final asked = <String>[];

  /// The most answers waited for at once.
  int most = 0;
  int _open = 0;

  @override
  Future<Result<ShowUpRate, Failure>> rateFor(String userId) async => Ok(
    ShowUpRate(
      confirmed: 9,
      attended: 9 - missed.length,
      noShows: missed.length,
      rate: null,
      enough: false,
    ),
  );

  @override
  Future<Result<MyAttendance, Failure>> my(String eventId) async {
    asked.add(eventId);
    most = math.max(most, ++_open);
    await Future<void>.delayed(const Duration(milliseconds: 1));
    _open--;
    if (fails) return const Err(Failure(message: 'offline'));
    return Ok(
      MyAttendance.fromJson(<String, dynamic>{
        'state': 'closed',
        'opens_at': '2026-01-01T00:00:00Z',
        'closes_at': '2026-01-01T00:45:00Z',
        'outcome': missed.contains(eventId) ? 'no_show_confirmed' : 'attended',
      }),
    );
  }

  @override
  Future<Result<DateTime?, Failure>> checkIn(String eventId) =>
      throw UnimplementedError();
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
  _Attendance? attendance,
  bool partner = false,
  bool pending = false,
  List<Sport> mine = _sports,
  double height = 852,
}) async {
  final record = attendance ?? _Attendance(const <String>{});
  tester.view
    ..physicalSize = Size(393, height)
    ..devicePixelRatio = 1
    ..padding = const FakeViewPadding(top: 50, bottom: 34);
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: at,
    routes: <RouteBase>[
      GoRoute(path: RoutePaths.play, builder: (_, __) => const PlayScreen()),
      GoRoute(
        path: RoutePaths.gamesHistory,
        builder: (_, s) => GamesHistoryScreen(
          filter: HistoryFilter.parse(s.uri.queryParameters['filter']),
        ),
      ),
      GoRoute(
        path: RoutePaths.createPlay,
        builder: (_, __) => const Text('CREATE'),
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
        gamesHistoryNowProvider.overrideWithValue(() => kGamesFrameNow),
        isPartnerProvider.overrideWithValue(partner),
        mySportsNowProvider.overrideWithValue(MySports(mine)),
        classesPersonaPendingProvider.overrideWithValue(pending),
        currentUserIdProvider.overrideWithValue('me'),
        showUpRateRepositoryProvider.overrideWithValue(record),
        attendanceRepositoryProvider.overrideWithValue(record),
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

      final height = brightness == Brightness.dark ? 1200.0 : 2160.0;

      testWidgets('contributor frame ($tag)', (tester) async {
        final (:games, :missed) = contributorGames(ar);
        await _pump(
          tester,
          _Repo(games),
          attendance: _Attendance(missed),
          locale: locale,
          brightness: brightness,
          height: height,
        );
        expect(_boxes(tester), <(String, String)>[
          ('89', ar ? 'كل الماتشات' : 'All games'),
          ('37', ar ? 'نظمتها' : 'Organised'),
          ('64', ar ? 'لعبتها' : 'Played'),
          ('3', ar ? 'القادمة' : 'Upcoming'),
          ('3', ar ? 'فاتتني' : 'Missed'),
          ('4', ar ? 'اتلغت' : 'Cancelled'),
        ]);
        expect(
          find.text(ar ? '3 من 4 لاعيبة' : '3 of 4 players'),
          findsOneWidget,
        );
        expect(find.text(ar ? 'فاضل مكانين' : '2 spots left'), findsOneWidget);
        // Nothing to join, nothing to like.
        expect(find.byType(DabblerButton), findsNothing);
        expect(find.byType(GameCardCounts), findsNothing);
        await _shoot(tester, 'games-contributor-$tag');
        await _tapBox(tester, HistoryFilter.organised);
        expect(
          find.text(ar ? 'ماتشات نظمتها' : 'Games I organised'),
          findsOneWidget,
        );
        await _shoot(tester, 'games-organised-$tag');
        await _tapSport(tester, ar ? 'بادل' : 'Padel');
        await _shoot(tester, 'games-organised-padel-$tag');
        await _tapBox(tester, HistoryFilter.all);
        await _shoot(tester, 'games-padel-$tag');
      });

      testWidgets('partner frame ($tag)', (tester) async {
        final repo = _Repo(partnerGames(ar));
        await _pump(
          tester,
          repo,
          partner: true,
          locale: locale,
          brightness: brightness,
          height: height,
        );
        expect(_boxes(tester), <(String, String)>[
          ('12', ar ? 'كل الماتشات' : 'All games'),
          ('2', ar ? 'القادمة' : 'Upcoming'),
          ('9', ar ? 'خلصت' : 'Completed'),
          ('1', ar ? 'اتلغت' : 'Cancelled'),
        ]);
        expect(repo.reads.single.organisedOnly, isTrue);
        await _shoot(tester, 'games-partner-$tag');
      });

      testWidgets('empty frames ($tag)', (tester) async {
        for (final partner in [false, true]) {
          await _pump(
            tester,
            _Repo(),
            partner: partner,
            locale: locale,
            brightness: brightness,
          );
          expect(
            find.text(ar ? 'لسه مفيش ماتشات' : 'No games yet'),
            findsOneWidget,
          );
          expect(find.byType(HistoryBoxes), findsNothing);
          expect(
            tester.widget<DabblerTipRail>(find.byType(DabblerTipRail)).tips,
            hasLength(4),
          );
          expect(
            tester.widget<DabblerButton>(find.byType(DabblerButton)).label,
            partner
                ? (ar ? 'اعمل ماتش' : 'Create game')
                : (ar ? 'شوف الماتشات' : 'Find a game'),
          );
          await _shoot(
            tester,
            'games-empty-${partner ? 'partner' : 'contributor'}-$tag',
          );
          await tester.pumpWidget(const SizedBox.shrink());
        }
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
    await _pump(tester, _Repo(partnerGames(false)), at: RoutePaths.play);
    await tester.tap(find.bySemanticsLabel('History'));
    await _settle(tester);
    expect(find.text('Games history'), findsOneWidget);
    await tester.tap(find.byType(DabblerPageHeaderButton));
    await _settle(tester);
    expect(find.byType(PlayScreen), findsOneWidget);
    expect(fallbackTabFor(RoutePaths.gamesHistory), RoutePaths.play);
  });

  testWidgets('every box opens as many cards as it says', (tester) async {
    final (:games, :missed) = contributorGames(false);
    // Tall enough that the list builds every card.
    await _pump(
      tester,
      _Repo(games),
      attendance: _Attendance(missed),
      height: 30000,
    );
    int cards() => find.byType(GameHistoryCard).evaluate().length;
    expect(cards(), 89);
    for (final f in <HistoryFilter>[
      HistoryFilter.organised,
      HistoryFilter.played,
      HistoryFilter.upcoming,
      HistoryFilter.missed,
      HistoryFilter.cancelled,
    ]) {
      await _tapBox(tester, f);
      expect('${cards()}', _box(tester, f).value, reason: f.name);
      expect(_box(tester, f).selected, isTrue);
      expect(_box(tester, HistoryFilter.all).selected, isFalse);
      // Every card carries its date, newest first.
      expect(find.text('Upcoming'), findsOneWidget);
      final days = tester
          .widgetList<GameHistoryCard>(find.byType(GameHistoryCard))
          .toList();
      expect(days.every((c) => c.showDay), isTrue);
      expect(
        days.map((c) => c.event.at).isSorted((a, b) => b.compareTo(a)),
        isTrue,
      );
    }
  });

  group('sport chips', () {
    testWidgets('one per own sport with games, none active, also from a link', (
      tester,
    ) async {
      for (final at in ['', '?filter=organised']) {
        await _pump(
          tester,
          _Repo(contributorGames(false).games),
          at: '${RoutePaths.gamesHistory}$at',
        );
        // Basketball has no games here.
        expect(_chips(tester), [('Football', false), ('Padel', false)]);
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });

    testWidgets('another sport of the record gets no chip', (tester) async {
      await _pump(
        tester,
        _Repo(contributorGames(false).games),
        mine: [_sports[1]],
      );
      expect(_chips(tester), [('Padel', false)]);
    });

    testWidgets('no row for one sport, or for a viewer with none', (
      tester,
    ) async {
      final all = contributorGames(false).games;
      final padel = all.where((g) => g.sportName == 'Padel').toList();
      await _pump(tester, _Repo(padel));
      expect(find.byType(DabblerChipRail), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      await _pump(tester, _Repo(all), mine: const []);
      expect(find.byType(DabblerChipRail), findsNothing);
    });

    testWidgets('tap, switch, tap again; every number is its cards', (
      tester,
    ) async {
      final (:games, :missed) = contributorGames(false);
      final repo = _Repo(games);
      final attendance = _Attendance(missed);
      await _pump(tester, repo, attendance: attendance, height: 30000);
      final asked = attendance.asked.length;
      final whole = _boxes(tester);
      for (final name in ['Football', 'Padel']) {
        await _tapSport(tester, name);
        expect(_chips(tester).where((c) => c.$2).map((c) => c.$1), [name]);
        for (final f in HistoryFilter.values) {
          final box = find.byKey(HistoryBoxes.keyOf(f));
          if (box.evaluate().isEmpty) continue;
          if (f != HistoryFilter.all) await _tapBox(tester, f);
          final cards = tester
              .widgetList<GameHistoryCard>(find.byType(GameHistoryCard))
              .toList();
          expect('${cards.length}', _box(tester, f).value, reason: f.name);
          expect(cards.every((c) => c.event.item.sportName == name), isTrue);
        }
        await _tapBox(tester, HistoryFilter.all);
      }
      await _tapSport(tester, 'Padel');
      expect(_chips(tester).any((c) => c.$2), isFalse);
      expect(_boxes(tester), whole);
      // Nothing was read again.
      expect(repo.reads, hasLength(1));
      expect(attendance.asked, hasLength(asked));
    });

    testWidgets('a box at zero for the sport falls back to All, for good', (
      tester,
    ) async {
      // The partner's one cancelled game is football.
      await _pump(tester, _Repo(partnerGames(false)), partner: true);
      await _tapBox(tester, HistoryFilter.cancelled);
      await _tapSport(tester, 'Padel');
      expect(find.text('Cancelled games'), findsNothing);
      expect(_box(tester, HistoryFilter.all).selected, isTrue);
      expect(_box(tester, HistoryFilter.all).value, '1');
      await _tapSport(tester, 'Padel');
      expect(_box(tester, HistoryFilter.all).selected, isTrue);
      expect(find.byType(GameHistoryCard), findsWidgets);
    });

    testWidgets('the X clears the box, not the sport', (tester) async {
      await _pump(tester, _Repo(partnerGames(false)), partner: true);
      await _tapSport(tester, 'Football');
      await _tapBox(tester, HistoryFilter.completed);
      await tester.tap(find.bySemanticsLabel('Clear filter'));
      await _settle(tester);
      expect(_box(tester, HistoryFilter.all).selected, isTrue);
      expect(_box(tester, HistoryFilter.all).value, '11');
      expect(_chips(tester), [('Football', true), ('Padel', false)]);
    });

    testWidgets('12 over and under the pills, a 45 target, a toggle button', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, _Repo(partnerGames(false)), partner: true);
      final chip = find.widgetWithText(DabblerChip, 'Football');
      Rect pill() => tester.getRect(
        find.descendant(of: chip, matching: find.byType(DabblerSurface)).first,
      );
      double closeTop() =>
          tester.getRect(find.bySemanticsLabel('Clear filter')).center.dy - 20;
      final grid = tester.getRect(find.byType(DabblerStatGrid));
      expect(tester.getSize(chip).height, greaterThanOrEqualTo(44));
      expect(pill().top - grid.bottom, moreOrLessEquals(12, epsilon: 0.01));
      await _tapBox(tester, HistoryFilter.cancelled);
      expect(closeTop() - pill().bottom, moreOrLessEquals(12, epsilon: 0.01));
      await _tapSport(tester, 'Football');
      expect(
        tester.getSemantics(chip),
        isSemantics(
          label: 'Football',
          isButton: true,
          hasSelectedState: true,
          isSelected: true,
        ),
      );
      handle.dispose();
    });
  });

  testWidgets('a filter is cleared by the X, the box again, or All', (
    tester,
  ) async {
    await _pump(tester, _Repo(partnerGames(false)), partner: true);
    Future<void> on() async {
      await _tapBox(tester, HistoryFilter.cancelled);
      expect(find.text('Cancelled games'), findsOneWidget);
      expect(find.byType(GameHistoryCard), findsOneWidget);
    }

    void off() {
      expect(find.text('Cancelled games'), findsNothing);
      expect(_box(tester, HistoryFilter.all).selected, isTrue);
    }

    await on();
    final clear = find.bySemanticsLabel('Clear filter');
    // The 40 circle answers to a 44 target.
    await tester.tapAt(tester.getCenter(clear) + const Offset(21.9, -21.9));
    await _settle(tester);
    off();
    await on();
    await _tapBox(tester, HistoryFilter.cancelled);
    off();
    await on();
    await _tapBox(tester, HistoryFilter.all);
    off();
    // Another box switches.
    await on();
    await _tapBox(tester, HistoryFilter.upcoming);
    expect(find.text('Upcoming games'), findsOneWidget);
    expect(find.byType(GameHistoryCard), findsNWidgets(2));
  });

  testWidgets('a link opens its box; a wrong or empty one opens All', (
    tester,
  ) async {
    const at = '${RoutePaths.gamesHistory}?filter=';
    final (:games, missed: _) = contributorGames(false);
    for (final (name, partner, title) in <(String, bool, String?)>[
      ('organised', false, 'Games I organised'),
      ('cancelled', true, 'Cancelled games'),
      ('organised', true, null),
      ('missed', false, null),
      ('nope', false, null),
    ]) {
      await _pump(tester, _Repo(games), at: '$at$name', partner: partner);
      expect(
        _box(tester, HistoryFilter.all).selected,
        title == null,
        reason: name,
      );
      if (title != null) expect(find.text(title), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('boxes at zero are left out and the grid closes up', (
    tester,
  ) async {
    NearbyGameModel past(String id, {bool cancelled = false}) => frameGame(
      id,
      'foot6',
      DateTime(2026, 1, 1, 20),
      joined: 12,
      mine: true,
      cancelled: cancelled,
    );
    await _pump(tester, _Repo([past('a')]), partner: true);
    expect(_boxes(tester).map((b) => b.$2), ['All games', 'Completed']);
    final grid = tester.getRect(find.byType(DabblerStatGrid));
    final all = tester.getRect(
      find.byKey(HistoryBoxes.keyOf(HistoryFilter.all)),
    );
    final one = tester.getRect(
      find.byKey(HistoryBoxes.keyOf(HistoryFilter.completed)),
    );
    // One small box is as tall as the big one.
    expect((one.top, one.bottom), (all.top, all.bottom));
    expect(one.right, moreOrLessEquals(grid.right, epsilon: 0.01));
    expect(grid.height, all.height);
  });

  testWidgets('a box is a button that says its number and its state', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, _Repo(partnerGames(false)), partner: true);
    expect(
      tester.getSemantics(find.bySemanticsLabel('12, All games')),
      isSemantics(isButton: true, hasSelectedState: true, isSelected: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('1, Cancelled')),
      isSemantics(isButton: true, hasSelectedState: true, isSelected: false),
    );
    handle.dispose();
  });

  testWidgets('a long list builds only the cards in view', (tester) async {
    await _pump(tester, _Repo(contributorGames(false).games));
    expect(find.byType(GameHistoryCard).evaluate().length, lessThan(10));
  });

  group('missed', () {
    testWidgets('asks only for played games, four at a time', (tester) async {
      final (:games, :missed) = contributorGames(false);
      final attendance = _Attendance(missed);
      await _pump(tester, _Repo(games), attendance: attendance);
      expect(attendance.most, 4);
      // Played and missed: 64 and 3.
      expect(attendance.asked.toSet(), hasLength(67));
      expect(attendance.asked, hasLength(67));
    });

    testWidgets('no no-shows on record: asks nothing', (tester) async {
      final attendance = _Attendance(const <String>{});
      final games = contributorGames(false).games;
      await _pump(tester, _Repo(games), attendance: attendance);
      expect(attendance.asked, isEmpty);
      expect(_box(tester, HistoryFilter.played).value, '67');
    });

    testWidgets('a failed answer leaves the game as played', (tester) async {
      final (:games, :missed) = contributorGames(false);
      await _pump(
        tester,
        _Repo(games),
        attendance: _Attendance(missed)..fails = true,
      );
      expect(_box(tester, HistoryFilter.played).value, '67');
      expect(_boxes(tester).map((b) => b.$2), isNot(contains('Missed')));
    });
  });

  testWidgets('a card opens the game page', (tester) async {
    await _pump(tester, _Repo(partnerGames(false)), partner: true);
    await tester.tap(find.text('6-a-side football').first);
    await _settle(tester);
    expect(find.text('GAME u0'), findsOneWidget);
  });

  testWidgets('waits for the account type before it draws or reads', (
    tester,
  ) async {
    final repo = _Repo(partnerGames(false));
    await _pump(tester, repo, pending: true);
    expect(find.byType(HistoryBoxes), findsNothing);
    expect(find.byType(DabblerSpinner), findsOneWidget);
    expect(repo.reads, isEmpty);
  });

  testWidgets('a failed read is an error with a retry, not empty', (
    tester,
  ) async {
    final repo = _Repo(partnerGames(false))..fails = true;
    await _pump(tester, repo, partner: true);
    expect(find.text('No games yet'), findsNothing);
    expect(find.text("Couldn't load your past games"), findsOneWidget);
    repo.fails = false;
    await tester.tap(find.byType(DabblerButton));
    await _settle(tester);
    expect(_box(tester, HistoryFilter.all).value, '12');
  });

  testWidgets('empty: Find a game opens Play, Create game the composer', (
    tester,
  ) async {
    await _pump(tester, _Repo());
    await tester.tap(find.byType(DabblerButton));
    await _settle(tester);
    expect(find.byType(PlayScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await _pump(tester, _Repo(), partner: true);
    await tester.tap(find.byType(DabblerButton));
    await _settle(tester);
    expect(find.text('CREATE'), findsOneWidget);
  });
}

DabblerStatTile _box(WidgetTester tester, HistoryFilter f) =>
    tester.widget<DabblerStatTile>(find.byKey(HistoryBoxes.keyOf(f)));

/// The dashboard's numbers and words, in order.
List<(String, String)> _boxes(WidgetTester tester) => <(String, String)>[
  for (final t
      in tester.widget<DabblerStatGrid>(find.byType(DabblerStatGrid)).children)
    (t.value, t.label),
];

Future<void> _tapBox(WidgetTester tester, HistoryFilter f) async {
  await tester.tap(find.byKey(HistoryBoxes.keyOf(f)));
  await _settle(tester);
}

/// The sport chips and which one is active.
List<(String, bool)> _chips(WidgetTester tester) => <(String, bool)>[
  for (final c in tester.widgetList<DabblerChip>(
    find.descendant(
      of: find.byType(DabblerChipRail),
      matching: find.byType(DabblerChip),
    ),
  ))
    (c.label, c.selected),
];

Future<void> _tapSport(WidgetTester tester, String name) async {
  await tester.tap(find.widgetWithText(DabblerChip, name));
  await _settle(tester);
}
