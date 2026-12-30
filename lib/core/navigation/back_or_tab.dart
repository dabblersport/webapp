// A screen a notification or deep link opens can be the only route on the
// stack (a cold start lands straight on it). Back then goes to the tab the
// screen belongs to instead of doing nothing: Play for a game or a
// meetup (KAN-1090), Classes for a class, course or its manage screen, Profile for My
// classes (KAN-1087), home for everything else.

import 'package:dabbler/core/navigation/form_close.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// The tab behind [path] when there is no route to pop back to.
String fallbackTabFor(String path) {
  if (path.startsWith(RoutePaths.gamesTab) ||
      path.startsWith('/game/') ||
      path.startsWith('${RoutePaths.games}/')) {
    return RoutePaths.play;
  }
  if (path.startsWith('${RoutePaths.meetups}/')) return RoutePaths.play;
  if (path.startsWith('${RoutePaths.classes}/') ||
      path.startsWith('/courses/')) {
    return RoutePaths.classes;
  }
  // My classes opens from Profile with `go`, so its URL shows.
  if (path == RoutePaths.myClasses) return RoutePaths.profile;
  return RoutePaths.home;
}

/// Pops when there is a previous route, else goes to [fallbackTabFor] the
/// current location.
void backOrTab(BuildContext context) {
  final router = GoRouter.maybeOf(context);
  if (router == null) {
    Navigator.of(context).maybePop();
    return;
  }
  if (router.canPop()) {
    router.pop();
    return;
  }
  router.go(
    fallbackTabFor(router.routerDelegate.currentConfiguration.uri.path),
  );
}

/// Routes the system back gesture through [backOrTab] when the screen is the
/// only route, so Android back never closes the app from a notification
/// landing.
class BackOrTabScope extends StatelessWidget {
  const BackOrTabScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    // Always the same tree: wrapping only the lone route rebuilt the screen,
    // and lost its state, as soon as another was pushed over it (KAN-1119).
    return PopScope(
      canPop: router == null || router.canPop(),
      onPopInvokedWithResult: (didPop, _) {
        // A form off a phone asks about what was typed first.
        if (!didPop && !FormCloseScope.answers(context)) backOrTab(context);
      },
      child: child,
    );
  }
}
