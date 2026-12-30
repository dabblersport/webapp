import 'package:dabbler/core/navigation/list_detail_section.dart';
import 'package:dabbler/core/navigation/section_address.dart';
import 'package:dabbler/features/auth_onboarding/presentation/providers/auth_providers.dart';
import 'package:dabbler/features/home/presentation/screens/main_navigation_screen.dart';
import 'package:dabbler/features/home/presentation/widgets/section_themed.dart';
import 'package:dabbler/features/home/presentation/widgets/shell_nav_entries.dart';
import 'package:dabbler/features/profile/domain/models/persona_rules.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/profile/utils/persona_label.dart';
import 'package:dabbler/features/social/providers/feed_notifier.dart';
import 'package:dabbler/features/sports/presentation/providers/play_tab_provider.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart' show Theme;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// The "+" menu's entries for the viewer.
List<DabblerNavigationCreateItem> watchShellCreateItems(
  WidgetRef ref,
  AppLocalizations l,
) {
  final persona = ref.watch(activePersonaProvider);
  return shellCreateItems(
    l,
    // Create game or meetup follows the persona rule alone (unknown persona:
    // hidden); partners see it too (CEO 2026-12-24, KAN-1093 B3).
    canCreatePlay: canCreateGameOrMeetup(persona),
    // KAN-1086: Create class is for partners only.
    canCreateClass: isPartnerPersona(persona?.name),
  );
}

/// Opens the create page behind a "+" menu entry.
Future<void> openShellCreate(
  BuildContext context,
  WidgetRef ref,
  String id,
) async {
  // Capture the router and notifier before navigating away.
  final router = GoRouter.of(context);
  final feedNotifier = ref.read(feedNotifierProvider.notifier);
  switch (id) {
    case ShellCreateIds.post:
      final result = await router.push<bool>(RoutePaths.socialCreatePost);
      if (result == true && context.mounted) {
        feedNotifier.clearNewPostsBadge();
      }
    case ShellCreateIds.play:
      router.push(RoutePaths.createPlay);
    case ShellCreateIds.createClass:
      router.push(RoutePaths.createClass);
  }
}

/// The tab [path] belongs to; Home when it belongs to none.
NavigationBranch branchForPath(String path) {
  bool under(String root) => path == root || path.startsWith('$root/');
  if (under(RoutePaths.community)) return NavigationBranch.community;
  if (under(RoutePaths.venuesTab)) return NavigationBranch.venues;
  if (under(RoutePaths.play) ||
      under(RoutePaths.gamesTab) ||
      under(RoutePaths.games) ||
      under(RoutePaths.meetups)) {
    return NavigationBranch.play;
  }
  if (under(RoutePaths.classes) ||
      under('/courses') ||
      under(RoutePaths.myClasses)) {
    return NavigationBranch.classes;
  }
  return NavigationBranch.home;
}

/// Whether [path] is a page the navigation has no entry for, so nothing is
/// marked beside it: Messages, Notifications, Settings and a profile.
bool isOutsideNavigation(String path) =>
    path == RoutePaths.notifications ||
    path == RoutePaths.profile ||
    path.startsWith('${RoutePaths.profile}/') ||
    path == RoutePaths.userProfile ||
    path.startsWith('${RoutePaths.userProfile}/') ||
    isMessagesPath(path) ||
    isSettingsPath(path);

/// Where each destination of the navigation lives.
const Map<String, String> _tabPaths = <String, String>{
  ShellNavIds.home: RoutePaths.home,
  ShellNavIds.community: RoutePaths.community,
  ShellNavIds.venues: RoutePaths.venuesTab,
  ShellNavIds.play: RoutePaths.play,
  ShellNavIds.classes: RoutePaths.classes,
};

/// The side rail or menu beside a page pushed over the shell: the same entries,
/// in the colours of the tab the page was opened from, with that tab marked
/// unless the page is one the menu has no entry for ([isOutsideNavigation]).
class AppSideNavigation extends ConsumerStatefulWidget {
  const AppSideNavigation({super.key, required this.router});

  final GoRouter router;

  @override
  ConsumerState<AppSideNavigation> createState() => _AppSideNavigationState();
}

class _AppSideNavigationState extends ConsumerState<AppSideNavigation> {
  bool _menuOpen = false;

  // The address does not follow a push, so it is the open tab's; for a page
  // opened from a link it is the page's own. Fixed for the page's life: leaving
  // it changes the address first, and the mark must not jump meanwhile.
  late final NavigationBranch _branch = branchForPath(
    widget.router.routerDelegate.currentConfiguration.uri.path,
  );

  /// The page's own address, a pushed one's too: it is the top one when this is
  /// first built.
  late final bool _outside = isOutsideNavigation(
    widget.router.routerDelegate.currentConfiguration.last.matchedLocation,
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Theme(
      data: sectionThemeData(context, sectionThemeFor(_branch)),
      child: DabblerSideNavigation(
        extended: DabblerWindowSize.of(context).isWide,
        items: shellNavItems(l, showsPlay: ref.watch(playTabVisibleProvider)),
        active: _outside ? null : shellNavIdOf(_branch),
        onSelect: (id) {
          recordAddress(widget.router);
          widget.router.go(_tabPaths[id] ?? RoutePaths.home);
        },
        menuOpen: _menuOpen,
        onAction: (open) => setState(() => _menuOpen = open),
        actionLabel: l.nav_create_action,
        closeLabel: l.nav_close_menu,
        createItems: watchShellCreateItems(ref, l),
        onCreate: (id) {
          setState(() => _menuOpen = false);
          openShellCreate(context, ref, id);
        },
      ),
    );
  }
}

/// The frame of a page pushed over the shell (`WEB-LAYOUT.md` §1 [2]): on a
/// medium or wide window the navigation stays beside it, still, while [child]
/// (the page inside its transition) moves. A phone draws [child] alone, over
/// the bottom bar.
///
/// A signed-out visitor (terms and privacy open before sign-in) has no
/// navigation.
class PushedPageFrame extends StatelessWidget {
  const PushedPageFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DabblerAppFrame(
    pushed: true,
    navigation: const _PushedNavigation(),
    child: BesideNavigation(child: child),
  );
}

/// Says that [child] stands beside the side navigation, so a toast or a
/// notification drawn over it is centred on the content (Web layout 3).
class BesideNavigation extends ConsumerWidget {
  const BesideNavigation({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final size = DabblerWindowSize.of(context);
    return DabblerContentArea(
      startInset: size.isPhone || !ref.watch(isAuthenticatedProvider)
          ? 0
          : size.isWide
          ? DabblerSideNavigation.menuWidth
          : DabblerSideNavigation.railWidth,
      child: child,
    );
  }
}

class _PushedNavigation extends ConsumerWidget {
  const _PushedNavigation();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = GoRouter.maybeOf(context);
    if (router == null || !ref.watch(isAuthenticatedProvider)) {
      return const SizedBox.shrink();
    }
    return AppSideNavigation(router: router);
  }
}
