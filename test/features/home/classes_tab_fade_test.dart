// KAN-1093 re-QA 4, D4: the Classes tab (frames 1A) draws the DS fade behind
// the bottom bar, so its list runs out beneath it; the other tabs keep the
// transparent strip (CEO 2026-10-11).

import 'package:dabbler/features/home/presentation/screens/main_navigation_screen.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_create_entry.dart';
import 'package:dabbler/features/profile/domain/models/persona_rules.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/social/providers/feed_notifier.dart';
import 'package:dabbler/features/sports/presentation/providers/my_sports_provider.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'home_test_harness.dart' show FakeFeed;

Future<GoRouter> _pump(WidgetTester tester, Locale locale) async {
  tester.view.physicalSize = const Size(393, 852);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: '/home',
    routes: <RouteBase>[
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => MainNavigationScreen(navigationShell: shell),
        branches: <StatefulShellBranch>[
          for (final p in [
            '/home',
            '/community',
            '/venues',
            '/play',
            '/classes',
          ])
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(path: p, builder: (_, _) => const SizedBox.expand()),
              ],
            ),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        initializeProfileDataProvider.overrideWith((ref) async => false),
        mySportsNavProvider.overrideWithValue(MySports.none),
        meetupActorProfileIdProvider.overrideWithValue(null),
        activePersonaProvider.overrideWithValue(PersonaType.player),
        feedNotifierProvider.overrideWith(
          (ref) => FakeFeed(const FeedLoading()),
        ),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        locale: locale,
        builder: (context, child) => DabblerToastProvider(child: child!),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: DabblerDesignSystemTheme.withTokens(ThemeData.light()),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
  return router;
}

void main() {
  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets('${locale.languageCode}: the fade shows on Classes only', (
      tester,
    ) async {
      final router = await _pump(tester, locale);
      expect(find.byType(DabblerFade), findsNothing);
      router.go('/classes');
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      final fade = find.byType(DabblerFade);
      expect(fade, findsOneWidget);
      // It sits behind the bar, flush with the bottom edge, full width.
      final rect = tester.getRect(fade);
      expect(rect.bottom, 852);
      expect(rect.width, 393);
      expect(
        rect.top,
        lessThanOrEqualTo(
          tester.getRect(find.byType(DabblerNavigationBottomBar)).top,
        ),
      );
    });
  }
}
