// KAN-1136: where the router's own redirect sends each kind of visitor. One
// test per gate of `AppRouter._handleRedirect`, asked directly, with no page
// drawn, so a change to the guard that moves anyone shows here.
import 'dart:convert';
import 'dart:io';

import 'package:dabbler/app/app_router.dart';
import 'package:dabbler/app/profile_existence_cache.dart';
import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/core/services/auth_service.dart';
import 'package:dabbler/features/auth_onboarding/domain/models/onboarding_state.dart';
import 'package:dabbler/features/auth_onboarding/presentation/controllers/onboarding_controller.dart';
import 'package:dabbler/features/auth_onboarding/presentation/providers/auth_providers.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../features/web_layout_4/app_support.dart'
    show answer, initApp, requests;
import '../support/connectivity_overrides.dart';

const String _game = '/sports/games/3f1c2a9e-8b7d-4c6e-9a5f-0d1e2b3c4d5e';

class _Auth extends StateNotifier<SimpleAuthState>
    implements SimpleAuthNotifier {
  _Auth(super.state);
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

class _Onboarding extends StateNotifier<OnboardingState>
    implements OnboardingController {
  _Onboarding(super.state);
  @override
  Future<void> checkResumeState() async {}
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

/// Which users have a profile; every read is counted.
final Set<String> _profiles = <String>{};
int get _checks => requests
    .where(
      (r) => r.contains('/${SupabaseConfig.usersTable}?') && r.contains('user'),
    )
    .length;

Future<void> _signIn(String id) async {
  String b64(Map<String, Object?> m) =>
      base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
  final exp = DateTime(2100).millisecondsSinceEpoch ~/ 1000;
  await Supabase.instance.client.auth.recoverSession(
    jsonEncode({
      'access_token':
          '${b64({'alg': 'none', 'typ': 'JWT'})}.'
          '${b64({'sub': id, 'exp': exp})}.sig',
      'refresh_token': 'r',
      'token_type': 'bearer',
      'expires_in': 3600,
      'expires_at': exp,
      'user': {
        'id': id,
        'aud': 'authenticated',
        'email': '$id@example.com',
        'app_metadata': <String, Object?>{},
        'user_metadata': <String, Object?>{},
        'created_at': '2026-01-01T00:00:00Z',
      },
    }),
  );
}

/// Where the router takes someone in [state] who goes to [to].
Future<String> _go(
  WidgetTester tester,
  String to, {
  SimpleAuthState state = const SimpleAuthState(isAuthenticated: true),
  OnboardingStep step = OnboardingStep.completed,
}) async {
  late BuildContext context;
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        simpleAuthProvider.overrideWith((ref) => _Auth(state)),
        onboardingControllerProvider.overrideWith(
          (ref) => _Onboarding(OnboardingState(step: step)),
        ),
        onlineConnectivity(),
      ],
      child: Builder(
        builder: (c) {
          context = c;
          return const SizedBox();
        },
      ),
    ),
  );
  final config = AppRouter.router.configuration;
  final at = (await tester.runAsync<RouteMatchList>(
    () async => await config.redirect(
      context,
      config.findMatch(to),
      redirectHistory: [],
    ),
  ))!;
  tester.binding.scheduleFrame();
  await tester.pump(const Duration(seconds: 1));
  return at.uri.toString();
}

