import 'dart:math' as math;
import 'package:dabbler/core/constants/timing/play_timing.dart';
import 'package:dabbler/core/feedback/feedback_center.dart';
import 'package:dabbler/core/feedback/feedback_intent.dart';
import 'package:dabbler/core/feedback/shell_action_area_host.dart';
import 'package:dabbler/features/classes/presentation/widgets/classes_theme.dart';
import 'package:dabbler/features/home/presentation/widgets/section_themed.dart';
import 'package:dabbler/features/home/presentation/widgets/shell_nav_entries.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler/features/profile/domain/models/persona_rules.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/profile/utils/persona_label.dart';
import 'package:dabbler/features/social/providers/feed_notifier.dart';
import 'package:dabbler/features/sports/presentation/providers/my_sports_provider.dart';
import 'package:dabbler/core/config/feature_flags.dart';
import 'package:dabbler/features/sports/presentation/providers/play_tab_provider.dart';
import 'package:dabbler/core/services/app_lifecycle_manager.dart';
import 'package:dabbler/features/rewards/controllers/check_in_controller.dart';
import 'package:dabbler/features/rewards/presentation/widgets/early_bird_check_in_modal.dart';
import 'package:dabbler/l10n/app_localizations.dart';

/// Tracks the active sub-tab inside ExploreScreen (0=Games, 1=Venues).
/// Shared between MainNavigationScreen (nav bar) and ExploreScreen (tab controller).
final sportsSubTabProvider = StateProvider<int>((ref) => 1); // default Venues

/// The four GoRouter shell branches, in declaration order. [shellIndex] is the
/// index passed to `StatefulNavigationShell.goBranch` — named here so branch
/// numbers aren't scattered as magic integers across the nav logic.
enum NavigationBranch {
  home,
  community,
  venues,

  /// KAN-1090: games and meetups in one list.
  play,

  /// KAN-1087: always visible, always last.
  classes;

  int get shellIndex => index;
}

/// The main navigation around the active tab: bottom bar, side rail or menu.
class MainNavigationScreen extends ConsumerStatefulWidget {
  const MainNavigationScreen({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<MainNavigationScreen> createState() =>
      _MainNavigationScreenState();
}

/// The section theme the shell takes for [branch]: Play the sport palette
/// (KAN-454's Games palette, kept by KAN-1090), Classes the pink `active`
/// theme its frames are drawn in (KAN-1093), every other branch (Venues
/// included) the app's own main theme.
DabblerTheme? sectionThemeFor(NavigationBranch branch) => switch (branch) {
  NavigationBranch.play => DabblerTheme.sport,
  NavigationBranch.classes => classesSectionTheme,
  _ => null,
};

class _MainNavigationScreenState extends ConsumerState<MainNavigationScreen> {
  bool _hasShownModalThisSession = false;
  bool _checkInModalInFlight = false;

  DateTime? _lastBackPressAt;
  bool _exitDialogShowing = false;
  bool _createMenuOpen = false;

  int get _currentIndex => widget.navigationShell.currentIndex;

  @override
  void initState() {
    super.initState();

    if (FeatureFlags.enableEarlyBirdCheckIn) {
      // Register lifecycle callback
      AppLifecycleManager().onResume(_onAppResume);

      // Check after first frame
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Future.delayed(DabblerMotion.delayRetry, () {
          if (mounted) _checkAndShowModal();
        });
      });
    }
  }

  @override
  void dispose() {
    if (FeatureFlags.enableEarlyBirdCheckIn) {
      AppLifecycleManager().offResume(_onAppResume);
    }
    super.dispose();
  }

  void _onAppResume() {
    _hasShownModalThisSession = false;
    _checkAndShowModal();
  }

