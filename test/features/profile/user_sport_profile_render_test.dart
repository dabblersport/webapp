import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dabbler/data/models/profile/profile_statistics.dart';
import 'package:dabbler/data/models/profile/user_profile.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/data/models/profile/sports_profile.dart' as sp;
import 'package:dabbler/data/models/sport_profiles/sport_profile.dart';
import 'package:dabbler/data/models/sport_profiles/sport_profile_badge.dart';
import 'package:dabbler/data/models/sport_profiles/sport_profile_tier.dart';
import 'package:dabbler/data/models/sport_profiles/sport_profile_event.dart';
import 'package:dabbler/features/explore/presentation/screens/sports_history_screen.dart'
    show PastGame;
import 'package:dabbler/features/games/providers/game_history_providers.dart';
import 'package:dabbler/features/profile/domain/models/sport_tracker.dart';
import 'package:dabbler/features/profile/presentation/controllers/profile_controller.dart';
import 'package:dabbler/features/profile/presentation/controllers/sports_profile_controller.dart';
import 'package:dabbler/features/profile/presentation/models/sport_profile_route_args.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/profile/presentation/providers/sport_profile_view_provider.dart';
import 'package:dabbler/features/profile/presentation/providers/visited_profile_providers.dart';
import 'package:dabbler/features/profile/presentation/screens/profile/sport_profile_screen.dart';
import 'package:dabbler/features/profile/presentation/screens/profile/user_profile_screen.dart';
import 'package:dabbler/features/social/block_providers.dart';
import 'package:dabbler/features/social/providers/post_providers.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart' hide Icons;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../home/home_test_harness.dart';
import '../../support/render_mode.dart';

const String _shotsDir = String.fromEnvironment('PROFILE_SHOTS_DIR');
const Key _key = Key('shot');

