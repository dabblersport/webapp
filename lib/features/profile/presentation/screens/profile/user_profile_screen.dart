import 'package:dabbler/core/utils/read_held.dart';
import 'package:dabbler/widgets/load_error.dart';
import 'package:dabbler/features/profile/presentation/screens/profile/profile_sports_loading.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/profile_layout.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/core/errors/error_text.dart';
import 'package:dabbler/core/navigation/back_or_tab.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../controllers/sports_profile_controller.dart';
import '../../providers/contributor_profile_provider.dart'
    show contributorProfileProvider;
import '../../providers/profile_providers.dart';
import '../../providers/visited_profile_providers.dart';
import 'package:dabbler/data/models/profile/user_profile.dart';
import '../../../../../utils/constants/route_constants.dart';
import 'package:dabbler/features/profile/domain/models/persona_rules.dart';
import 'package:dabbler/features/profile/presentation/screens/profile/user_profile_actions.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/own_profile_feed.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/own_profile_header.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/own_profile_sport_picker.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/partner/partner_profile_body.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/visitor/contributor_visitor_mutuals.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/visitor/contributor_visitor_sections.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/visitor/visitor_stats.dart';
import 'package:dabbler/features/profile/utils/persona_label.dart';
import 'package:dabbler/features/ratings/presentation/widgets/rating_summary.dart';
import 'package:dabbler/features/showup_rate/presentation/widgets/showup_rate_section.dart';
import 'open_sport_profile.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile_message_action.dart';
import 'package:dabbler/features/social/providers/post_providers.dart'
    show sportsProvider;
import 'package:dabbler/l10n/app_localizations.dart';

/// Another user's profile (design frames PF04 / PF05, "seen by another
/// user"): a brand-tinted identity header (avatar, name, handle, place badge,
/// bio, counters, Follow / Message actions), then the persona's body, then
/// the tabbed posts. DS-only; the content column is centred.
///
/// A Contributor gets the `contributorVisitor` body (KAN-688): the
/// practicing-sport selector, the bento it scopes and the public Upcoming
/// list, all from the KAN-686 read model. Other personas keep their existing
/// layout; converting them is out of scope.
///
/// The visited profile lives in [visitedProfileControllerProvider], keyed by
/// route identity, so opening someone else never replaces the signed-in
/// user's own `profileControllerProvider`.
class UserProfileScreen extends ConsumerStatefulWidget {
  final String userId;

  /// Optional profile ID — when provided the screen shows this exact profile
  /// and will NOT redirect to [ProfileScreen] even if [userId] belongs to the
  /// current user (handles the "view own inactive profile" case).
  final String? profileId;

  const UserProfileScreen({super.key, required this.userId, this.profileId});