  Future<void> _checkAndShowModal() async {
    if (!mounted || _hasShownModalThisSession || _checkInModalInFlight) return;

    _checkInModalInFlight = true;

    try {
      final controller = ref.read(checkInControllerProvider.notifier);
      final shouldShow = await controller.shouldShowCheckInModal();

      if (!mounted) return;
      if (_hasShownModalThisSession) return;

      debugPrint('MainNavigationScreen: shouldShow=$shouldShow');

      if (shouldShow && mounted) {
        _hasShownModalThisSession = true;

        // Avoid showing dialogs while this route is not current (e.g. during redirects).
        final isCurrentRoute = ModalRoute.of(context)?.isCurrent ?? true;
        if (!isCurrentRoute) {
          debugPrint('MainNavigationScreen: skip modal (route not current)');
          return;
        }

        final state = ref.read(checkInControllerProvider);
        final status = state.valueOrNull;

        debugPrint('MainNavigationScreen: status=$status');

        final currentDay = status?.totalDaysCompleted ?? 0;
        final streakCount = status?.streakCount ?? 0;
        final daysRemaining = status?.daysRemaining ?? 14;
        final isCompleted = status?.isCompleted ?? false;

        EarlyBirdCheckInModal.show(
          context,
          currentDay: currentDay,
          streakCount: streakCount,
          daysRemaining: daysRemaining,
          isCompleted: isCompleted,
          onCheckIn: () async {
            debugPrint('=== CHECK-IN BUTTON CLICKED ===');
            debugPrint('User initiated check-in from modal');

            final wasFirstToday = await controller.performCheckIn();

            debugPrint('MainNavigationScreen: wasFirstToday=$wasFirstToday');
            debugPrint('=== CHECK-IN COMPLETED ===');

            if (!mounted) return;

            // Always close the modal after check-in attempt
            Navigator.of(context, rootNavigator: true).pop();

            // The result is an Information on the feedback center. The modal
            // has just popped: let the shell report itself current first, so
            // it lands in the Action Area rather than as a standard toast.
            final l = AppLocalizations.of(context);
            final center = ref.read(feedbackCenterProvider.notifier);
            await WidgetsBinding.instance.endOfFrame;
            await WidgetsBinding.instance.endOfFrame;

            if (wasFirstToday) {
              final newStatus = ref.read(checkInControllerProvider).valueOrNull;
              final completedDays = newStatus?.totalDaysCompleted ?? 1;

              center.inform(
                FeedbackInformation(
                  message: completedDays >= 14
                      ? l.checkin_badge_earned
                      : l.checkin_done_day(completedDays, 14),
                  duration: DabblerMotion.toastLong,
                ),
                key: 'early-bird-check-in',
              );

              if (completedDays >= 14) {
                await Future.delayed(DabblerMotion.delayRetry);
                if (mounted) {
                  final finalStatus = ref
                      .read(checkInControllerProvider)
                      .valueOrNull;
                  EarlyBirdCheckInModal.show(
                    context,
                    currentDay: 14,
                    streakCount: finalStatus?.streakCount ?? 14,
                    daysRemaining: 0,
                    isCompleted: true,
                    onCheckIn: () {},
                  );
                }
              }
            } else {
              // Already checked in today: an announcement.
              center.inform(
                FeedbackInformation(
                  message: l.checkin_already,
                  tone: InfoTone.neutral,
                  duration: DabblerMotion.toastShort,
                ),
                key: 'early-bird-check-in',
              );
            }
          },
        );
      }
    } catch (e, stack) {
      debugPrint('MainNavigationScreen check-in error: $e');
      debugPrint('Stack: $stack');
    } finally {
      _checkInModalInFlight = false;
    }
  }

  void _goBranch(NavigationBranch branch) =>
      widget.navigationShell.goBranch(branch.shellIndex);

  String get _activeId {
    switch (NavigationBranch.values[_currentIndex]) {
      case NavigationBranch.home:
        return ShellNavIds.home;
      case NavigationBranch.community:
        return FeatureFlags.enableCommunityMobileNav
            ? ShellNavIds.community
            : ShellNavIds.home;
      case NavigationBranch.venues:
        return ShellNavIds.venues;
      case NavigationBranch.play:
        return ShellNavIds.play;
      case NavigationBranch.classes:
        return ShellNavIds.classes;
    }
  }

  void _onSelect(String id) {
    switch (id) {
      case ShellNavIds.home:
        _goBranch(NavigationBranch.home);
      case ShellNavIds.community:
        _goBranch(NavigationBranch.community);
      case ShellNavIds.venues:
        _goBranch(NavigationBranch.venues);
      case ShellNavIds.play:
        _goBranch(NavigationBranch.play);
      case ShellNavIds.classes:
        _goBranch(NavigationBranch.classes);
    }
  }

