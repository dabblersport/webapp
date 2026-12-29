// KAN-1105: completing sign-up through the REAL router redirect.
//
// The router remembers "no profile" for 30 s. Leaving the progress screen
// or the welcome inside that window sent the new user back to the birth-date
// step. These tests drive AppRouter.router against a fake server whose
// `profiles` row appears with the RPC. The progress and welcome screens are the
// real ones; every other destination is a stub, so only the routing is under
// test.

import 'dart:async';
import 'dart:convert';

import 'package:dabbler/app/app_router.dart';
import 'package:dabbler/app/profile_existence_cache.dart';
import 'package:dabbler/app/routes/identity_routes.dart';
import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/auth_onboarding/domain/models/onboarding_intention.dart';
import 'package:dabbler/features/auth_onboarding/domain/models/onboarding_state.dart';
import 'package:dabbler/features/auth_onboarding/presentation/controllers/onboarding_controller.dart';
import 'package:dabbler/features/auth_onboarding/presentation/onboarding_scenarios/profile/onboarding_welcome_screen.dart';
import 'package:dabbler/features/auth_onboarding/presentation/providers/auth_providers.dart';
import 'package:dabbler/features/auth_onboarding/presentation/providers/onboarding_data_provider.dart';
import 'package:dabbler/features/auth_onboarding/presentation/providers/selected_country_provider.dart';
import 'package:dabbler/features/auth_onboarding/presentation/services/onboarding_completion_path.dart';
import 'package:dabbler/features/location/location_intro/location_intro.dart';
import 'package:dabbler/features/social/providers/post_providers.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../features/profile/settings_test_overrides.dart' show signInFakeUser;
import '../support/render_mode.dart';

const _profileId = '11111111-2222-3333-4444-555555555555';
const _sharedGame = '/sports/games/3f1c2a9e-8b7d-4c6e-9a5f-0d1e2b3c4d5e';

/// The server: no profile until an onboarding RPC runs.
bool _created = false;

/// The saved profile the welcome reads.
String _persona = 'partner';
String _intention = 'host_games';

/// Set to hold the next existence query (it answers for the moment it was
/// asked, as a database would).
Completer<void>? _holdExistence;

/// Set to hold the onboarding RPC before it creates the profile.
Completer<void>? _holdRpc;

Future<http.Response> _serve(http.Request r) async {
  http.Response json(Object? body) => http.Response(
    jsonEncode(body),
    200,
    headers: {'content-type': 'application/json'},
    request: r,
  );
  final path = r.url.path;
  if (path.endsWith('/rpc/${SupabaseConfig.rpcOnboardProfileFn}') ||
      path.endsWith('/rpc/rpc_onboard_unified_profile')) {
    await _holdRpc?.future;
    _created = true;
    return json(_profileId);
  }
  if (path.endsWith('/auth/v1/user')) {
    return json({
      'id': 'u1',
      'aud': 'authenticated',
      'app_metadata': <String, Object?>{},
      'user_metadata': <String, Object?>{},
      'created_at': '2026-01-01T00:00:00Z',
    });
  }
  if (path.endsWith('/rest/v1/${SupabaseConfig.usersTable}')) {
    final rows = _created
        ? [
            {
              'id': _profileId,
              'user_id': 'u1',
              'onboard': true,
              'display_name': 'Sam Saved',
              'persona_type': _persona,
              'onboarding_intention': _intention,
            },
          ]
        : <Object>[];
    final hold = _holdExistence;
    if (hold != null && r.url.queryParameters['select'] == 'id') {
      _holdExistence = null;
      await hold.future;
    }
    return json(rows);
  }
  return json(<Object>[]);
}