void main() {
  setUpAll(initApp);

  setUp(() async {
    ProfileExistenceCache.instance.reset();
    routerRefreshNotifier
      ..clearPostLoginWelcome(notify: false)
      ..releaseProfileHold()
      ..consumePendingDeepLink();
    _profiles
      ..clear()
      ..add('u1');
    requests.clear();
    answer = (r) async => r.url.path.endsWith('/${SupabaseConfig.usersTable}')
        ? [
            for (final id in _profiles)
              if (r.url.query.contains(id)) {'id': 'p-$id', 'user_id': id},
          ]
        : null;
    await _signIn('u1');
  });
  tearDown(() => answer = null);

  Future<void> signOut(WidgetTester t) async {
    await t.runAsync(
      () => Supabase.instance.client.auth.signOut(scope: SignOutScope.local),
    );
  }

  const signedOut = SimpleAuthState();
  const guest = SimpleAuthState(isGuest: true);

  testWidgets('signed in with a profile: stays, and is asked about once', (
    t,
  ) async {
    for (final to in [
      RoutePaths.home,
      RoutePaths.venuesTab,
      RoutePaths.play,
      RoutePaths.classes,
    ]) {
      expect(await _go(t, to), to);
    }
    expect(_checks, 1);
  });

  testWidgets('an unknown address goes to the start, then Home', (t) async {
    expect(await _go(t, '/no/such/page'), RoutePaths.home);
    await signOut(t);
    expect(await _go(t, '/no/such/page', state: signedOut), RoutePaths.landing);
  });

  testWidgets('while sign-in is being read nobody moves', (t) async {
    const loading = SimpleAuthState(isLoading: true);
    expect(await _go(t, RoutePaths.play, state: loading), RoutePaths.play);
  });

  for (final (name, state) in [('signed out', signedOut), ('guest', guest)]) {
    testWidgets('$name: only sign-in, terms and privacy open', (t) async {
      await signOut(t);
      for (final to in [RoutePaths.home, RoutePaths.play, '/settings']) {
        expect(await _go(t, to, state: state), RoutePaths.landing);
      }
      for (final to in [
        RoutePaths.emailInput,
        RoutePaths.aboutTerms,
        RoutePaths.aboutPrivacy,
      ]) {
        expect(await _go(t, to, state: state), to);
      }
    });
  }

  testWidgets('a shared link opened signed out is replayed on Home', (t) async {
    await signOut(t);
    expect(await _go(t, _game, state: signedOut), RoutePaths.landing);
    expect(routerRefreshNotifier.pendingDeepLink, _game);
    await _signIn('u1');
    expect(await _go(t, RoutePaths.home), _game);
    expect(routerRefreshNotifier.pendingDeepLink, isNull);
  });

  testWidgets('sign-in checking the profile holds its own page', (t) async {
    routerRefreshNotifier.holdForProfile();
    expect(await _go(t, RoutePaths.enterPassword), RoutePaths.enterPassword);
    routerRefreshNotifier.releaseProfileHold();
    expect(await _go(t, RoutePaths.enterPassword), RoutePaths.home);
  });

  testWidgets('half-finished sign-up: no profile goes back to it', (t) async {
    _profiles.clear();
    expect(await _go(t, RoutePaths.home), RoutePaths.createUserInfo);
    expect(await _go(t, RoutePaths.play), RoutePaths.createUserInfo);
    expect(
      await _go(t, RoutePaths.onboardingPersonaSelection),
      RoutePaths.onboardingPersonaSelection,
    );
    // The profile is created: nothing holds them any more.
    ProfileExistenceCache.instance.markHasProfile('u1');
    expect(await _go(t, RoutePaths.play), RoutePaths.play);
  });

  testWidgets('half-finished sign-up: the step left open is shown', (t) async {
    for (final (step, page) in [
      (OnboardingStep.collectingBasicInfo, RoutePaths.createUserInfo),
      (OnboardingStep.selectingPersona, RoutePaths.onboardingPersonaSelection),
      (
        OnboardingStep.selectingPrimarySport,
        RoutePaths.onboardingInterestsSelection,
      ),
    ]) {
      expect(await _go(t, RoutePaths.play, step: step), page);
      expect(
        await _go(t, RoutePaths.onboardingWelcome, step: step),
        RoutePaths.onboardingWelcome,
      );
    }
  });

  testWidgets('a profile check that fails lets the user on, and asks again', (
    t,
  ) async {
    answer = (r) async => throw const SocketException('Failed host lookup');
    expect(await _go(t, RoutePaths.play), RoutePaths.play);
    final before = _checks;
    expect(await _go(t, RoutePaths.classes), RoutePaths.classes);
    expect(_checks, greaterThan(before));
  });

  testWidgets('a fresh sign-in sees Welcome first', (t) async {
    routerRefreshNotifier.requirePostLoginWelcome();
    expect(await _go(t, RoutePaths.play), RoutePaths.welcome);
    routerRefreshNotifier.clearPostLoginWelcome(notify: false);
    expect(await _go(t, RoutePaths.play), RoutePaths.play);
  });

  testWidgets('email change: its page stays open signed in, sign-in does not', (
    t,
  ) async {
    routerRefreshNotifier.requirePostLoginWelcome();
    expect(
      await _go(t, RoutePaths.emailVerification),
      RoutePaths.emailVerification,
    );
    routerRefreshNotifier.clearPostLoginWelcome(notify: false);
    expect(
      await _go(t, RoutePaths.emailVerification),
      RoutePaths.emailVerification,
    );
    expect(await _go(t, RoutePaths.emailInput), RoutePaths.home);
  });

  testWidgets('deleted account: signed out, and never remembered', (t) async {
    expect(await _go(t, RoutePaths.play), RoutePaths.play);
    // Account deletion ends in AuthService.signOut.
    _profiles.clear();
    await t.runAsync(AuthService().signOut);
    expect(await _go(t, RoutePaths.play, state: signedOut), RoutePaths.landing);
    await _signIn('u1');
    expect(await _go(t, RoutePaths.play), RoutePaths.createUserInfo);
  });

  testWidgets('another user signing in is asked about for themselves', (
    t,
  ) async {
    expect(await _go(t, RoutePaths.play), RoutePaths.play);
    await signOut(t);
    expect(await _go(t, RoutePaths.play, state: signedOut), RoutePaths.landing);
    await _signIn('u2');
    expect(await _go(t, RoutePaths.play), RoutePaths.createUserInfo);
    await _signIn('u1');
    expect(await _go(t, RoutePaths.play), RoutePaths.play);
  });
}