  Future<void> _onCreate(String id) async {
    setState(() => _createMenuOpen = false);

    // Capture the router and notifier before navigating away.
    final router = GoRouter.of(context);
    final feedNotifier = ref.read(feedNotifierProvider.notifier);

    switch (id) {
      case ShellCreateIds.post:
        final result = await router.push<bool>(RoutePaths.socialCreatePost);
        if (result == true && mounted) {
          feedNotifier.clearNewPostsBadge();
        }
      case ShellCreateIds.play:
        router.push(RoutePaths.createPlay);
      case ShellCreateIds.createClass:
        router.push(RoutePaths.createClass);
    }
  }

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<void> _attemptExitApp() async {
    if (!_isAndroid || !mounted) return;
    if (_exitDialogShowing) return;

    _exitDialogShowing = true;

    try {
      final l = AppLocalizations.of(context);
      final shouldExit = await showDabblerDialog<bool>(
        context: context,
        builder: (ctx) => DabblerDialog(
          title: l.nav_exit_app_title,
          description: l.nav_exit_app_body,
          onClose: () => Navigator.of(ctx).pop(false),
          secondaryAction: DabblerDialogAction(
            label: l.nav_exit_app_cancel,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          primaryAction: DabblerDialogAction(
            label: l.nav_exit_app_confirm,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ),
      );

      if (shouldExit == true && mounted) {
        await SystemNavigator.pop();
      }
    } finally {
      _exitDialogShowing = false;
    }
  }

  void _handleSystemBack() {
    // If we're not on Home, back should return to Home (not exit the app).
    if (_currentIndex != NavigationBranch.home.shellIndex) {
      _goBranch(NavigationBranch.home);
      return;
    }

    // On Home, require double back then confirm exit (Android only).
    if (!_isAndroid || !mounted) return;

    final now = DateTime.now();
    final last = _lastBackPressAt;
    _lastBackPressAt = now;

    final pressedRecently =
        last != null && now.difference(last) < PlayTiming.backExitWindow;

    if (!pressedRecently) {
      DabblerToastProvider.of(context).show(
        DabblerToastSpec(
          message: AppLocalizations.of(context).nav_press_back_to_exit,
          duration: DabblerMotion.toastShort,
        ),
      );
      return;
    }

    _attemptExitApp();
  }

  @override
  Widget build(BuildContext context) {
    // Move side-effect out of build: use ref.listen to bootstrap profile data
    ref.listen(initializeProfileDataProvider, (previous, next) {
      next.whenData((success) {
        if (success && !ref.read(profileBootstrapCompletedProvider)) {
          ref.read(profileBootstrapCompletedProvider.notifier).state = true;
        }
      });
    });

    // Watched only to trigger a rebuild when these providers change.
    ref.watch(profileBootstrapCompletedProvider);
    ref.watch(initializeProfileDataProvider);

    final l = AppLocalizations.of(context);
    // KAN-1052: Play follows the viewer's sports (KAN-1090: shown when they
    // show games or meetups); a hidden branch
    // that is current (e.g. its last sport was just removed) falls back Home.
    // KAN-1097: the tab shows from the first frame; only loaded data (or the
    // saved last answer) removes it, and only loaded data sends Play Home.
    final mySports = ref.watch(mySportsNavProvider);
    final branch = NavigationBranch.values[_currentIndex];
    final showsPlay = ref.watch(playTabVisibleProvider);
    if (mySports != null &&
        branch == NavigationBranch.play &&
        !playShownFor(mySports)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _goBranch(NavigationBranch.home);
      });
    }
    // KAN-1086: Create class is for partners only.
    final canCreateClass = isPartnerPersona(
      ref.watch(activePersonaProvider)?.name,
    );
    // Create game or meetup follows the persona rule alone (unknown persona:
    // hidden); partners see it too (CEO 2026-12-24, KAN-1093 B3).
    final canCreatePlay = canCreateGameOrMeetup(
      ref.watch(activePersonaProvider),
    );

    final items = shellNavItems(l, showsPlay: showsPlay);
    final createItems = shellCreateItems(
      l,
      canCreatePlay: canCreatePlay,
      canCreateClass: canCreateClass,
    );
    void onAction(bool open) => setState(() => _createMenuOpen = open);

    // Web layout 1 (`WEB-LAYOUT.md` §2). Only values change with the size; the
    // tree is one, so a resize keeps every tab.
    final size = DabblerWindowSize.of(context);
    final phone = size.isPhone;
    final double overlayBottom = math.max(
      0,
      DabblerFadeTokens.bottomInset - MediaQuery.paddingOf(context).bottom,
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _handleSystemBack();
      },
      child: SectionThemed(
        theme: sectionThemeFor(branch),
        child: DabblerAppFrame(
          navigation: DabblerSideNavigation(
            extended: size.isWide,
            items: items,
            active: _activeId,
            onSelect: _onSelect,
            menuOpen: _createMenuOpen,
            onAction: onAction,
            actionLabel: l.nav_create_action,
            closeLabel: l.nav_close_menu,
            createItems: createItems,
            onCreate: _onCreate,
          ),
          child: DabblerPage(
            // A phone keeps the design's phone column; beside the navigation
            // the content fills the space left, capped on a wide window.
            maxContentWidth: phone
                ? DabblerPage.readableWidth
                : DabblerPageLayout.contentWidthOf(size, DabblerPageType.cards),
            // The strip around the bar is transparent: the feed scrolls behind
            // it, and only the pill and the "+" are opaque (CEO 2026-10-11).
            //
            // The bar's bottom offset is the design's 24 (`0 18px 24px`), but
            // never below the device's home-indicator inset: the Action Area
            // already pads that inset under the bar, so the overlay adds only
            // what is left of the 24 (nothing on a phone with a home indicator,
            // the full 24 where there is no inset). It added 24 on top of the
            // inset: 24 + 34 = 58 pt on an iPhone.
            // KAN-1093: the Classes tab keeps the fade (frames 1A), under the
            // bar only.
            overlayFade: phone && branch == NavigationBranch.classes,
            overlayPadding: EdgeInsetsDirectional.only(
              start: DabblerSpacing.space6,
              end: DabblerSpacing.space6,
              bottom: overlayBottom,
            ),
            // The page raised the body's bottom padding by the bar's height.
            // The branch pages' own SafeArea would turn that into a solid
            // page-colour strip with the feed cut off above it, so the padding
            // is taken off and handed down as [ShellOverlayInset]: the list
            // runs behind the bar and clears it with its own bottom padding.
            body: Builder(
              builder: (BuildContext context) => ShellOverlayInset(
                inset: MediaQuery.paddingOf(context).bottom,
                child: MediaQuery.removePadding(
                  context: context,
                  removeBottom: true,
                  child: widget.navigationShell,
                ),
              ),
            ),
            // The bar sits under the shell's one Action Area surface, which
            // presents the feedback center's shell entries (Action Area plan
            // §3). With nothing to present it is the bar alone; beside the
            // side navigation there is no bar, and a message shows alone at
            // the bottom of the content.
            bottomOverlay: ShellMessageWidth(
              child: ShellActionAreaHost(
                createMenuOpen: _createMenuOpen,
                branchIndex: _currentIndex,
                dismissSemanticLabel: l.feedback_dismiss,
                showBar: phone,
                bar: DabblerNavigationBottomBar(
                  items: items,
                  active: _activeId,
                  onSelect: _onSelect,
                  menuOpen: _createMenuOpen,
                  // KAN-1093 (CEO, Classes/Creation frames): the action's
                  // "+" turns 45 degrees into an x while the menu is open
                  // (the package default). The Arabic bar is drawn
                  // unmirrored: pill on the physical left, action on the
                  // right (`Home_feed_—_Arabic.png`).
                  mirrorInRtl: false,
                  onAction: onAction,
                  // KAN-1074 D14: the action's accessible names,
                  // localised.
                  actionLabel: l.nav_create_action,
                  closeLabel: l.nav_close_menu,
                  createItems: createItems,
                  onCreate: _onCreate,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