Future<void> _shoot(WidgetTester tester, String name) async {
  if (_shotsDir.isEmpty) return;
  await tester.runAsync(() async {
    final RenderRepaintBoundary boundary =
        tester.renderObject(find.byKey(_key)) as RenderRepaintBoundary;
    final ui.Image image = await boundary.toImage(pixelRatio: 2);
    final ByteData? png = await image.toByteData(
      format: ui.ImageByteFormat.png,
    );
    Directory(_shotsDir).createSync(recursive: true);
    File('$_shotsDir/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

class _FakeProfile extends StateNotifier<ProfileState>
    implements ProfileController {
  _FakeProfile(super.state);
  @override
  Future<void> loadProfile(
    String userId, {
    String? profileType,
    bool filterActive = true,
    String? profileId,
  }) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSports extends StateNotifier<SportsProfileState>
    implements SportsProfileController {
  _FakeSports()
    : super(
        const SportsProfileState(
          profiles: <sp.SportProfile>[
            sp.SportProfile(
              sportId: 's-padel',
              sportName: 'Padel',
              skillLevel: sp.SkillLevel.advanced,
              isPrimarySport: true,
              gamesPlayed: 120,
              averageRating: 4.9,
            ),
            sp.SportProfile(
              sportId: 's-tennis',
              sportName: 'Tennis',
              skillLevel: sp.SkillLevel.intermediate,
              isPrimarySport: true,
              gamesPlayed: 60,
              averageRating: 4.9,
            ),
          ],
        ),
      );
  @override
  Future<void> loadSportsProfiles(String userId, {String? profileId}) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

UserProfile _aisha() => UserProfile(
  id: 'p-aisha',
  userId: 'u-aisha',
  username: 'aisha_plays',
  displayName: 'Aisha Khan',
  createdAt: DateTime(2024),
  updatedAt: DateTime(2024),
  bio: 'Padel 4.0, tennis when courts are free. Left-handed, sorry in advance.',
  age: 29,
  city: 'Dubai',
  country: 'UAE',
  personaType: 'player',
  preferredSport: 's-padel',
  interests: const ['s-padel', 's-tennis', 's-football'],
  statistics: const ProfileStatistics(
    totalGamesPlayed: 180,
    totalHoursPlayed: 54,
    averageRating: 4.9,
  ),
  lastSeen: DateTime.now(),
);

const List<Sport> _sports = [
  Sport(id: 's-padel', nameEn: 'Padel', sportKey: 'padel', emoji: '🎾'),
  Sport(id: 's-tennis', nameEn: 'Tennis', sportKey: 'tennis', emoji: '🎾'),
  Sport(id: 's-football', nameEn: 'Football', sportKey: 'football'),
];

Widget _app(Widget home, Locale locale, List<Override> overrides) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (context, child) => DabblerToastProvider(
        child: RepaintBoundary(key: _key, child: child),
      ),
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: DabblerDesignSystemTheme.withFonts(
        DabblerDesignSystemTheme.withTokens(renderThemeBase()),
        locale: locale,
      ),
      home: home,
    ),
  );
}

void Function(FlutterErrorDetails)? _origOnError;

/// The DS event card paints a sport's background PNG from
/// `assets/images/sports/<key>-main-background.png`; the DS ships none and the
/// app declares none (DS gap, reported). Only that one known report is ignored
/// here; everything else still fails.
void _ignoreMissingSportArt() {
  _origOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.exception.toString().contains('-main-background.png')) return;
    _origOnError?.call(details);
  };
  addTearDown(() => FlutterError.onError = _origOnError);
}

Future<void> _pumpUser(
  WidgetTester tester,
  Locale locale, {
  bool following = false,
  bool blocked = false,
  bool error = false,
}) async {
  tester.view.physicalSize = const Size(393, 852);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    _app(const UserProfileScreen(userId: 'u-aisha'), locale, [
      // KAN-688: the visitor screen reads screen-scoped providers keyed by
      // route identity, never the signed-in user's own controllers.
      visitedProfileControllerProvider.overrideWith(
        (ref, key) => _FakeProfile(
          error
              ? const ProfileState(errorMessage: 'Profile not available')
              : ProfileState(profile: _aisha()),
        ),
      ),
      visitedSportsProfileControllerProvider.overrideWith(
        (ref, key) => _FakeSports(),
      ),
      currentUserProvider.overrideWithValue(null),
      myProfileIdProvider.overrideWith((ref) async => 'p-me'),
      sportsProvider.overrideWith((ref) async => _sports),
      sportProfileHeaderProvider.overrideWith((ref, key) async => null),
      visitedFollowingCountProvider.overrideWith((ref, id) async => 312),
      visitedFollowersCountProvider.overrideWith((ref, id) async => 1100),
      visitedPostsCountProvider.overrideWith((ref, id) async => 0),
      isFollowingProvider.overrideWith((ref, key) async => following),
      isBlockedProvider.overrideWith((ref, key) async => blocked),
      isUserBlockedProvider.overrideWith((ref, id) async => blocked),
      userPostsProvider.overrideWith((ref, key) async => []),
      userCommentedPostsProvider.overrideWith((ref, key) async => []),
      userLikedPostsProvider.overrideWith((ref, key) async => []),
      userRepostedPostsProvider.overrideWith((ref, key) async => []),
    ]),
  );
  await _settle(tester);
}

const SportProfileRouteArgs _args = SportProfileRouteArgs(
  profileId: 'p-aisha',
  userId: 'u-aisha',
  displayName: 'Aisha Khan',
  personaType: 'player',
  sportId: 's-padel',
  sportKey: 'padel',
  sportName: 'Padel',
);

const List<MatchPlayer> _four = [
  MatchPlayer(userId: 'u-aisha', name: 'Aisha Khan'),
  MatchPlayer(userId: 'u2', name: 'Rami Haddad'),
  MatchPlayer(userId: 'u3', name: 'Leo Fernandes'),
  MatchPlayer(userId: 'u4', name: 'Moataz Mustapha'),
];

SportMatch _match(String id, List<MatchPlayer> players, [MatchScore? score]) =>
    SportMatch(
      game: TrackedGame(
        id: id,
        eventId: 'e-$id',
        startAt: DateTime(2026, 9, 14, 19),
        endAt: DateTime(2026, 9, 14, 20),
        venueName: 'Reform Padel',
      ),
      players: players,
      score: score,
    );

SportTracker _tracker() => SportTracker(
  past: 80,
  completed: 72,
  minutes: 4320,
  recent: [
    _match('m1', _four.sublist(0, 2), const MatchScore(own: 6, other: 3)),
    _match('m2', _four.sublist(0, 2), const MatchScore(own: 4, other: 6)),
    _match('m3', _four),
  ],
);

