// KAN-1052, KAN-1090: the bottom bar shows Play when the viewer shows games
// (a challenge sport) or meetups (a can-solo sport), and hides it with
// neither; a hidden current branch falls back Home.

import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/home/presentation/screens/main_navigation_screen.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_create_entry.dart';
import 'package:dabbler/features/profile/domain/models/persona_rules.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/social/providers/feed_notifier.dart';
import 'package:dabbler/features/sports/presentation/providers/my_sports_provider.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dabbler/features/sports/presentation/providers/play_tab_provider.dart';

import '../../support/render_mode.dart';
import '../home/home_test_harness.dart' show FakeFeed;
import 'my_sports_provider_test.dart' show catalogue;

/// The nav value the shell sees; null means "still loading" (KAN-1097).
final _nav = StateProvider<MySports?>((ref) => null);

Future<GoRouter> _pump(
  WidgetTester tester,
  MySports? mine, {
  String initial = '/home',
  Map<String, Object> saved = const {},
  bool settle = true,
}) async {
  SharedPreferences.setMockInitialValues(saved);
  tester.view.physicalSize = const Size(393, 852);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  Widget branch(String label) => Center(child: DabblerEmptyState(title: label));
  GoRoute route(String path, String label) =>
      GoRoute(path: path, builder: (_, __) => branch(label));
  final router = GoRouter(
    initialLocation: initial,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (_, __, shell) => MainNavigationScreen(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [route('/home', 'home-branch')]),
          StatefulShellBranch(routes: [route('/community', 'community')]),
          StatefulShellBranch(routes: [route('/venues', 'venues-branch')]),
          StatefulShellBranch(routes: [route(RoutePaths.play, 'play-branch')]),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        initializeProfileDataProvider.overrideWith((ref) async => false),
        meetupActorProfileIdProvider.overrideWithValue(null),
        activePersonaProvider.overrideWithValue(PersonaType.player),
        meetupsEnabledProvider.overrideWithValue(true),
        feedNotifierProvider.overrideWith(
          (ref) => FakeFeed(const FeedLoading()),
        ),
        _nav.overrideWith((ref) => mine),
        mySportsNowProvider.overrideWith(
          (ref) => ref.watch(_nav) ?? MySports.none,
        ),
        mySportsNavProvider.overrideWith((ref) => ref.watch(_nav)),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => DabblerToastProvider(child: child!),
        theme: DabblerDesignSystemTheme.withTokens(renderThemeBase()),
      ),
    ),
  );
  if (!settle) return router;
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  return router;
}

/// A scoped viewer whose only sport is neither a challenge nor a can-solo one.
final MySports _neither = MySports.fromIds(
  const <Sport>[Sport(id: 'x', nameEn: 'Chess')],
  const ['x'],
);

void main() {
  testWidgets('unscoped: Play shows', (tester) async {
    await _pump(tester, MySports.none);
    expect(find.bySemanticsLabel('Play'), findsOneWidget);
    expect(find.bySemanticsLabel('Games'), findsNothing);
    expect(find.bySemanticsLabel('Meetups'), findsNothing);
  });

  testWidgets('challenge sports only: Play shows', (tester) async {
    await _pump(tester, MySports.fromIds(catalogue, const ['fb']));
    expect(find.bySemanticsLabel('Play'), findsOneWidget);
  });

  testWidgets('can-solo sports only: Play shows', (tester) async {
    await _pump(tester, MySports.fromIds(catalogue, const ['gym']));
    expect(find.bySemanticsLabel('Play'), findsOneWidget);
    expect(find.bySemanticsLabel('Venues'), findsOneWidget);
  });

  testWidgets('neither: Play is hidden', (tester) async {
    await _pump(tester, _neither);
    expect(find.bySemanticsLabel('Play'), findsNothing);
    expect(find.bySemanticsLabel('Venues'), findsOneWidget);
  });

  testWidgets('a hidden current branch falls back Home', (tester) async {
    await _pump(tester, _neither, initial: RoutePaths.play);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('home-branch'), findsOneWidget);
  });

  group('KAN-1097: Play does not wait for the data', () {
    testWidgets('first launch, nothing saved: Play on the first frame', (
      tester,
    ) async {
      await _pump(tester, null, settle: false);
      expect(find.bySemanticsLabel('Play'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.bySemanticsLabel('Play'), findsOneWidget);
    });

    testWidgets('on Play while loading: no bounce to Home', (tester) async {
      await _pump(tester, null, initial: RoutePaths.play);
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('play-branch'), findsOneWidget);
      expect(find.text('home-branch'), findsNothing);
    });

    testWidgets('a saved value is used on the next start', (tester) async {
      await _pump(tester, null, saved: {PlayTabVisible.preferenceKey: false});
      expect(find.bySemanticsLabel('Play'), findsNothing);
    });

    testWidgets('loaded data turns the tab off and is saved', (tester) async {
      await _pump(tester, null);
      expect(find.bySemanticsLabel('Play'), findsOneWidget);
      final c = ProviderScope.containerOf(
        tester.element(find.byType(MainNavigationScreen)),
      );
      c.read(_nav.notifier).state = _neither;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.bySemanticsLabel('Play'), findsNothing);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(PlayTabVisible.preferenceKey), isFalse);
    });

    testWidgets('loaded data that shows Play overrides a saved "off"', (
      tester,
    ) async {
      await _pump(tester, null, saved: {PlayTabVisible.preferenceKey: false});
      final c = ProviderScope.containerOf(
        tester.element(find.byType(MainNavigationScreen)),
      );
      c.read(_nav.notifier).state = MySports.fromIds(catalogue, const ['fb']);
      await tester.pump();
      expect(find.bySemanticsLabel('Play'), findsOneWidget);
    });
  });
}
