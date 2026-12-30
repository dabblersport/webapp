/// Shared harness for the Home presentation tests: every data source faked.
library;

import 'package:dabbler/core/providers/locale_provider.dart';
import 'package:dabbler/data/models/active_location.dart';
import 'package:dabbler/data/models/area.dart';
import 'package:dabbler/data/models/games/game.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/games/providers/games_providers.dart';
import 'package:dabbler/features/home/presentation/screens/home_screen.dart';
import 'package:dabbler/features/home/presentation/screens/main_navigation_screen.dart';
import 'package:dabbler/features/location/providers/active_location_provider.dart';
import 'package:dabbler/features/news/providers/news_providers.dart';
import 'package:dabbler/features/notifications/presentation/providers/notifications_providers.dart';
import 'package:dabbler/features/profile/domain/models/persona_rules.dart';
import 'package:dabbler/features/profile/presentation/controllers/profile_controller.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/social/providers/active_feed_notifier.dart';
import 'package:dabbler/features/social/providers/feed_notifier.dart';
import 'package:dabbler/features/social/providers/post_providers.dart';
import 'package:dabbler/features/social/providers/public_activity_providers.dart';
import 'package:dabbler/features/social/providers/tab_feed_notifier.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart'
    show DabblerToastProvider, DabblerPressTracker;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../support/render_mode.dart';
import '../location/manual_location_surfaces_support.dart';

class FakeFeed extends StateNotifier<FeedState> implements FeedNotifier {
  FakeFeed(super.state);
  int loads = 0;
  int loadMores = 0;

  /// What [load] answers; true unless a test makes the refresh fail.
  bool loadSucceeds = true;
  @override
  Future<bool> load() async {
    loads++;
    return loadSucceeds;
  }

  @override
  Future<bool> joinLoad() => load();

