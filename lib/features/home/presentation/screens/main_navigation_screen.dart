import 'dart:math' as math;
import 'package:dabbler/features/games/presentation/screens/game_composer_screen.dart';
import 'package:dabbler/core/constants/timing/play_timing.dart';
import 'package:dabbler/core/feedback/feedback_center.dart';
import 'package:dabbler/core/feedback/feedback_intent.dart';
import 'package:dabbler/core/feedback/shell_action_area_host.dart';
import 'package:dabbler/features/home/presentation/widgets/section_themed.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_create_entry.dart';
import 'package:dabbler/features/meetups/presentation/screens/meetup_composer_screen.dart';
import 'package:dabbler/features/profile/domain/models/persona_rules.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/profile/utils/persona_label.dart';
import 'package:dabbler/features/social/providers/feed_notifier.dart';
import 'package:dabbler/features/sports/presentation/providers/my_sports_provider.dart';
import 'package:dabbler/core/config/feature_flags.dart';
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
  games,
  meetups,
  classes;

  int get shellIndex => index;
}

/// Main navigation screen with bottom nav bar
class MainNavigationScreen extends ConsumerStatefulWidget {
  const MainNavigationScreen({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  ConsumerState<MainNavigationScreen> createState() =>
      _MainNavigationScreenState();
}

/// The section theme the shell takes for [branch]: Games the sport palette
/// (KAN-454, superseding the design file's `gamesTheme: 'main'` adopted in
/// 76880f6f), Meetups the active palette, every other branch (Venues
/// included) the app's own main theme.
DabblerTheme? sectionThemeFor(NavigationBranch branch) => switch (branch) {
  NavigationBranch.games => DabblerTheme.sport,
  NavigationBranch.meetups => DabblerTheme.active,
  _ => null,
};

class _MainNavigationScreenState extends ConsumerState<MainNavigationScreen> {
  bool _hasShownModalThisSession = false;
  bool _checkInModalInFlight = false;

  DateTime? _lastBackPressAt;
  bool _exitDialogShowing = false;
  bool _createMenuOpen = false;

  // Convenience getter — the shell tracks which branch is active.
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

  /// The bar's item ids, one per shell branch it exposes. Community
  /// (`NavigationBranch.community`) stays out of the bar while
  /// [FeatureFlags.enableCommunityMobileNav] is off.
  static const String _idHome = 'home';
  static const String _idCommunity = 'community';
  static const String _idVenues = 'venues';
  static const String _idGames = 'games';
  static const String _idMeetups = 'meetups';
  static const String _idClasses = 'classes';

  static const String _createPost = 'post';
  static const String _createGame = 'game';
  static const String _createMeetup = 'meetup';
  static const String _createClass = 'class';

  String get _activeId {
    switch (NavigationBranch.values[_currentIndex]) {
      case NavigationBranch.home:
        return _idHome;
      case NavigationBranch.community:
        return FeatureFlags.enableCommunityMobileNav ? _idCommunity : _idHome;
      case NavigationBranch.venues:
        return _idVenues;
      case NavigationBranch.games:
        return _idGames;
      case NavigationBranch.meetups:
        return _idMeetups;
      case NavigationBranch.classes:
        return _idClasses;
    }
  }

  void _onSelect(String id) {
    switch (id) {
      case _idHome:
        _goBranch(NavigationBranch.home);
      case _idCommunity:
        _goBranch(NavigationBranch.community);
      case _idVenues:
        _goBranch(NavigationBranch.venues);
      case _idGames:
        _goBranch(NavigationBranch.games);
      case _idMeetups:
        _goBranch(NavigationBranch.meetups);
      case _idClasses:
        _goBranch(NavigationBranch.classes);
    }
  }

  Future<void> _onCreate(String id) async {
    setState(() => _createMenuOpen = false);

    // Capture the router and notifier before navigating away.
    final router = GoRouter.of(context);
    final feedNotifier = ref.read(feedNotifierProvider.notifier);

    switch (id) {
      case _createPost:
        final result = await router.push<bool>(RoutePaths.socialCreatePost);
        if (result == true && mounted) {
          feedNotifier.clearNewPostsBadge();
        }
      case _createGame:
        showGameComposerSheet(context);
      case _createMeetup:
        showMeetupComposerSheet(context);
      case _createClass:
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
    // KAN-1052: Games and Meetups follow the viewer's sports; a hidden branch
    // that is current (e.g. its last sport was just removed) falls back Home.
    // KAN-1056: null while loading; the gated tabs wait for the data.
    final mySports = ref.watch(mySportsNavProvider);
    final branch = NavigationBranch.values[_currentIndex];
    if (mySports != null &&
        ((branch == NavigationBranch.games && !mySports.showsGames) ||
            (branch == NavigationBranch.meetups && !mySports.showsMeetups))) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _goBranch(NavigationBranch.home);
      });
    }
    final canCreateMeetup = ref.watch(canOfferCreateMeetupProvider);
    // KAN-1086: Create class is for partners only.
    final canCreateClass = isPartnerPersona(
      ref.watch(activePersonaProvider)?.name,
    );
    // Create game follows the persona rule alone (unknown persona: hidden).
    final canCreateGame = canCreateGameOrMeetup(
      ref.watch(activePersonaProvider),
    );

    // One layout at every width: the design has no desktop shell. The page
    // holds the active branch and the bottom bar, and on a window wider than
    // a phone it keeps the frame's phone column (bar included, `0 18px 24px`
    // inside it) centred rather than stretching the bar across the window.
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
        theme: sectionThemeFor(NavigationBranch.values[_currentIndex]),
        child: DabblerPage(
          maxContentWidth: DabblerPage.readableWidth,
          // The page raises the body's bottom padding by the floating bar's
          // height, so branch pages scroll their last item clear of it.
          //
          // The strip around the bar is transparent: the feed shows and
          // scrolls behind it, and only the pill and the "+" are opaque. The
          // DS fade (`overlayFade`, on by default) painted the page colour
          // solid across the bottom 62% of the strip (CEO 2026-10-11).
          //
          // The bar's bottom offset is the design's 24 (`0 18px 24px`), but
          // never below the device's home-indicator inset: the Action Area
          // already pads that inset under the bar, so the overlay adds only
          // what is left of the 24 (nothing on a phone with a home indicator,
          // the full 24 where there is no inset). It added 24 on top of the
          // inset: 24 + 34 = 58 pt on an iPhone.
          overlayFade: false,
          overlayPadding: EdgeInsetsDirectional.only(
            start: DabblerSpacing.space6,
            end: DabblerSpacing.space6,
            bottom: overlayBottom,
          ),
          // The page raised the body's bottom padding by the bar's height. The
          // branch pages' own SafeArea would turn that into a solid page-colour
          // strip with the feed cut off above it, so the padding is taken off
          // and handed down as [ShellOverlayInset]: the list runs behind the
          // bar and clears it with its own bottom padding.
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
          // §3). With nothing to present it is the bar alone.
          bottomOverlay: ShellActionAreaHost(
            createMenuOpen: _createMenuOpen,
            branchIndex: _currentIndex,
            dismissSemanticLabel: l.feedback_dismiss,
            bar: DabblerNavigationBottomBar(
              items: <DabblerNavigationItem>[
                DabblerNavigationItem(
                  id: _idHome,
                  icon: 'home-2',
                  label: l.nav_feeds,
                ),
                if (FeatureFlags.enableCommunityMobileNav)
                  DabblerNavigationItem(
                    id: _idCommunity,
                    icon: 'people',
                    label: l.nav_community,
                  ),
                DabblerNavigationItem(
                  id: _idVenues,
                  icon: 'location',
                  label: l.nav_venues,
                ),
                if (mySports?.showsGames ?? false)
                  DabblerNavigationItem(
                    id: _idGames,
                    icon: 'game',
                    label: l.nav_games,
                  ),
                if (FeatureFlags.enableMeetups &&
                    (mySports?.showsMeetups ?? false))
                  DabblerNavigationItem(
                    id: _idMeetups,
                    icon: 'calendar-1',
                    label: l.nav_meetups,
                  ),
                DabblerNavigationItem(
                  id: _idClasses,
                  icon: 'teacher',
                  label: l.nav_classes,
                ),
              ],
              active: _activeId,
              onSelect: _onSelect,
              menuOpen: _createMenuOpen,
              // The Home Feed frame swaps the action's "+" for `close-circle`
              // while the menu is open (`fabIcon: createMenuOpen ? 'close-circle'
              // : 'add'`; the CEO's `ceo-design-menu.png`: a light disc carrying a
              // brand x), upright rather than turned, and draws the Arabic bar
              // unmirrored: pill on the physical left, action on the right
              // (`Home_feed_—_Arabic.png`).
              rotateActionOnOpen: false,
              actionOpenIcon: 'close-circle',
              mirrorInRtl: false,
              onAction: (open) => setState(() => _createMenuOpen = open),
              // KAN-1074 D14: the action's accessible names, localised.
              actionLabel: l.nav_create_action,
              closeLabel: l.nav_close_menu,
              createItems: <DabblerNavigationCreateItem>[
                DabblerNavigationCreateItem(
                  id: _createPost,
                  icon: 'edit',
                  label: l.nav_create_post,
                  iconTone: DabblerNavigationIconTone.info,
                ),
                if (canCreateGame)
                  DabblerNavigationCreateItem(
                    id: _createGame,
                    icon: 'game',
                    label: l.nav_create_game,
                    iconTone: DabblerNavigationIconTone.success,
                  ),
                if (canCreateMeetup)
                  DabblerNavigationCreateItem(
                    id: _createMeetup,
                    // The frame's dot-grid calendar. In iconsax_flutter that glyph
                    // is `calendar-1`; plain `calendar` draws a day number (the
                    // DS icon audit, `foundations/icons.md`).
                    icon: 'calendar-1',
                    label: l.nav_create_meetup,
                    // `--tile-accent-surface` (`[role="menu"] > button:nth-child(3)`
                    // in the frame's page CSS).
                    iconTone: DabblerNavigationIconTone.accent,
                  ),
                if (canCreateClass)
                  DabblerNavigationCreateItem(
                    id: _createClass,
                    icon: 'teacher',
                    label: l.nav_create_class,
                    iconTone: DabblerNavigationIconTone.info,
                  ),
              ],
              onCreate: _onCreate,
            ),
          ),
        ),
      ),
    );
  }
}
