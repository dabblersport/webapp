// A screen a notification or deep link opens can be the only route on the
// stack (a cold start lands straight on it). Back then goes to the tab the
// page it belongs to instead of doing nothing: Play for a game or a meetup
// (KAN-1090), Classes for a class or course, the list or section a page is
// opened from where it has one, home for everything else.

import 'package:dabbler/core/navigation/form_close.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Sign-up steps go back to where signing up starts.
const Set<String> _signUpSteps = <String>{
  RoutePaths.forgotPassword,
  RoutePaths.otpVerification,
  RoutePaths.createUserInfo,
  RoutePaths.intentSelection,
  RoutePaths.interestsSelection,
  RoutePaths.setUsername,
  RoutePaths.onboardingPersonaSelection,
  RoutePaths.onboardingInterestsSelection,
  RoutePaths.onboardingPrimarySport,
};

/// The page behind [path] when there is no route to pop back to.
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
  if (path == '/profile/sports-preferences' ||
      path.startsWith('/settings/') ||
      path.startsWith('/preferences/') ||
      path.startsWith('/help/')) {
    return '/settings';
  }
  if (path.startsWith('${RoutePaths.profile}/')) return RoutePaths.profile;
  if (path == RoutePaths.createClass) return RoutePaths.classes;
  if (path.startsWith('${RoutePaths.venuesTab}/')) return RoutePaths.venuesTab;
  if (path.startsWith('${RoutePaths.myVenueSubmissions}/')) {
    return RoutePaths.myVenueSubmissions;
  }
  if (path == RoutePaths.myVenueSubmissions) return RoutePaths.profile;
  if (path.startsWith('${RoutePaths.squads}/')) {
    return path.endsWith('/invite')
        ? path.substring(0, path.length - '/invite'.length)
        : RoutePaths.squads;
  }
  if (path == RoutePaths.adminMessageReports ||
      path == RoutePaths.adminModerationQueue) {
    return RoutePaths.adminSafetyOverview;
  }
  if (_signUpSteps.contains(path)) return RoutePaths.authWelcome;
  return RoutePaths.home;
}

/// [GoRouter.canPop] for a widget that asks while it builds.
///
/// A page leaving for a tab can be built once more before the tab's navigator
/// is. Nothing is under it then, and go_router throws "Null check operator used
/// on a null value" looking for that navigator (KAN-1137).
bool canPopInBuild(GoRouter router) {
  final matches = router.routerDelegate.currentConfiguration.matches;
  for (var i = matches.length - 1; i > 0; i--) {
    final route = matches[i].route;
    // Drawn over the tabs: go_router doesn't look inside them.
    if (route.parentNavigatorKey != null) break;
    final shell = matches[i - 1].route;
    if (shell is ShellRouteBase) {
      if (shell.navigatorKeyForSubRoute(route).currentContext == null) {
        return false;
      }
      break;
    }
  }
  return router.canPop();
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
      canPop: router == null || canPopInBuild(router),
      onPopInvokedWithResult: (didPop, _) {
        // A form off a phone asks about what was typed first.
        if (!didPop && !FormCloseScope.answers(context)) backOrTab(context);
      },
      child: child,
    );
  }
}