  @override
  Future<void> loadMore() async => loadMores++;
  @override
  void clearNewPostsBadge() {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Tab extends StateNotifier<TabFeedState> implements TabFeedNotifier {
  _Tab([TabFeedState state = const TabFeedLoading()]) : super(state);
  @override
  Future<bool> load() async => true;
  @override
  Future<void> loadMore() async {}
  @override
  Future<void> ensureLoaded() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Active extends StateNotifier<ActiveFeedState>
    implements ActiveFeedNotifier {
  _Active(super.state);
  @override
  Future<void> load() async {}
  @override
  Future<void> loadMore() async {}
  @override
  Future<void> ensureLoaded() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Acts extends StateNotifier<PublicActivitiesState>
    implements PublicActivitiesNotifier {
  _Acts() : super(const PublicActivitiesState());
  @override
  Future<void> load() async {}
  @override
  Future<void> loadMore() async {}
  @override
  Future<void> ensureLoaded() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _News extends StateNotifier<NewsTabState> implements NewsTabNotifier {
  _News([NewsTabState state = const NewsTabState(isLoading: true)])
    : super(state);
  @override
  Future<void> load() async {}
  @override
  Future<void> loadMore() async {}
  @override
  Future<void> ensureLoaded() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The app's language provider pinned to the pumped locale, so localized data
/// (news titles) follows the screen's language as it does in the app.
class _FixedLocale extends StateNotifier<Locale> implements LocaleNotifier {
  _FixedLocale(super.state);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Profile extends StateNotifier<ProfileState>
    implements ProfileController {
  _Profile([super.state = const ProfileState()]);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Location extends ActiveLocationNotifier {
  @override
  Future<ActiveLocationState> build() async => ActiveLocationDenied();
}

/// A resolved location, so the header shows an area name rather than the
/// "Set location" fallback.
class _ReadyLocation extends ActiveLocationNotifier {
  _ReadyLocation(this.areaName);
  final String areaName;
  @override
  Future<ActiveLocationState> build() async => ActiveLocationReady(
    ActiveLocation(
      lat: 25.2,
      lng: 55.3,
      area: Area(
        id: 'a1',
        name: areaName,
        district: 'Dubai',
        city: 'Dubai',
        country: 'AE',
        centerLat: 25.2,
        centerLng: 55.3,
      ),
      source: ActiveLocationSource.manual,
    ),
  );
}

/// Initialises Supabase once so [HomeScreen]'s AuthService field can be built.
Future<void> initHomeTestSupabase() async {
  SharedPreferences.setMockInitialValues({});
  await Supabase.initialize(
    url: 'https://test.supabase.co',
    anonKey: 'test-anon-key',
    authOptions: const FlutterAuthClientOptions(
      localStorage: EmptyLocalStorage(),
      autoRefreshToken: false,
    ),
  );
}

/// The root navigator of a shell pumped with `routes`: their
/// `parentNavigatorKey`, as the app's root routes have it.
final GlobalKey<NavigatorState> shellRootKey = GlobalKey<NavigatorState>();

/// Pumps [HomeScreen] under the app's DS-wired theme with every data source
/// faked, so only presentation is exercised. [tabs] fills the shell's other
/// tabs by path; without a '/classes' entry the shell has no fifth branch.
Future<({FakeFeed feed, List<String> pushed})> pumpHome(
  WidgetTester tester, {
  required FeedState feedState,
  ActiveFeedState activeState = const ActiveFeedLoading(),
  Locale locale = const Locale('en'),
  Key? boundaryKey,
  ProfileState profileState = const ProfileState(),
  List<Game> upcoming = const <Game>[],
  bool inShell = false,
  TabFeedState followingState = const TabFeedLoading(),
  TabFeedState nearbyState = const TabFeedLoading(),
  NewsTabState newsState = const NewsTabState(isLoading: true),
  String? locationName,
  double topInset = 0,
  List<Sport> sports = const <Sport>[],
  List<Override> overrides = const <Override>[],
  Brightness? brightness,
  Size size = const Size(393, 852),
  Map<String, Widget> tabs = const <String, Widget>{},
  List<RouteBase> routes = const <RouteBase>[],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.view.padding = FakeViewPadding(top: topInset);
  addTearDown(tester.view.reset);
  final feed = FakeFeed(feedState);
  final pushed = <String>[];
  Widget empty() => const SizedBox.shrink();
  final router = inShell
      ? GoRouter(
          navigatorKey: routes.isEmpty ? null : shellRootKey,
          initialLocation: '/home',
          routes: [
            StatefulShellRoute.indexedStack(
              builder: (_, __, shell) =>
                  MainNavigationScreen(navigationShell: shell),
              branches: [
                StatefulShellBranch(
                  routes: [
                    GoRoute(
                      path: '/home',
                      builder: (_, __) => const HomeScreen(),
                    ),
                  ],
                ),
                StatefulShellBranch(
                  routes: [
                    GoRoute(
                      path: '/community',
                      builder: (_, __) => tabs['/community'] ?? empty(),
                    ),
                  ],
                ),
                StatefulShellBranch(
                  routes: [
                    GoRoute(
                      path: '/venues',
                      builder: (_, __) => tabs['/venues'] ?? empty(),
                    ),
                  ],
                ),
                StatefulShellBranch(
                  routes: [
                    GoRoute(
                      path: '/play',
                      builder: (_, __) => tabs['/play'] ?? empty(),
                    ),
                  ],
                ),
                if (tabs.containsKey('/classes'))
                  StatefulShellBranch(
                    routes: [
                      GoRoute(
                        path: '/classes',
                        builder: (_, __) => tabs['/classes']!,
                      ),
                    ],
                  ),
              ],
            ),
            ...routes,
          ],
        )
      : GoRouter(
          routes: [
            GoRoute(path: '/', builder: (_, __) => const HomeScreen()),
            GoRoute(
              path: '/:rest(.*)',
              builder: (_, s) {
                pushed.add(s.uri.toString());
                return const SizedBox.shrink();
              },
            ),
          ],
        );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        fakeCatalogOverride,
        fakeCountryOverride,
        initializeProfileDataProvider.overrideWith((ref) async => false),
        userUpcomingGamesProvider.overrideWith((ref) async => upcoming),
        feedNotifierProvider.overrideWith((ref) => feed),
        followingFeedProvider.overrideWith((ref) => _Tab(followingState)),
        nearbyFeedProvider.overrideWith((ref) => _Tab(nearbyState)),
        followingActivitiesProvider.overrideWith((ref) => _Acts()),
        activeFeedProvider.overrideWith((ref) => _Active(activeState)),
        newsTabFeedProvider.overrideWith((ref) => _News(newsState)),
        profileControllerProvider.overrideWith((ref) => _Profile(profileState)),
        // Create game / meetup need a persona that may create (the shell's
        // menu); tests of the persona rule override this.
        activePersonaProvider.overrideWithValue(PersonaType.player),
        unreadNotificationCountProvider.overrideWithValue(3),
        activeLocationProvider.overrideWith(
          locationName == null
              ? _Location.new
              : () => _ReadyLocation(locationName),
        ),
        hasLikedProvider.overrideWith((ref, id) async => false),
        hasRepostedProvider.overrideWith((ref, id) async => false),
        myReactionsProvider.overrideWith((ref, id) async => <String>{}),
        myProfileIdProvider.overrideWith((ref) async => 'someone-else'),
        sportsProvider.overrideWith((ref) async => sports),
        vibesProvider.overrideWith((ref) async => []),
        latestCommentProvider.overrideWith((ref, id) async => null),
        localeProvider.overrideWith((ref) => _FixedLocale(locale)),
        ...overrides,
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        builder: (context, child) => DabblerToastProvider(
          child: DabblerPressTracker(
            child: RepaintBoundary(key: boundaryKey, child: child),
          ),
        ),
        routerConfig: router,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: DabblerDesignSystemTheme.withFonts(
          DabblerDesignSystemTheme.withTokens(
            brightness == null
                ? renderThemeBase()
                : ThemeData(brightness: brightness),
          ),
          locale: locale,
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  return (feed: feed, pushed: pushed);
}
