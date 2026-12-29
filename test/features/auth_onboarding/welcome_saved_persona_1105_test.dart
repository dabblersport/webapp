// KAN-1105: the welcome without a persona on the route reads the saved one.
// While it is unknown, or when the read fails, no persona's words show.
// Renders: `--dart-define=WELCOME_1105_DIR=<dir>` (+ `RENDER_DARK=1`).

import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dabbler/features/auth_onboarding/presentation/providers/auth_providers.dart';
import 'package:dabbler/features/auth_onboarding/presentation/screens/welcome_screen.dart';
import 'package:dabbler/features/location/location_intro/location_intro.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/render_mode.dart';
import '../home/home_test_harness.dart';

const String _dir = String.fromEnvironment('WELCOME_1105_DIR');
const String _mode = String.fromEnvironment('RENDER_DARK') == '1'
    ? 'dark'
    : 'light';

class _Denied implements LocationPermissionGateway {
  @override
  Future<LocationPermission> check() async => LocationPermission.denied;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Map<String, dynamic> _profile(String persona, String intention) => {
  'display_name': 'Coach Pro',
  'username': 'coach_pro2126',
  'persona_type': persona,
  'onboarding_intention': intention,
};

Future<void> _pump(
  WidgetTester tester,
  Future<Map<String, dynamic>?> Function() load, {
  bool first = true,
  String? sport,
  Locale locale = const Locale('en'),
}) async {
  tester.view.physicalSize = const Size(393, 852);
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 50, bottom: 34);
  addTearDown(tester.view.reset);
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, __) => WelcomeScreen(
          displayName: '',
          isFirstTime: first,
          savedProfileLoader: load,
          savedSportLoader: () async => sport,
        ),
      ),
      for (final p in [RoutePaths.home, RoutePaths.locationIntro])
        GoRoute(path: p, builder: (_, __) => Text('AT $p')),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        locationPermissionGatewayProvider.overrideWithValue(_Denied()),
        locationIntroUserIdProvider.overrideWithValue('u1'),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        routerConfig: router,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: DabblerDesignSystemTheme.withFonts(
          DabblerDesignSystemTheme.withTokens(renderThemeBase()),
          locale: locale,
        ),
        builder: (context, child) =>
            RepaintBoundary(key: const Key('shot'), child: child),
      ),
    ),
  );
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pump(const Duration(milliseconds: 60));
  }
}

const _personaLines = [
  'You’re ready to host and coach.',
  'Host your first game or class',
  'You’re in. Let’s play.',
  'Find my first game',
  'Your sports circle starts here.',
  'Time to bring the game together.',
  'Great hosts and coaches keep people playing.',
  'Join a game this week, or start one of your own.',
];

void _noPersonaWords() {
  for (final line in _personaLines) {
    expect(find.text(line), findsNothing, reason: line);
  }
}

void main() {
  setUpAll(() async {
    await initHomeTestSupabase();
    await loadRenderFonts();
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    routerRefreshNotifier.clearPostLoginWelcome(notify: false);
  });

  for (final (intention, title) in const [
    ('connect_play', 'Your sports circle starts here.'),
    ('play_organise', 'You’re in. Let’s play.'),
    ('organise', 'Time to bring the game together.'),
  ]) {
    testWidgets('saved contributor, $intention', (tester) async {
      await _pump(tester, () async => _profile('contributor', intention));
      expect(find.text(title), findsOneWidget);
    });
  }

  testWidgets('slow read: neutral words, then the partner\'s; a tap made '
      'meanwhile opens Home', (tester) async {
    final read = Completer<Map<String, dynamic>?>();
    await _pump(tester, () => read.future);
    _noPersonaWords();
    expect(find.text('Welcome to Dabbler 😉'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await _settle(tester);
    _noPersonaWords();
    read.complete(_profile('partner', 'host_games'));
    await tester.pump();
    await tester.pump();
    await _settle(tester);
    expect(find.text('AT ${RoutePaths.home}'), findsOneWidget);
  });

  testWidgets('a read that never answers does not trap the user', (
    tester,
  ) async {
    await _pump(tester, () => Completer<Map<String, dynamic>?>().future);
    await tester.tap(find.text('Continue'));
    await tester.pump(DabblerMotion.timeoutShort);
    await _settle(tester);
    expect(find.text('AT ${RoutePaths.locationIntro}'), findsOneWidget);
  });

  for (final first in [true, false]) {
    testWidgets('failed read, first=$first: neutral words, working button', (
      tester,
    ) async {
      await _pump(
        tester,
        () async => throw StateError('offline'),
        first: first,
      );
      expect(tester.takeException(), isNull);
      _noPersonaWords();
      expect(
        find.text(first ? 'Welcome to Dabbler 😉' : 'Welcome Back! 👋'),
        findsOneWidget,
      );
      await tester.tap(find.text('Continue'));
      await _settle(tester);
      expect(find.text('AT ${RoutePaths.locationIntro}'), findsOneWidget);
    });
  }

  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets('saved partner, gym, ${locale.languageCode} $_mode', (
      tester,
    ) async {
      await _pump(
        tester,
        () async => _profile('partner', 'host_games'),
        sport: 'gym',
        locale: locale,
      );
      await settleImages(tester);
      final l = await AppLocalizations.delegate.load(locale);
      expect(find.text(l.persona_host_headline), findsOneWidget);
      expect(find.text(l.persona_host_cta), findsOneWidget);
      expect(find.text(l.persona_contributor_headline), findsNothing);
      if (_dir.isNotEmpty) {
        await tester.runAsync(() async {
          final b =
              tester.renderObject(find.byKey(const Key('shot')))
                  as RenderRepaintBoundary;
          final image = await b.toImage(pixelRatio: 2);
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          Directory(_dir).createSync(recursive: true);
          // Not named .png: the test config discards PNG writes.
          File(
            '$_dir/partner-gym-${locale.languageCode}-$_mode.shot',
          ).writeAsBytesSync(png!.buffer.asUint8List());
        });
      }
      await tester.tap(find.text(l.persona_host_cta));
      await _settle(tester);
      expect(find.text('AT ${RoutePaths.home}'), findsOneWidget);
    });
  }
}