Future<void> _pumpSport(
  WidgetTester tester,
  Locale locale, {
  bool empty = false,
  SportProfileRouteArgs args = _args,
  SportTracker Function()? load,
  double xp = 1650,
  double ratingTotal = 46,
  int ratingCount = 10,
}) async {
  final tracker =
      load ?? () => empty ? SportTracker.fromGames(const []) : _tracker();
  tester.view.physicalSize = const Size(393, 852);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  _ignoreMissingSportArt();
  final games = <PastGame>[
    PastGame(
      id: 'g1',
      title: 'Padel doubles',
      sport: 'padel',
      scheduledDate: DateTime(2026, 10, 21),
      startTime: '20:30',
      endTime: '21:30',
      currentPlayers: 3,
      maxPlayers: 4,
      venueName: 'Reform Padel Club',
    ),
  ];
  final past = <PastGame>[
    PastGame(
      id: 'g0',
      title: 'Sunday ladder',
      sport: 'padel',
      scheduledDate: DateTime(2026, 9, 14),
      startTime: '07:00',
      endTime: '08:00',
      currentPlayers: 4,
      maxPlayers: 4,
    ),
  ];
  await tester.pumpWidget(
    _app(SportProfileScreen(args: args), locale, [
      sportProfileCoreProvider.overrideWith(
        (ref, a) async => SportProfileCoreData(
          playerProfile: empty
              ? null
              : SportProfile(
                  profileId: 'profile-1',
                  sportKey: 'padel',
                  overallLevel: 1.0,
                  xpTotal: xp,
                  ratingTotal: ratingTotal,
                  ratingCount: ratingCount,
                ),
          playerTier: empty
              ? null
              : const SportProfileTier(id: 'tier-1', key: 'challenger'),
          tierNumber: empty ? null : 2,
        ),
      ),
      sportTrackerProvider.overrideWith((ref, a) async => tracker()),
      sportAchievementsProvider.overrideWith(
        (ref, a) async => SportAchievementsData(
          badges: empty
              ? const []
              : const [
                  SportProfileBadge(
                    id: 'b1',
                    key: 'streak',
                    name: '5-win streak',
                  ),
                  SportProfileBadge(id: 'b2', key: 'regular', name: 'Regular'),
                ],
          recentEvents: empty
              ? const []
              : [
                  SportProfileEvent(
                    id: 'e1',
                    profileId: 'p-aisha',
                    sportKey: 'padel',
                    eventType: 'level_up',
                    eventData: const {'level': 4},
                    createdAt: DateTime(2026, 9, 1),
                  ),
                ],
        ),
      ),
      sportActivityProvider.overrideWith((ref, a) async => []),
      sportGameHistoryProvider.overrideWith(
        (ref, a) async => (
          upcoming: empty ? <PastGame>[] : games,
          past: empty ? <PastGame>[] : past,
        ),
      ),
    ]),
  );
  await _settle(tester);
}

String _fakeSession(String userId) {
  String b64(Map<String, dynamic> m) =>
      base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
  final int exp =
      DateTime.now().add(const Duration(days: 30)).millisecondsSinceEpoch ~/
      1000;
  final String jwt =
      '${b64({'alg': 'HS256', 'typ': 'JWT'})}.${b64({'sub': userId, 'exp': exp, 'aud': 'authenticated', 'role': 'authenticated'})}.sig';
  return jsonEncode({
    'access_token': jwt,
    'token_type': 'bearer',
    'expires_in': 2592000,
    'expires_at': exp,
    'refresh_token': 'r',
    'user': {
      'id': userId,
      'aud': 'authenticated',
      'app_metadata': <String, dynamic>{},
      'user_metadata': <String, dynamic>{},
      'created_at': '2024-01-01T00:00:00Z',
    },
  });
}