  @override
  ConsumerState<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends ConsumerState<UserProfileScreen>
    with UserProfileActions {
  final GlobalKey<ProfileLayoutState> _layout = GlobalKey();
  // Shared by the panes of a wide window, and kept across a resize.
  final ValueNotifier<int> _feedTab = ValueNotifier<int>(0);
  final ValueNotifier<String?> _sport = ValueNotifier<String?>(null);
  final PartnerProfileView _partnerView = PartnerProfileView();

  // Drives the top bar: tinted with no title until the identity block has
  // scrolled away, then the page ground with the handle.
  final ScrollController _scroll = ScrollController();

  @override
  VisitedProfileKey get visitedKey =>
      (userId: widget.userId, profileId: widget.profileId);

  @override
  void dispose() {
    _scroll.dispose();
    _feedTab.dispose();
    _sport.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _loadProfileData();
      _checkOwnProfile();
    });
  }

  Future<void> _checkOwnProfile() async {
    final currentUser = ref.read(currentUserProvider);
    if (currentUser == null) return;

    // NOTE: widget.userId is not always a genuine auth uid — some callers
    // (e.g. a game creator card) only have a profile id and pass it in this
    // slot. Never compare it against currentUser.id; determine "own profile"
    // purely from profile ids below, which are always genuine.
    final myProfileId = await ref
        .readHeld(myProfileIdProvider.future)
        .catchError((Object _) => null);
    if (!mounted) return;

    if (widget.profileId != null && widget.profileId != myProfileId) {
      // Viewing own inactive profile — do NOT redirect to ProfileScreen.
      return;
    }

    final viewedProfileId = visitedProfileId();
    if (viewedProfileId != null && viewedProfileId == myProfileId) {
      context.go(RoutePaths.profile);
    }
  }

  Future<void> _loadProfileData() async {
    if (!mounted) return;
    final profileController = ref.read(
      visitedProfileControllerProvider(visitedKey).notifier,
    );
    final sportsController = ref.read(
      visitedSportsProfileControllerProvider(visitedKey).notifier,
    );
    await Future.wait<void>([
      profileController.loadProfile(
        widget.userId,
        filterActive: false,
        profileId: widget.profileId,
      ),
      sportsController.loadSportsProfiles(
        widget.userId,
        profileId: widget.profileId,
      ),
    ]);
  }

  Future<void> _refresh() async {
    final String? profileId = visitedProfileId();
    if (profileId != null) {
      ref.invalidate(visitedFollowersCountProvider(profileId));
      ref.invalidate(visitedFollowingCountProvider(profileId));
      ref.invalidate(visitedPostsCountProvider(profileId));
      final visited = ref.read(visitedProfileControllerProvider(visitedKey));
      final String? userId = visited.profile?.userId;
      if (userId != null) {
        if (_isPartner(visited.profile)) {
          invalidatePartnerProfile(ref, userId: userId, profileId: profileId);
        }
        ref.invalidate(
          contributorProfileProvider((userId: userId, profileId: profileId)),
        );
      }
    }
    await _loadProfileData();
  }

  static bool _isPartner(UserProfile? p) =>
      isPartnerPersona(p?.personaType ?? p?.profileType);

  static bool _isContributor(UserProfile? p) =>
      personaTypeOrNull(p?.personaType ?? p?.profileType) ==
      PersonaType.contributor;

  /// The agreed frames: no persona badge, a Posts counter, copy link and
  /// mutuals, a body of their own and the frames' Arabic.
  static bool _hasFrame(UserProfile? p) => _isPartner(p) || _isContributor(p);

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(
      visitedProfileControllerProvider(visitedKey),
    );
    final sportsState = ref.watch(
      visitedSportsProfileControllerProvider(visitedKey),
    );
    final l10n = AppLocalizations.of(context);

    if (profileState.isLoading) {
      return const DabblerPageLayout(
        type: DabblerPageType.profile,
        child: Center(child: DabblerSpinner()),
      );
    }

    if (profileState.profile == null &&
        isConnectionError(profileState.errorMessage)) {
      return DabblerPageLayout(
        type: DabblerPageType.profile,
        topBar: DabblerNavigationTopBar.titled(
          backLabel: l10n.auth_back,
          onBack: () => context.canPop() ? context.pop() : context.go('/home'),
        ),
        child: LoadError(
          error: profileState.errorMessage,
          title: l10n.user_profile_error_unable_to_load,
          onRetry: _loadProfileData,
        ),
      );
    }

    if (profileState.errorMessage != null && profileState.profile == null) {
      // Neutral, not alarming: most of the time this fires because the
      // profile isn't visible to this viewer (a benched persona, per
      // P-028/KAN-100), not because anything actually failed.
      return DabblerPageLayout(
        type: DabblerPageType.profile,
        child: DabblerEmptyState(
          icon: 'profile-circle',
          title: l10n.user_profile_error_not_found_title,
          text: errorText(
            l10n,
            profileState.errorMessage,
            fallback: l10n.user_profile_error_unable_to_load,
          ),
          size: DabblerEmptyStateSize.page,
          action: DabblerButton(
            label: l10n.user_profile_btn_go_back,
            icon: 'arrow-left',
            mirrorIconInRtl: true,
            tone: DabblerButtonTone.outlined,
            onPressed: () => backOrTab(context),
          ),
        ),
      );
    }

    final profile = profileState.profile;
    final username = profile?.username;
    final profileId = profile?.id;

    final postsAsync = profileId == null
        ? null
        : ref.watch(visitedPostsCountProvider(profileId));
    final followingAsync = profileId == null
        ? null
        : ref.watch(visitedFollowingCountProvider(profileId));
    final followersAsync = profileId == null
        ? null
        : ref.watch(visitedFollowersCountProvider(profileId));

    final hasFrame = _hasFrame(profile);

    final mine = ref.watch(myProfileIdProvider);
    final myId = mine.valueOrNull;
    final catalogue = ref.watch(sportsProvider);
    final allSports = catalogue.valueOrNull ?? [];
    final byId = {for (final s in allSports) s.id: s};
    final mySports = [
      for (final id in profile?.interests ?? const <String>[])
        if (byId.containsKey(id)) byId[id]!,
    ];

    // KAN-1135: whatever the identity block could not read, sent again
    // together, and only that.
    void retryCounts() {
      if (mine.hasError) ref.invalidate(myProfileIdProvider);
      if (catalogue.hasError) ref.invalidate(sportsProvider);
      if (profileId == null) return;
      if (postsAsync?.hasError ?? false) {
        ref.invalidate(visitedPostsCountProvider(profileId));
      }
      if (followingAsync?.hasError ?? false) {
        ref.invalidate(visitedFollowingCountProvider(profileId));
      }
      if (followersAsync?.hasError ?? false) {
        ref.invalidate(visitedFollowersCountProvider(profileId));
      }
    }

    final split = ProfileLayout.isSplit(context);
    List<Widget> body(ProfilePart part) => _body(
      part,
      profile: profile,
      sportsState: sportsState,
      mySports: mySports,
    );

    return ProfileLayout(
      key: _layout,
      topBar: DabblerNavigationTopBar.titled(
        title: (username != null && username.isNotEmpty) ? '‎@$username' : null,
        scrollController: split ? null : _scroll,
        heroTint: !split,
        metrics: DabblerFeedMetrics.drawn,
        backLabel: AppLocalizations.of(context).auth_back,
        onBack: () => context.canPop() ? context.pop() : context.go('/home'),
        actions: [
          DabblerNavigationAction(
            // The frame's web `more` is iconsax_flutter's `more-2`.
            icon: 'more-2',
            label: 'More',
            onPressed: showMoreOptions,
          ),
        ],
      ),
      controller: _scroll,
      physics: const AlwaysScrollableScrollPhysics(),
      bottomPadding: DabblerSpacing.space11,
      onRefresh: _refresh,
      person: [
        ReloadWhenBack(
          error: firstLoadError([
            postsAsync,
            followingAsync,
            followersAsync,
            catalogue,
            mine,
          ]),
          onReload: retryCounts,
          child: OwnProfileHeader(
            profile: profile,
            posts: postsAsync?.valueOrNull ?? 0,
            following: followingAsync?.valueOrNull ?? 0,
            followers: followersAsync?.valueOrNull ?? 0,
            postsState: profileCountState(postsAsync),
            followingState: profileCountState(followingAsync),
            followersState: profileCountState(followersAsync),
            onRetryCounts: retryCounts,
            sportsState: profileCountState(catalogue),
            // The agreed frames' third counter is Posts; the other
            // personas keep their Sports counter.
            sportsCount: hasFrame ? null : mySports.length,
            sportsLabel: l10n.user_profile_stat_sports,
            partner: hasFrame,
            showPersonaBadge: !hasFrame,
            onCopyLink: hasFrame && profileId != null
                ? () => copyProfileLink(confirmInPlace: true)
                : null,
            linkCopied: linkCopied,
            onPosts: _scrollToFeed,
            onFollowing: profileId == null
                ? null
                : () => context.pushNamed(
                    RouteNames.following,
                    pathParameters: {'profileId': profileId},
                  ),
            onFollowers: profileId == null
                ? null
                : () => context.pushNamed(
                    RouteNames.followers,
                    pathParameters: {'profileId': profileId},
                  ),
            actions: _buildActionButtons(context),
            mutuals: hasFrame && profileId != null && myId != null
                ? ContributorVisitorMutuals(
                    profileId: profileId,
                    myProfileId: myId,
                  )
                : null,
          ),
        ),
        const DabblerGap.v(DabblerSpacing.space8),
        ...body(split ? ProfilePart.figures : ProfilePart.all),
      ],
      content: [if (split) ...body(ProfilePart.content)],
      feed: profileId == null
          ? null
          : OwnProfileFeed(
              profileId: profileId,
              partner: hasFrame,
              tab: _feedTab,
            ),
    );
  }

  /// Between the identity and the feed. On a wide window a Contributor's and a
  /// Partner's lists are the content; other personas have figures only.
  List<Widget> _body(
    ProfilePart part, {
    required UserProfile? profile,
    required SportsProfileState sportsState,
    required List<Sport> mySports,
  }) {
    final l10n = AppLocalizations.of(context);
    final isContributor = _isContributor(profile);
    final isPartner = _isPartner(profile);
    final profileId = profile?.id;
    final authUserId = profile?.userId;
    final framed =
        (isContributor || isPartner) && profileId != null && authUserId != null;
    if (part == ProfilePart.content && !framed) return const <Widget>[];
    return [
      if (!_hasFrame(profile)) ShowUpRateSection(userId: authUserId),
      if (isContributor && profileId != null && authUserId != null)
        ContributorVisitorSections(
          userId: authUserId,
          profileId: profileId,
          part: part,
          sport: _sport,
          primarySportId: profile?.primarySport,
          interests: mySports,
          onOpenSport: (sport) => openSportProfile(context, profile, sport),
        )
      else if (isPartner && profileId != null && authUserId != null)
        PartnerProfileBody(
          userId: authUserId,
          profileId: profileId,
          own: false,
          part: part,
          view: _partnerView,
          primarySportId: profile?.primarySport,
          interests: mySports,
        )
      else ...[
        if (profile != null)
          ReloadWhenBack(
            error: sportsState.profiles.isEmpty
                ? sportsState.errorMessage
                : null,
            onReload: () => ref
                .read(
                  visitedSportsProfileControllerProvider(visitedKey).notifier,
                )
                .loadSportsProfiles(widget.userId, profileId: widget.profileId),
            child: VisitorStats(
              profile: profile,
              sports: sportsState.profiles,
              sportsKnown:
                  sportsState.profiles.isNotEmpty ||
                  sportsState.errorMessage == null && !sportsState.isLoading,
            ),
          ),
        const DabblerGap.v(DabblerSpacing.space8),
        RatingSummary(userId: profile?.userId),
        if (mySports.isNotEmpty) ...[
          OwnProfileSportPicker(
            title: l10n.profile_section_their_sports,
            sports: mySports,
            selectedId: null,
            primaryId: profile?.primarySport,
            onSelect: (id) {
              if (id == null) return;
              openSportProfile(
                context,
                profile,
                mySports.firstWhere((s) => s.id == id),
              );
            },
          ),
          const DabblerGap.v(DabblerSpacing.space8),
        ],
      ],
    ];
  }

  void _scrollToFeed() => _layout.currentState?.showFeed();

  // ── Actions ──────────────────────────────────────────────────────────

  Widget _buildActionButtons(BuildContext context) {
    final myProfileId = ref
        .watch(myProfileIdProvider)
        .maybeWhen(data: (v) => v, orElse: () => null);
    // The profile on screen: counters, follow state and follow actions all
    // reference this one profiles.id.
    final visited = ref.watch(visitedProfileControllerProvider(visitedKey));
    final targetProfileId = visited.profile?.id;
    final targetAuthUserId = visited.profile?.userId;
    final flags = ref.watch(profileMessageActionFlagsProvider);
    final bool messageOn = flags.messaging && flags.direct;

    return ProfileActionButtons(
      follow: (myProfileId == null || targetProfileId == null)
          ? DabblerButton(
              metrics: DabblerFeedMetrics.drawn,
              label: AppLocalizations.of(context).user_profile_btn_loading,
              tone: DabblerButtonTone.outlined,
              loading: true,
              fullWidth: true,
            )
          : _buildFollowButton(
              context,
              myProfileId: myProfileId,
              targetProfileId: targetProfileId,
            ),
      // KAN-557: the Message action draws nothing unless the messaging and
      // direct-message flags are on, so the gap goes with it.
      message: messageOn
          ? ProfileMessageAction(
              targetAuthUserId: targetAuthUserId,
              label: _hasFrame(visited.profile)
                  ? AppLocalizations.of(context).profile_partner_message
                  : null,
            )
          : null,
      // KAN-688 (cxo ruling, same as KAN-689): icon-only, starts nothing.
      invite: const ProfileInviteAction(),
    );
  }

  Widget _buildFollowButton(
    BuildContext context, {
    required String myProfileId,
    required String targetProfileId,
  }) {
    final l10n = AppLocalizations.of(context);
    final ids = (
      currentProfileId: myProfileId,
      targetProfileId: targetProfileId,
    );
    final isBlocked = ref
        .watch(isBlockedProvider(ids))
        .maybeWhen(data: (v) => v, orElse: () => false);

    if (isBlocked) {
      return DabblerButton(
        metrics: DabblerFeedMetrics.drawn,
        label: l10n.user_profile_btn_unblock,
        icon: 'slash',
        tone: DabblerButtonTone.destructive,
        fullWidth: true,
        onPressed: unblockUser,
      );
    }

    final isFollowing = ref
        .watch(isFollowingProvider(ids))
        .maybeWhen(data: (v) => v, orElse: () => false);

    if (isFollowing) {
      return DabblerButton(
        metrics: DabblerFeedMetrics.drawn,
        label: l10n.user_profile_btn_following,
        icon: 'user-tick',
        tone: DabblerButtonTone.outlined,
        fullWidth: true,
        onPressed: () => toggleFollow(
          myProfileId: myProfileId,
          targetProfileId: targetProfileId,
          currentlyFollowing: true,
        ),
      );
    }

    return DabblerButton(
      metrics: DabblerFeedMetrics.drawn,
      label: l10n.user_profile_btn_follow,
      leadingWidget: const DabblerIcon(
        'add',
        weight: DabblerIconWeight.bold,
        size: DabblerSizing.iconSm,
      ),
      tone: DabblerButtonTone.primary,
      fullWidth: true,
      onPressed: () => toggleFollow(
        myProfileId: myProfileId,
        targetProfileId: targetProfileId,
        currentlyFollowing: false,
      ),
    );
  }
}
