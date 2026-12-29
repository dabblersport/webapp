import 'package:dabbler/core/config/feature_flags.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';

/// The ids of the shell's destinations, one per branch it exposes.
abstract final class ShellNavIds {
  static const String home = 'home';

  /// Out of the navigation while [FeatureFlags.enableCommunityMobileNav] is
  /// off.
  static const String community = 'community';
  static const String venues = 'venues';
  static const String play = 'play';
  static const String classes = 'classes';
}

/// The ids of the "+" menu's entries.
abstract final class ShellCreateIds {
  static const String post = 'post';

  /// KAN-1091: one entry for Create game and Create meet-up (Step 0).
  static const String play = 'play';
  static const String createClass = 'class';
}

/// The shell's destinations, in order: the one list the bottom bar, the side
/// rail and the side menu all draw.
List<DabblerNavigationItem> shellNavItems(
  AppLocalizations l, {
  required bool showsPlay,
}) => <DabblerNavigationItem>[
  DabblerNavigationItem(
    id: ShellNavIds.home,
    icon: 'home-2',
    label: l.nav_feeds,
  ),
  if (FeatureFlags.enableCommunityMobileNav)
    DabblerNavigationItem(
      id: ShellNavIds.community,
      icon: 'people',
      label: l.nav_community,
    ),
  DabblerNavigationItem(
    id: ShellNavIds.venues,
    icon: 'location',
    label: l.nav_venues,
  ),
  if (showsPlay)
    DabblerNavigationItem(
      id: ShellNavIds.play,
      icon: 'game',
      label: l.nav_play,
    ),
  DabblerNavigationItem(
    id: ShellNavIds.classes,
    icon: 'calendar',
    label: l.nav_classes,
  ),
];

/// The "+" menu's entries, under the viewer's persona rules.
///
/// The tiles take their theme's pastel and ink: post = main, game/meetup =
/// sport, class = activity (Classes & Courses design, 1D).
List<DabblerNavigationCreateItem> shellCreateItems(
  AppLocalizations l, {
  required bool canCreatePlay,
  required bool canCreateClass,
}) => <DabblerNavigationCreateItem>[
  DabblerNavigationCreateItem(
    id: ShellCreateIds.post,
    icon: 'edit-2',
    label: l.nav_create_post,
    iconTone: DabblerNavigationIconTone.themeMain,
  ),
  // "+ menu · New · player / partner" (Creation design).
  if (canCreatePlay)
    DabblerNavigationCreateItem(
      id: ShellCreateIds.play,
      icon: 'add-square',
      label: l.nav_create_play,
      iconTone: DabblerNavigationIconTone.themeSport,
    ),
  if (canCreateClass)
    DabblerNavigationCreateItem(
      id: ShellCreateIds.createClass,
      icon: 'calendar-tick',
      label: l.nav_create_class,
      iconTone: DabblerNavigationIconTone.themeActive,
    ),
];