class _Auth extends StateNotifier<SimpleAuthState>
    implements SimpleAuthNotifier {
  _Auth() : super(const SimpleAuthState(isAuthenticated: true));
  @override
  Future<void> refreshAuthState() async {}
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

class _Location extends StateNotifier<AsyncValue<LocationState>>
    implements SelectedLocationNotifier {
  _Location() : super(const AsyncValue.loading());
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

class _Permission implements LocationPermissionGateway {
  @override
  Future<LocationPermission> check() async => LocationPermission.denied;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// The real RPC writes; the auth metadata and the avatar are not under test.
class _Completion extends AuthServiceCompletionGateway {
  const _Completion();
  @override
  Future<void> syncAuthMetadata({
    required String displayName,
    required String username,
  }) async {}
  @override
  Future<void> ensureAvatar(String profileId) async {}
}

RegistrationOnboardingData _data(OnboardingIntention intention) =>
    RegistrationOnboardingData(
      email: 'a@b.co',
      displayName: 'Sam',
      username: 'sam',
      age: 30,
      gender: 'male',
      intention: intention == OnboardingIntention.hostGames
          ? 'partner'
          : 'contributor',
      onboardingIntention: intention,
      preferredSport: 's1',
      interests: const ['s1'],
    );

String get _at => AppRouter.router.routerDelegate.currentConfiguration.uri.path;

late ProviderContainer _container;

/// Every location the router settled on since the progress screen opened.
final List<String> _visited = [];

/// The real router's delegate, drawing stubs for the heavy destinations.
class _StubPages extends RouterDelegate<RouteMatchList> with ChangeNotifier {
  _StubPages() {
    _real.addListener(_changed);
  }

  final GoRouterDelegate _real = AppRouter.router.routerDelegate;

  void _changed() {
    _visited.add(_at);
    notifyListeners();
  }

  @override
  void dispose() {
    _real.removeListener(_changed);
    super.dispose();
  }

  @override
  RouteMatchList get currentConfiguration => _real.currentConfiguration;

  @override
  Future<void> setNewRoutePath(RouteMatchList configuration) =>
      _real.setNewRoutePath(configuration);

  @override
  Future<bool> popRoute() async => false;

  @override
  Widget build(BuildContext context) {
    return InheritedGoRouter(
      goRouter: AppRouter.router,
      child: switch (_at) {
        RoutePaths.onboardingWelcome => const ProfileOnboardingWelcomeScreen(),
        RoutePaths.welcome => _welcomePage(context),
        final location => Text(location),
      },
    );
  }
}

/// The real welcome route's page for the current location.
Widget _welcomePage(BuildContext context) {
  final config = AppRouter.router.routerDelegate.currentConfiguration;
  final page = (welcomeRoute as GoRoute).pageBuilder!(
    context,
    AppRouter.router.configuration.buildTopLevelGoRouterState(config),
  );
  return (page as CustomTransitionPage<Object?>).child;
}

Object? get _extra =>
    AppRouter.router.routerDelegate.currentConfiguration.extra;

/// Every line the welcome has shown, so a wrong one cannot flash unseen.
final Set<String> _shown = {};

Future<void> _settle(WidgetTester tester, [int turns = 12]) async {
  for (var i = 0; i < turns; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    if (_at == RoutePaths.welcome) {
      _shown.addAll(
        tester.widgetList<Text>(find.byType(Text)).map((t) => t.data ?? ''),
      );
    }
  }
}

const _hostTitle = 'You’re ready to host and coach.';
const _hostCta = 'Host your first game or class';
const _titles = {
  OnboardingIntention.connectPlay: 'Your sports circle starts here.',
  OnboardingIntention.playOrganise: 'You’re in. Let’s play.',
  OnboardingIntention.organise: 'Time to bring the game together.',
  OnboardingIntention.hostGames: _hostTitle,
};

/// Signed in without a profile: Home is refused, which leaves "no profile"
/// remembered; then the progress screen opens with [data].
Future<void> _signUp(
  WidgetTester tester,
  RegistrationOnboardingData data,
) async {
  await _open(tester);
  // The sign-in event asks for a welcome (auth_providers).
  routerRefreshNotifier.requirePostLoginWelcome();
  AppRouter.router.go(RoutePaths.home);
  await _settle(tester);
  expect(_at, RoutePaths.createUserInfo, reason: 'no profile yet');

  _container.read(onboardingDataProvider.notifier).loadFromMap(data.toMap());
  _visited.clear();
  _shown.clear();
  AppRouter.router.go(RoutePaths.onboardingWelcome);
}

/// The app, signed in, on the real router.
Future<void> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(402, 874);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  _container = ProviderContainer(
    overrides: [
      simpleAuthProvider.overrideWith((ref) => _Auth()),
      isAuthenticatedProvider.overrideWithValue(true),
      onboardingCompletionGatewayProvider.overrideWithValue(
        const _Completion(),
      ),
      selectedLocationProvider.overrideWith((ref) => _Location()),
      sportsForSelectedCountryProvider.overrideWith(
        (ref) async => const <Sport>[],
      ),
      locationPermissionGatewayProvider.overrideWithValue(_Permission()),
      locationIntroUserIdProvider.overrideWithValue('u1'),
    ],
  );
  addTearDown(_container.dispose);
  final pages = _StubPages();
  addTearDown(pages.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: _container,
      child: MaterialApp.router(
        routeInformationProvider: AppRouter.router.routeInformationProvider,
        routeInformationParser: AppRouter.router.routeInformationParser,
        routerDelegate: pages,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: DabblerDesignSystemTheme.withFonts(
          DabblerDesignSystemTheme.withTokens(renderThemeBase()),
          locale: const Locale('en'),
        ),
        builder: (context, child) => DabblerToastProvider(child: child!),
      ),
    ),
  );
}

/// Taps the welcome's button the moment the welcome is up.
Future<void> _tapWelcomeAtOnce(WidgetTester tester) async {
  for (var i = 0; i < 40 && _at != RoutePaths.welcome; i++) {
    await _settle(tester, 1);
  }
  expect(_at, RoutePaths.welcome);
  await tester.pump();
  await tester.tap(find.byType(DabblerButton).first);
}

Future<void> _finish(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://test.supabase.co',
      anonKey: 'test-anon-key',
      httpClient: MockClient(_serve),
      authOptions: const FlutterAuthClientOptions(
        localStorage: EmptyLocalStorage(),
        autoRefreshToken: false,
      ),
    );
    await signInFakeUser();
    await loadRenderFonts();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/connectivity_status'),
          (_) async => null,
        );
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    _created = false;
    _holdExistence = null;
    _holdRpc = null;
    _persona = 'partner';
    _intention = 'host_games';
    _visited.clear();
    _shown.clear();
    ProfileExistenceCache.instance.reset();
    routerRefreshNotifier
      ..clearPostLoginWelcome(notify: false)
      ..consumePendingDeepLink();
  });

  void neverBackInSignUp() {
    expect(_visited, isNot(contains(RoutePaths.createUserInfo)));
    expect(routerRefreshNotifier.needsPostLoginWelcome, isFalse);
  }

  testWidgets('a new partner: welcome, one quick tap, Home, and stays', (
    tester,
  ) async {
    await _signUp(tester, _data(OnboardingIntention.hostGames));
    await _tapWelcomeAtOnce(tester);
    await _settle(tester);
    expect(_at, RoutePaths.home);
    routerRefreshNotifier.notifyAuthStateChanged();
    await _settle(tester);
    expect(_at, RoutePaths.home);
    expect(_visited, isNot(contains(RoutePaths.locationIntro)));
    neverBackInSignUp();
    await _finish(tester);
  });

  testWidgets('a partner on the legacy path: welcome, then Home', (
    tester,
  ) async {
    await _signUp(
      tester,
      RegistrationOnboardingData(
        email: 'a@b.co',
        displayName: 'Sam',
        username: 'sam',
        age: 30,
        intention: 'host',
        preferredSport: 's1',
      ),
    );
    await _tapWelcomeAtOnce(tester);
    await _settle(tester);
    expect(_at, RoutePaths.home);
    neverBackInSignUp();
    await _finish(tester);
  });

  testWidgets('a new contributor: welcome, location introduction, Home', (
    tester,
  ) async {
    await _signUp(tester, _data(OnboardingIntention.connectPlay));
    await _tapWelcomeAtOnce(tester);
    await _settle(tester);
    expect(_at, RoutePaths.locationIntro);
    AppRouter.router.go(RoutePaths.home);
    await _settle(tester);
    expect(_at, RoutePaths.home);
    neverBackInSignUp();
    await _finish(tester);
  });

  testWidgets('a pending shared link wins for a new partner', (tester) async {
    routerRefreshNotifier.setPendingDeepLink(_sharedGame);
    await _signUp(tester, _data(OnboardingIntention.hostGames));
    await _settle(tester, 20);
    expect(_at, _sharedGame);
    neverBackInSignUp();
    await _finish(tester);
  });

  testWidgets('a "no profile" still in flight does not undo the sign-up', (
    tester,
  ) async {
    await _signUp(tester, _data(OnboardingIntention.hostGames));
    // Asked again before the RPC, answered only after the profile exists.
    final rpc = _holdRpc = Completer<void>();
    await _settle(tester);
    expect(_at, RoutePaths.onboardingWelcome);
    ProfileExistenceCache.instance.reset();
    final hold = _holdExistence = Completer<void>();
    routerRefreshNotifier.notifyAuthStateChanged();
    await _settle(tester, 4);
    rpc.complete();
    await _tapWelcomeAtOnce(tester);
    expect(_holdExistence, isNull, reason: 'the query is in flight');
    expect(_created, isTrue);
    hold.complete();
    await _settle(tester);
    routerRefreshNotifier.notifyAuthStateChanged();
    await _settle(tester);
    expect(_at, RoutePaths.home);
    neverBackInSignUp();
    await _finish(tester);
  });

  testWidgets('a stale "collecting basic info" step does not send a new '
      'partner back', (tester) async {
    await _signUp(tester, _data(OnboardingIntention.hostGames));
    // Resolved from zero profiles while the existence check was failing.
    await tester.runAsync(
      () => _container
          .read(onboardingControllerProvider.notifier)
          .checkResumeState(),
    );
    expect(
      _container.read(onboardingControllerProvider).step,
      OnboardingStep.collectingBasicInfo,
    );
    await _tapWelcomeAtOnce(tester);
    await _settle(tester);
    expect(_at, RoutePaths.home);
    neverBackInSignUp();
    await _finish(tester);
  });

  // KAN-1105 (reopened): the welcome keeps the sign-up's words when the
  // redirect (Home -> Welcome) is what opens it, which drops the extra.
  for (final intention in OnboardingIntention.values) {
    final partner = intention == OnboardingIntention.hostGames;
    void setSaved() {
      _persona = intention.targetPersona;
      _intention = intention.key;
    }

    void onlyItsOwnWords() {
      expect(_shown, contains(_titles[intention]));
      for (final other in _titles.values) {
        if (other != _titles[intention]) expect(_shown, isNot(contains(other)));
      }
      expect(_shown.any((t) => t.startsWith('Welcome')), isFalse);
      expect(_shown.contains(_hostCta), partner);
    }

    testWidgets('${intention.key}: the extra survives a normal sign-up', (
      tester,
    ) async {
      setSaved();
      await _signUp(tester, _data(intention));
      await _settle(tester, 20);
      expect(_at, RoutePaths.welcome);
      expect((_extra! as Map)['personaType'], intention.targetPersona);
      onlyItsOwnWords();
      await _finish(tester);
    });

    testWidgets('${intention.key}: words kept when the redirect drops the '
        'extra', (tester) async {
      setSaved();
      await _signUp(tester, _data(intention));
      await _settle(tester, 20);
      // The progress screen opened once more: its data is gone, so it leaves
      // for Home, and the redirect returns the user to Welcome.
      AppRouter.router.go(RoutePaths.onboardingWelcome);
      await _settle(tester, 20);
      expect(_at, RoutePaths.welcome);
      expect(_extra, isNull, reason: 'the redirect carries none');
      onlyItsOwnWords();
      await tester.tap(find.byType(DabblerButton).first);
      await _settle(tester);
      expect(_at, partner ? RoutePaths.home : RoutePaths.locationIntro);
      expect(
        routerRefreshNotifier.signUpWelcomeFor('u1'),
        isNull,
        reason: 'the next sign-in is a returning one',
      );
      await _finish(tester);
    });

    testWidgets('${intention.key}: a returning user without extra gets '
        'Welcome Back', (tester) async {
      setSaved();
      _created = true;
      await _open(tester);
      routerRefreshNotifier.requirePostLoginWelcome();
      _shown.clear();
      AppRouter.router.go(RoutePaths.home);
      await _settle(tester, 20);
      expect(_at, RoutePaths.welcome);
      expect(_extra, isNull);
      expect(find.text('Welcome back, Sam'), findsOneWidget);
      expect(
        find.text('Great hosts and coaches keep people playing.'),
        partner ? findsOneWidget : findsNothing,
      );
      for (final title in _titles.values) {
        expect(_shown, isNot(contains(title)));
      }
      await tester.tap(find.byType(DabblerButton).first);
      await _settle(tester);
      // As before: only a new partner skips the location introduction.
      expect(_at, RoutePaths.locationIntro);
      await _finish(tester);
    });
  }

  testWidgets('another account never sees the last sign-up words', (
    tester,
  ) async {
    routerRefreshNotifier.rememberSignUpWelcome('someone-else', {
      'personaType': 'partner',
      'isFirstTime': true,
    });
    expect(routerRefreshNotifier.signUpWelcomeFor('u1'), isNull);
  });
}
