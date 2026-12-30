// A screen opened straight from a notification (a cold start: the only route)
// goes back to its tab; one pushed on top of a screen pops as before.

import 'package:dabbler/core/navigation/back_or_tab.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

Widget _screen(String label) => Builder(
  builder: (context) => BackOrTabScope(
    child: Scaffold(
      body: TextButton(
        key: const ValueKey('back'),
        onPressed: () => backOrTab(context),
        child: Text(label),
      ),
    ),
  ),
);

GoRouter _router(String initial) => GoRouter(
  initialLocation: initial,
  routes: [
    GoRoute(path: RoutePaths.home, builder: (_, __) => const Text('HOME')),
    GoRoute(path: RoutePaths.play, builder: (_, __) => const Text('PLAY')),
    GoRoute(path: '/sports/games/:id', builder: (_, __) => _screen('game')),
    GoRoute(path: '/meetups/:id', builder: (_, __) => _screen('meetup')),
    GoRoute(path: '/check-in/:id', builder: (_, __) => _screen('check-in')),
    GoRoute(
      path: RoutePaths.classes,
      builder: (_, __) => const Text('CLASSES'),
    ),
    GoRoute(
      path: RoutePaths.profile,
      builder: (_, __) => const Text('PROFILE'),
    ),
    GoRoute(path: '/classes/:id', builder: (_, __) => _screen('class')),
    GoRoute(path: '/classes/:id/manage', builder: (_, __) => _screen('cm')),
    GoRoute(path: '/courses/:id', builder: (_, __) => _screen('course')),
    GoRoute(path: '/courses/:id/manage', builder: (_, __) => _screen('crm')),
    GoRoute(path: RoutePaths.myClasses, builder: (_, __) => _screen('mine')),
  ],
);

void main() {
  test('fallback tab per route', () {
    expect(fallbackTabFor('/sports/games/g1'), RoutePaths.play);
    expect(fallbackTabFor('/game/g1'), RoutePaths.play);
    expect(fallbackTabFor('/meetups/m1'), RoutePaths.play);
    expect(fallbackTabFor('/check-in/e1'), RoutePaths.home);
    expect(fallbackTabFor('/attendance/e1'), RoutePaths.home);
    expect(fallbackTabFor('/security/review/new_sign_in'), RoutePaths.home);
    expect(fallbackTabFor('/classes/c1'), RoutePaths.classes);
    expect(fallbackTabFor('/classes/c1/manage'), RoutePaths.classes);
    expect(fallbackTabFor('/courses/k1'), RoutePaths.classes);
    expect(fallbackTabFor('/courses/k1/manage'), RoutePaths.classes);
    expect(fallbackTabFor(RoutePaths.myClasses), RoutePaths.profile);
    expect(fallbackTabFor(RoutePaths.classes), RoutePaths.home);
    expect(fallbackTabFor('/profile/edit'), RoutePaths.profile);
    expect(fallbackTabFor('/profile'), RoutePaths.home);
    expect(fallbackTabFor('/settings/theme'), '/settings');
    expect(fallbackTabFor('/sports/venues/v1'), RoutePaths.venuesTab);
    expect(fallbackTabFor('/venue-submissions/s1'), '/venue-submissions');
    expect(fallbackTabFor('/squads/create'), '/squads');
    expect(fallbackTabFor('/squads/s1/invite'), '/squads/s1');
    expect(fallbackTabFor('/create-user-info'), RoutePaths.authWelcome);
  });

  for (final (path, tab) in [
    ('/sports/games/g1', 'PLAY'),
    ('/meetups/m1', 'PLAY'),
    ('/check-in/e1', 'HOME'),
    ('/classes/c1', 'CLASSES'),
    ('/classes/c1/manage', 'CLASSES'),
    ('/courses/k1', 'CLASSES'),
    ('/courses/k1/manage', 'CLASSES'),
    (RoutePaths.myClasses, 'PROFILE'),
  ]) {
    testWidgets('cold start on $path: app-bar back lands on $tab', (t) async {
      await t.pumpWidget(MaterialApp.router(routerConfig: _router(path)));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('back')));
      await t.pumpAndSettle();
      expect(find.text(tab), findsOneWidget);
    });

    testWidgets('cold start on $path: system back lands on $tab', (t) async {
      await t.pumpWidget(MaterialApp.router(routerConfig: _router(path)));
      await t.pumpAndSettle();
      final handled = await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(handled, isTrue);
      expect(find.text(tab), findsOneWidget);
    });
  }

  testWidgets('pushed on top of home, back pops to home', (t) async {
    final router = _router(RoutePaths.home);
    await t.pumpWidget(MaterialApp.router(routerConfig: router));
    await t.pumpAndSettle();
    router.push('/sports/games/g1');
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('back')));
    await t.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
    expect(find.text('GAMES'), findsNothing);
  });

  testWidgets('cold start: a screen pushed over it leaves its state, and '
      'system back still lands on its tab', (t) async {
    final router = GoRouter(
      initialLocation: '/classes/history',
      routes: [
        GoRoute(
          path: RoutePaths.classes,
          builder: (_, __) => const Text('CLASSES'),
        ),
        GoRoute(
          path: '/classes/history',
          builder: (_, __) => const BackOrTabScope(child: _Tapped()),
        ),
        GoRoute(path: '/classes/:id', builder: (_, __) => _screen('class')),
      ],
    );
    await t.pumpWidget(MaterialApp.router(routerConfig: router));
    await t.pumpAndSettle();
    await t.tap(find.text('off'));
    await t.pump();
    router.push('/classes/c1');
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('back')));
    await t.pumpAndSettle();
    expect(find.text('on'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('CLASSES'), findsOneWidget);
  });
}

class _Tapped extends StatefulWidget {
  const _Tapped();

  @override
  State<_Tapped> createState() => _TappedState();
}

class _TappedState extends State<_Tapped> {
  bool _on = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: TextButton(
      onPressed: () => setState(() => _on = true),
      child: Text(_on ? 'on' : 'off'),
    ),
  );
}
