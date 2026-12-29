// KAN-1117: the Upcoming row of Play: the viewer's own coming games and
// meetups. Renders at 393x852, EN, AR and dark; PNGs are written only with
// `--dart-define=HISTORY_SHOTS_DIR=<dir>`.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/data/models/active_location.dart';
import 'package:dabbler/data/models/area.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/explore/presentation/widgets/upcoming_rail.dart';
import 'package:dabbler/features/games/data/models/nearby_game_model.dart';
import 'package:dabbler/features/games/presentation/providers/nearby_games_provider.dart';
import 'package:dabbler/features/games/presentation/widgets/games_listing_card.dart';
import 'package:dabbler/features/location/providers/active_location_provider.dart';
import 'package:dabbler/features/location/providers/listing_city.dart';
import 'package:dabbler/features/meetups/domain/models/meetup_models.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_create_entry.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_filters.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_providers.dart';
import 'package:dabbler/features/meetups/presentation/widgets/meetup_listing_card.dart';
import 'package:dabbler/features/play/presentation/providers/play_filters.dart';
import 'package:dabbler/features/play/presentation/providers/play_scope.dart';
import 'package:dabbler/features/play/presentation/screens/play_screen.dart';
import 'package:dabbler/features/play/presentation/widgets/play_empty_state.dart';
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

/// Just before the frame's first item starts.
final _now = DateTime(2026, 9, 2, 5, 59, 30);

const _sports = <Sport>[
  Sport(
    id: 's1',
    nameEn: 'Football',
    nameAr: 'كرة القدم',
    sportKey: 'football',
  ),
  Sport(id: 's2', nameEn: 'Padel', nameAr: 'بادل', sportKey: 'padel'),
];

NearbyGameModel _game(
  String id, {
  String title = 'Tuesday 5-a-side',
  DateTime? at,
  int minutes = 60,
  String status = 'upcoming',
}) {
  final start = at ?? DateTime(2026, 9, 2, 19, 30);
  return NearbyGameModel(
    id: id,
    title: title,
    sportName: 'Football',
    scheduledAt: start,
    endAt: start.add(Duration(minutes: minutes)),
    status: status,
    venueName: 'Dubai Sports City',
    distanceMeters: 3100,
    playerCount: 9,
    spotsRemaining: 1,
    isPublic: true,
    minSkill: 4,
    maxSkill: 6,
    priceAed: 40,
  );
}

MeetupListItem _meetup(
  String id, {
  String title = 'Sunrise run',
  DateTime? at,
  String sport = 's9',
  bool cancelled = false,
}) {
  final start = at ?? DateTime(2026, 9, 2, 6);
  return MeetupListItem(
    id: id,
    title: title,
    startAt: start,
    endAt: start.add(const Duration(minutes: 45)),
    capacity: 40,
    goingCount: 24,
    myRsvpStatus: 'going',
    isCancelled: cancelled,
    sportId: sport,
    sportNameEn: 'Running',
    venueName: 'Kite Beach',
    areaId: 'a1',
  );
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

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  List<NearbyGameModel> games = const [],
  List<MeetupListItem> meetups = const [],
  List<NearbyGameModel>? myGames = const [],
  List<MeetupListItem> myMeetups = const [],
  bool myMeetupsFail = false,
  List<Override> overrides = const [],
  Locale locale = const Locale('en'),
  Brightness brightness = Brightness.light,
}) async {
  tester.view
    ..physicalSize = const Size(393, 852)
    ..devicePixelRatio = 1
    ..padding = const FakeViewPadding(top: 50, bottom: 34);
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: RoutePaths.play,
    routes: <RouteBase>[
      GoRoute(path: RoutePaths.play, builder: (_, __) => const PlayScreen()),
      GoRoute(
        path: RoutePaths.gameDetail(':id'),
        builder: (_, s) => Text('GAME ${s.pathParameters['id']}'),
      ),
      GoRoute(
        path: RoutePaths.meetupDetail(':id'),
        builder: (_, s) => Text('MEETUP ${s.pathParameters['id']}'),
      ),
    ],
  );
  addTearDown(router.dispose);
  final repo = FakeMeetupRepository()
    ..list = meetups
    ..mine = myMeetups
    ..mineFailure = myMeetupsFail
        ? const Failure(category: FailureCode.network, message: 'offline')
        : null
    ..sports = const <MeetupSport>[
      MeetupSport(id: 's9', nameEn: 'Running', nameAr: 'جري'),
    ]
    ..nearbyList = const <NearbyMeetup>[
      NearbyMeetup(id: 'm1', title: 'Sunrise run', distanceM: 4600),
    ];
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        activeLocationProvider.overrideWith(_Location.new),
        activeChallengeSportsByProfileCountryProvider.overrideWith(
          (ref) async => _sports,
        ),
        myProfileIdProvider.overrideWith((ref) async => 'me'),
        meetupActorProfileIdProvider.overrideWithValue(null),
        meetupsEnabledProvider.overrideWithValue(true),
        meetupClockProvider.overrideWithValue(() => _now),
        listingCityMissingProvider.overrideWithValue(false),
        listingCityPendingProvider.overrideWithValue(false),
        listingCityAreaIdsProvider.overrideWith((ref, c) async => ['a1']),
        nearbyGamesProvider.overrideWith((ref, p) async => games),
        myPinnedGamesProvider.overrideWith(
          (ref, sport) async => myGames == null
              ? throw Exception('offline')
              // The games here are all football.
              : sport == null || sport == 's1'
              ? myGames
              : const <NearbyGameModel>[],
        ),
        meetupRepositoryProvider.overrideWithValue(repo),
        isFollowingProvider.overrideWith((ref, p) async => false),
        ...overrides,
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
  return ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _shoot(WidgetTester tester, String name) async {
  expect(tester.takeException(), isNull);
  if (_dir.isEmpty) return;
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(const Key('shot')),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('$_dir/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
  });
}

