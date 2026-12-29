// KAN-1090: the old Games and Meetups list paths open Play; detail paths stay.

import 'package:dabbler/app/routes/home_shell_route.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

GoRouter _router(String initial) => GoRouter(
  initialLocation: initial,
  routes: [
    GoRoute(path: RoutePaths.play, builder: (_, __) => const Text('PLAY')),
    legacyGamesTabRedirectRoute,
    legacyMeetupsTabRedirectRoute,
    GoRoute(
      path: '/sports/games/:gameId',
      builder: (_, s) => Text('GAME ${s.pathParameters['gameId']}'),
    ),
    GoRoute(
      path: '/meetups/:meetupId',
      builder: (_, s) => Text('MEETUP ${s.pathParameters['meetupId']}'),
    ),
  ],
);

void main() {
  for (final (from, want) in [
    (RoutePaths.gamesTab, 'PLAY'),
    (RoutePaths.meetups, 'PLAY'),
    (RoutePaths.gameDetail('g1'), 'GAME g1'),
    (RoutePaths.meetupDetail('m1'), 'MEETUP m1'),
  ]) {
    testWidgets('$from opens $want', (t) async {
      final r = _router(from);
      addTearDown(r.dispose);
      await t.pumpWidget(MaterialApp.router(routerConfig: r));
      await t.pumpAndSettle();
      expect(find.text(want), findsOneWidget);
    });
  }
}