void main() {
  setUpAll(() async {
    await initHomeTestSupabase();
    await loadRenderFonts();
  });

  for (final Locale locale in const <Locale>[Locale('en'), Locale('ar')]) {
    final String dir = locale.languageCode == 'ar' ? 'rtl' : 'ltr';

    testWidgets("another user's profile renders — $dir", (tester) async {
      await _pumpUser(tester, locale);
      expect(tester.takeException(), isNull);
      expect(find.byType(DabblerStatGrid), findsOneWidget);
      expect(find.byType(DabblerTabs), findsOneWidget);
      expect(find.byType(DabblerButton), findsWidgets);
      await _shoot(tester, 'user-profile-$dir');

      await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
      await _settle(tester);
      expect(tester.takeException(), isNull);
      await _shoot(tester, 'user-profile-scrolled-$dir');
    });

    testWidgets('follow states render — $dir', (tester) async {
      await _pumpUser(tester, locale, following: true);
      expect(tester.takeException(), isNull);
      await _shoot(tester, 'user-profile-friend-states-$dir');

      await _pumpUser(tester, locale, blocked: true);
      expect(tester.takeException(), isNull);
      await _shoot(tester, 'user-profile-blocked-$dir');
    });

    testWidgets('more menu and block dialog render — $dir', (tester) async {
      await _pumpUser(tester, locale);
      await tester.tap(find.bySemanticsLabel('More'));
      await _settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.byType(DabblerSheet), findsOneWidget);
      await _shoot(tester, 'user-profile-menu-$dir');
    });

    testWidgets('unavailable profile renders — $dir', (tester) async {
      await _pumpUser(tester, locale, error: true);
      expect(tester.takeException(), isNull);
      expect(find.byType(DabblerEmptyState), findsOneWidget);
      await _shoot(tester, 'user-profile-unavailable-$dir');
    });

    testWidgets('sport profile tracker renders — $dir', (tester) async {
      await _pumpSport(tester, locale);
      expect(tester.takeException(), isNull);
      final l = lookupAppLocalizations(locale);
      // The frame's cards, each figure from its own source.
      expect(find.text('4,320'), findsOneWidget);
      expect(find.text(l.sport_trk_across(72)), findsOneWidget);
      expect(find.text('92%'), findsOneWidget);
      expect(find.text('1,650'), findsOneWidget);
      expect(find.text('72'), findsOneWidget);
      expect(find.text('90%'), findsOneWidget);
      expect(find.text('CHALLENGER'), findsOneWidget);
      expect(find.byType(DabblerMatchCard), findsWidgets);
      expect(find.text(l.sport_trk_won), findsOneWidget);
      expect(find.text('6–3'), findsOneWidget);
      // A visitor has nothing behind "more".
      expect(find.bySemanticsLabel(l.meetups_more), findsNothing);
      await _shoot(tester, 'sport-profile-$dir');

      await tester.tap(
        find.text(lookupAppLocalizations(locale).notif_chip_achievements),
      );
      await _settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('5-win streak'), findsOneWidget);
      await _shoot(tester, 'sport-profile-achievements-$dir');

      await tester.tap(
        find.text(locale.languageCode == 'ar' ? 'السجل' : 'History'),
      );
      await _settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.byType(DabblerProfileRow), findsNWidgets(2));
      await _shoot(tester, 'sport-profile-history-$dir');
    });

    testWidgets('sport profile empty renders — $dir', (tester) async {
      await _pumpSport(tester, locale, empty: true);
      expect(tester.takeException(), isNull);
      final l = lookupAppLocalizations(locale);
      expect(find.text(l.sport_trk_no_games), findsOneWidget);
      // Nothing unknown is drawn, as a zero or otherwise.
      expect(find.byType(DabblerMinutesPlayedCard), findsNothing);
      expect(find.byType(DabblerEfficiencyCard), findsNothing);
      expect(find.byType(DabblerGameStatsCard), findsNothing);
      expect(find.byType(DabblerCompletedMatchesCard), findsNothing);
      expect(find.byType(DabblerTierPill), findsNothing);
      expect(find.text('0'), findsNothing);
      await _shoot(tester, 'sport-profile-empty-$dir');

      await tester.tap(
        find.text(lookupAppLocalizations(locale).notif_chip_achievements),
      );
      await _settle(tester);
      expect(find.text(l.sport_trk_no_achievements), findsOneWidget);

      await tester.tap(
        find.text(locale.languageCode == 'ar' ? 'السجل' : 'History'),
      );
      await _settle(tester);
      expect(find.text(l.sport_trk_no_games), findsOneWidget);
      await _shoot(tester, 'sport-profile-empty-history-$dir');
    });
  }

  testWidgets('unrated, no points: those cards are left out', (tester) async {
    await _pumpSport(
      tester,
      const Locale('en'),
      xp: 0,
      ratingTotal: 0,
      ratingCount: 0,
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(DabblerMinutesPlayedCard), findsOneWidget);
    expect(find.byType(DabblerEfficiencyCard), findsNothing);
    expect(find.byType(DabblerGameStatsCard), findsNothing);
    expect(find.byType(DabblerCompletedMatchesCard), findsOneWidget);
  });

  testWidgets('sides unknown: one group, no VS, no outcome', (tester) async {
    await _pumpSport(
      tester,
      const Locale('en'),
      load: () => SportTracker(
        past: 1,
        completed: 1,
        minutes: 60,
        recent: [_match('m', _four)],
      ),
    );
    expect(find.text('across 1 booked game'), findsOneWidget);
    expect(find.text('Aisha / Rami / Leo / Moataz'), findsOneWidget);
    expect(find.text('VS'), findsNothing);
    expect(find.text('Won'), findsNothing);
  });

  testWidgets('a failed read says so and retries, never zeros', (tester) async {
    var calls = 0;
    await _pumpSport(
      tester,
      const Locale('en'),
      load: () => ++calls == 1 ? throw StateError('offline') : _tracker(),
    );
    expect(find.text("Couldn't load this sport profile."), findsOneWidget);
    expect(find.byType(DabblerMinutesPlayedCard), findsNothing);
    await tester.tap(find.text('Retry'));
    await _settle(tester);
    expect(find.text('4,320'), findsOneWidget);
  });

  testWidgets('scrolling shows the bar title over its hairline', (
    tester,
  ) async {
    await _pumpSport(tester, const Locale('en'));
    // A short phone, so the page has somewhere to scroll.
    tester.view.physicalSize = const Size(393, 600);
    await _settle(tester);
    DabblerNavigationTopBar bar() =>
        tester.widget(find.byType(DabblerNavigationTopBar));
    expect(bar().border, isFalse);
    await tester.drag(find.byType(DabblerSportTitle), const Offset(0, -100));
    await _settle(tester);
    expect(bar().border, isTrue);
  });

  testWidgets('See all and the points arrow open History', (tester) async {
    await _pumpSport(tester, const Locale('en'));
    await tester.tap(find.bySemanticsLabel('Open match history'));
    await _settle(tester);
    expect(find.byType(DabblerProfileRow), findsNWidgets(2));
    await tester.tap(find.text('Tracker'));
    await _settle(tester);
    await tester.ensureVisible(find.text('See all'));
    await tester.tap(find.text('See all'));
    await _settle(tester);
    expect(find.byType(DabblerProfileRow), findsNWidgets(2));
  });

  // Last: it signs a fake session in, which would make every later sport
  // profile an own profile.
  for (final Locale locale in const <Locale>[Locale('en'), Locale('ar')]) {
    final String dir = locale.languageCode == 'ar' ? 'rtl' : 'ltr';
    testWidgets('own sport profile opens preferences — $dir', (tester) async {
      await tester.runAsync(
        () => Supabase.instance.client.auth.recoverSession(
          _fakeSession('u-aisha'),
        ),
      );
      expect(Supabase.instance.client.auth.currentUser?.id, 'u-aisha');
      await _pumpSport(
        tester,
        locale,
        args: const SportProfileRouteArgs(
          profileId: 'p-aisha',
          userId: 'u-aisha',
          displayName: 'Aisha Khan',
          personaType: 'player',
          sportId: 's-football',
          sportKey: 'football',
          sportName: 'Football',
        ),
      );
      expect(tester.takeException(), isNull);
      final l = lookupAppLocalizations(locale);
      expect(find.text(l.sport_trk_preferences), findsNothing);
      await tester.tap(find.bySemanticsLabel(l.meetups_more));
      await _settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.text(l.sport_trk_preferences), findsOneWidget);
      expect(find.text(l.sports_prefs_level_advanced), findsOneWidget);
      expect(find.text(l.sports_pos_goalkeeper), findsOneWidget);
      await _shoot(tester, 'sport-profile-own-$dir');
      await tester.runAsync(() async {
        try {
          await Supabase.instance.client.auth.signOut(
            scope: SignOutScope.local,
          );
        } catch (_) {}
      });
    });
  }
}