List<String> _titles(WidgetTester tester) => <String>[
  for (final t in tester.widgetList<DabblerCardUpcoming>(
    find.byType(DabblerCardUpcoming),
  ))
    t.title,
];

final _row = find.byKey(UpcomingRow.rowKey);

void main() {
  setUpAll(() async {
    await initHomeTestSupabase();
    await loadRenderFonts();
  });
  setUp(() {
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
          '${locale.languageCode}${brightness == Brightness.dark ? '-dark' : ''}';

      testWidgets('several, the filters and their sheet ($tag)', (
        tester,
      ) async {
        await _pump(
          tester,
          locale: locale,
          brightness: brightness,
          myGames: [_game('g1')],
          myMeetups: [_meetup('m1')],
          games: [
            _game('g1'),
            _game('g2', title: 'Half court pickup'),
          ],
          meetups: [
            _meetup('m1'),
            _meetup('m2', title: 'Sunset yoga'),
          ],
          overrides: [
            playNearbyProvider.overrideWith((ref) => true),
            playSortProvider.overrideWith((ref) => PlaySort.lowestPrice),
          ],
        );
        expect(_titles(tester), ['Sunrise run', 'Tuesday 5-a-side']);
        final first = tester.widget<DabblerCardUpcoming>(
          find.byType(DabblerCardUpcoming).first,
        );
        expect(first.rail, isTrue);
        expect(
          first.when!.replaceAll('\u00a0', ' '),
          ar ? '2 سبت · 6:00 ص · 45 دقيقة' : 'Sep 2 · 6:00 AM · 45 min',
        );
        expect(first.distance, ar ? '4.6 كم' : '4.6 km');
        expect(first.countdownUnit, ar ? 'د' : 'min');
        await _shoot(tester, 'play-upcoming-$tag');
        await tester.tap(
          find.descendant(
            of: find.byType(DabblerPageHeader),
            matching: find.byWidgetPredicate(
              (w) => w is DabblerIcon && w.name == 'filter',
            ),
          ),
        );
        await _settle(tester);
        await _shoot(tester, 'play-filters-$tag');
      });

      testWidgets('one ($tag)', (tester) async {
        await _pump(
          tester,
          locale: locale,
          brightness: brightness,
          myGames: [_game('g1')],
          games: [_game('g2', title: 'Half court pickup')],
        );
        final tile = tester.widget<DabblerCardUpcoming>(
          find.byType(DabblerCardUpcoming),
        );
        expect(tile.rail, isFalse);
        expect(tile.month, ar ? 'سبت' : 'SEP');
        expect(tile.day, '2');
        expect(tile.when!.replaceAll('\u00a0', ' '), ar ? '7:30 م' : '7:30 PM');
        // A Latin venue does not pull the Arabic time apart.
        if (ar) expect(tile.place, '\u2068Dubai Sports City\u2069');
        await _shoot(tester, 'play-upcoming-one-$tag');
      });
    }
  }

  testWidgets('none: no row, the list as it was', (tester) async {
    await _pump(tester, games: [_game('g1')], meetups: [_meetup('m1')]);
    expect(_row, findsNothing);
    expect(find.byType(GamesListingCard), findsOneWidget);
    expect(find.byType(MeetupListingCard), findsOneWidget);
  });

  testWidgets('an item in the row is not in the list below', (tester) async {
    await _pump(
      tester,
      myGames: [_game('g1')],
      myMeetups: [_meetup('m1')],
      games: [
        _game('g1'),
        _game('g2', title: 'Other game'),
      ],
      meetups: [
        _meetup('m1'),
        _meetup('m2', title: 'Other meetup'),
      ],
    );
    expect(find.text('Tuesday 5-a-side'), findsOneWidget);
    expect(find.text('Sunrise run'), findsOneWidget);
    expect(find.byType(GamesListingCard), findsOneWidget);
    await tester.drag(find.byType(GamesListingCard), const Offset(0, -400));
    await _settle(tester);
    expect(find.text('Other meetup'), findsOneWidget);
    expect(find.byType(MeetupListingCard), findsOneWidget);
  });

  testWidgets('cancelled, ended and past ones are not in it', (tester) async {
    await _pump(
      tester,
      myGames: [
        _game('g1', status: 'cancelled'),
        _game('g2', status: 'ended'),
        _game('g3', at: DateTime(2026, 9, 1, 19)),
      ],
      myMeetups: [_meetup('m1', cancelled: true)],
    );
    expect(_row, findsNothing);
  });

  testWidgets('soonest first across games and meetups, each on its tint', (
    tester,
  ) async {
    await _pump(
      tester,
      myGames: [
        _game('g2', title: 'C', at: DateTime(2026, 9, 5, 10)),
        _game('g1', title: 'A', at: DateTime(2026, 9, 3, 10)),
      ],
      myMeetups: [_meetup('m1', title: 'B', at: DateTime(2026, 9, 4, 10))],
    );
    expect(_titles(tester), ['A', 'B', 'C']);
    expect(
      tester
          .widgetList<DabblerCardUpcoming>(find.byType(DabblerCardUpcoming))
          .map((t) => DabblerCardUpcomingTone.values.indexOf(t.tone)),
      [0, 2, 1],
    );
  });

  testWidgets('a failed read leaves the list as it is', (tester) async {
    await _pump(
      tester,
      myGames: null,
      myMeetupsFail: true,
      games: [_game('g1')],
      meetups: [_meetup('m1')],
    );
    expect(_row, findsNothing);
    expect(find.byType(GamesListingCard), findsOneWidget);
    expect(find.byType(MeetupListingCard), findsOneWidget);
  });

  testWidgets('one failed read still shows what the other gave', (
    tester,
  ) async {
    await _pump(
      tester,
      myGames: null,
      myMeetups: [_meetup('m1')],
      games: [_game('g1')],
      meetups: [_meetup('m1')],
    );
    expect(_titles(tester), ['Sunrise run']);
    expect(find.byType(GamesListingCard), findsOneWidget);
    expect(find.byType(MeetupListingCard), findsNothing);
  });

  testWidgets('filters do not narrow it, and it stands over the empty answer', (
    tester,
  ) async {
    await _pump(
      tester,
      myGames: [_game('g1')],
      games: [_game('g1')],
      overrides: [
        playDateProvider.overrideWith((ref) => GamesDateFilter.tomorrow),
      ],
    );
    expect(_titles(tester), ['Tuesday 5-a-side']);
    expect(find.byType(PlayEmpty), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the sport tab applies', (tester) async {
    await _pump(tester, myGames: [_game('g1')], myMeetups: [_meetup('m1')]);
    expect(_titles(tester), hasLength(2));
    await tester.tap(find.text('Football'));
    await _settle(tester);
    expect(_titles(tester), ['Tuesday 5-a-side']);
    await tester.tap(find.text('Padel'));
    await _settle(tester);
    expect(_titles(tester), isEmpty);
  });

  testWidgets('taps open the game and the meetup', (tester) async {
    await _pump(tester, myGames: [_game('g1')], myMeetups: [_meetup('m1')]);
    await tester.tap(find.text('Tuesday 5-a-side'));
    await _settle(tester);
    expect(find.text('GAME g1'), findsOneWidget);
    GoRouter.of(tester.element(find.text('GAME g1'))).pop();
    await _settle(tester);
    await tester.tap(find.text('Sunrise run'));
    await _settle(tester);
    expect(find.text('MEETUP m1'), findsOneWidget);
  });

  testWidgets('playHasUpcoming still answers for the list, not the row', (
    tester,
  ) async {
    final c = await _pump(tester, myGames: [_game('g1')]);
    expect(_row, findsOneWidget);
    expect(c.read(playHasUpcomingProvider(null)), isFalse);
  });
}
