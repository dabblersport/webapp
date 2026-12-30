import 'package:dabbler/core/errors/error_text.dart';
import 'package:dabbler/widgets/load_error.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/profile_layout.dart';
import 'package:dabbler/features/profile/utils/persona_label.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/bench/presentation/widgets/bench_entry_points.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dabbler/features/profile/presentation/widgets/manage_sports_sheet.dart';
import 'package:dabbler/features/games/presentation/controllers/game_counts.dart';
import 'package:dabbler/features/profile/domain/models/persona_rules.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_game_counts_provider.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/contributor_games_sections.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/own_contributor_bento.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/own_profile_feed.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/own_profile_followed_sports.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/own_profile_header.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/own_profile_sport_picker.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/own_profile_stats.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/sport_profiles_sheet.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/partner/partner_profile_body.dart';
import 'package:dabbler/features/ratings/presentation/widgets/rating_summary.dart';
import 'package:dabbler/features/showup_rate/presentation/widgets/showup_rate_section.dart';
import 'package:dabbler/features/showup_rate/providers/showup_rate_providers.dart';
import '../../../../../app/app_router.dart';
import '../../providers/contributor_profile_provider.dart'
    show contributorProfileProvider;
import '../../providers/profile_providers.dart';
import '../../providers/my_posts_count_provider.dart';
import '../../providers/profile_takedown_provider.dart';
import '../../../../../utils/constants/route_constants.dart';
import 'open_sport_profile.dart';

import 'package:dabbler/features/social/providers/post_providers.dart'
    show sportsProvider;
import 'package:dabbler/features/profile/presentation/screens/settings/header_collapse.dart';
import 'package:dabbler/features/profile/presentation/screens/profile/profile_sports_loading.dart';
import 'package:dabbler/features/profile/presentation/screens/profile/profile_link_copy.dart';
import 'package:dabbler/l10n/app_localizations.dart';

export '../../providers/my_posts_count_provider.dart';
export '../../providers/profile_takedown_provider.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key, this.now});

  /// The clock the Contributor's figures and lists are cut at; tests pin it.
  final DateTime? now;

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen>
    with RouteAware, ProfileLinkCopy {
  String? _selectedSportId;

  String? _selectedProfileType; // 'player' or 'organiser'

  // Drives the top bar: the tinted bar shows no title until the identity block
  // has scrolled away, then drops to the page ground with the handle.
  final ScrollController _scroll = ScrollController();

  // Kept while a resize lays the page out anew (Web layout 4).
  final ValueNotifier<int> _feedTab = ValueNotifier<int>(0);
  final PartnerProfileView _partnerView = PartnerProfileView();
  // KAN-601: the reveal point is the identity block's measured height, with
  // hysteresis (`Profiles.dc.html:818`), not a fixed number.
  late final HeaderCollapseController _collapse;

  @override
  void initState() {
    super.initState();
    _collapse = HeaderCollapseController(_scroll);

    // Load initial data
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadProfileData();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) {
      AppRouter.routeObserver.subscribe(this, route);
    }
  }

  @override
  void dispose() {
    AppRouter.routeObserver.unsubscribe(this);
    _collapse.dispose();
    _scroll.dispose();
    _feedTab.dispose();
    super.dispose();
  }

  @override
  void didPopNext() {
    // Called when returning to this screen from another screen
    // Clear cache and refresh profile data to sync with any changes made (e.g., profile edits)
    _refreshProfileWithCacheClear();
  }

  /// Clears the profile cache and reloads fresh data from the server
  Future<void> _refreshProfileWithCacheClear() async {
    final user = ref.read(currentUserProvider);
    if (user != null) {
      // Clear the cached profile data to force a fresh fetch
      await clearProfileCache(ref, user.id);

      // Invalidate dependent providers to refresh their data
      ref.invalidate(myPostsCountProvider);
      ref.invalidate(showUpRateProvider(user.id));
      ref.invalidate(
        sportProfileHeaderProvider((userId: user.id, profileId: null)),
      );
      final shown = ref.read(profileControllerProvider).profile;
      if (shown != null) {
        if (isPartnerPersona(shown.personaType)) {
          invalidatePartnerProfile(ref, userId: user.id, profileId: shown.id);
        }
        // The games behind the stats and the lists.
        ref.invalidate(
          contributorProfileProvider((
            userId: shown.userId,
            profileId: shown.id,
          )),
        );
      }
    }
    // Load fresh profile data
    await _loadProfileData();
  }

  Future<void> _loadProfileData({String? profileType}) async {
    final profileController = ref.read(profileControllerProvider.notifier);
    final sportsController = ref.read(sportsProfileControllerProvider.notifier);
    final organiserController = ref.read(
      organiserProfileControllerProvider.notifier,
    );
    final user = ref.read(currentUserProvider);

    if (user != null) {
      // Use selected persona type, or check if activeProfileTypeProvider was
      // updated externally (e.g. from settings), then fall back to local state
      final activeType = ref.read(activeProfileTypeProvider);
      final typeToLoad = profileType ?? activeType ?? _selectedProfileType;

      // KAN-1064: start the cards alongside the profile refresh when the id
      // is already known, instead of only after the full profile fetch.
      final earlyId = earlyCardsProfileId(
        ref.read(profileControllerProvider).profile,
        user.id,
        typeToLoad,
      );
      final earlyCards = earlyId == null
          ? null
          : sportsController.loadSportsProfiles(user.id, profileId: earlyId);
      Future<void> loadCards(String id) => earlyCards != null && earlyId == id
          ? earlyCards
          : sportsController.loadSportsProfiles(user.id, profileId: id);

      await profileController.loadProfile(user.id, profileType: typeToLoad);

      final profile = ref.read(profileControllerProvider).profile;
      if (profile != null) {
        final effectiveType = profile.personaType ?? profile.profileType;
        _selectedProfileType = effectiveType;
        ref.read(activeProfileTypeProvider.notifier).state = effectiveType;

        final profileId = profile.id;
        // A Contributor holds both extensions on the one profile.
        if (effectiveType == 'organiser' ||
            personaTypeOrNull(effectiveType) == PersonaType.contributor) {
          await organiserController.loadOrganiserProfiles(
            user.id,
            profileId: profileId,
          );
        }
        if (effectiveType != 'organiser') await loadCards(profileId);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final profileState = ref.watch(profileControllerProvider);
    final sportsState = ref.watch(sportsProfileControllerProvider);
    final profile = profileState.profile;
    final profileId = profile?.id;

    final takedownAsync = profileId != null
        ? ref.watch(profileTakedownProvider(profileId))
        : const AsyncData<bool>(false);

    // On a wide window the person has a pane of their own, always in view.
    final split = ProfileLayout.isSplit(context);
    final topBar = ListenableBuilder(
      // KAN-1074 D10: also while loading.
      listenable: _collapse,
      builder: (context, _) => DabblerNavigationTopBar.titled(
        title: (profile?.username ?? '').isNotEmpty
            ? '\u200E@${profile!.username!}'
            : l10n.profile_header_fallback,
        scrollController: split ? null : _scroll,
        titleRevealOffset: split ? 0 : _collapse.revealOffset,
        heroTint: !split,
        metrics: DabblerFeedMetrics.drawn,
        onBack: () => context.canPop() ? context.pop() : context.go('/home'),
        backLabel: l10n.auth_back,
        actions: [
          DabblerNavigationAction(
            icon: 'setting-2',
            label: l10n.settings_header_title,
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
    );

    if (profileId != null &&
        takedownAsync.maybeWhen(data: (v) => v, orElse: () => false)) {
      return DabblerPageLayout(
        type: DabblerPageType.profile,
        child: Center(
          child: DabblerEmptyState(
            icon: 'close-square',
            title: l10n.profile_takedown_title,
            text: l10n.profile_takedown_body,
            size: DabblerEmptyStateSize.page,
          ),
        ),
      );
    }
    // KAN-1135: nothing to show at all, not even a saved copy.
    final Object? profileError = profileState.errorMessage;
    if (profile == null && isConnectionError(profileError)) {
      return DabblerPageLayout(
        type: DabblerPageType.profile,
        topBar: topBar,
        child: LoadError(
          error: profileError,
          title: l10n.profile_partner_load_failed,
          onRetry: _loadProfileData,
        ),
      );
    }
    // KAN-1077 D10: the takedown check never holds the page on a spinner
    // (it sat 12 s+ under load, and the swap ate an early gear tap).

    final postsAsync = ref.watch(myPostsCountProvider);
    final postsFailed =
        profileCountState(postsAsync) == ProfileCounterState.failed;
    final followingAsync = profileId == null
        ? null
        : ref.watch(followingCountProvider(profileId));
    final followersAsync = profileId == null
        ? null
        : ref.watch(followersCountProvider(profileId));

    final catalogue = ref.watch(sportsProvider);
    final allSports = catalogue.valueOrNull ?? [];
    final byId = {for (final s in allSports) s.id: s};
    // KAN-1061: My sports are the active cards (sport_profiles with
    // hidden_at IS NULL, loaded by the sports profile controller), never the
    // interests. Following (interests) is a labelled row of its own.
    // A card's `sportId` is the sport's text key (`sport_profiles.sport`,
    // e.g. "football"), not its UUID, so cards resolve by key or id.
    final byKey = {
      for (final s in allSports)
        if (s.sportKey != null) s.sportKey!.toLowerCase(): s,
    };
    final mySports = <Sport>[
      for (final key in {
        for (final p in sportsState.profiles) p.sportId.toLowerCase(),
      })
        if ((byKey[key] ?? byId[key]) case final Sport s) s,
    ];
    final followedSports = [
      for (final id in profile?.interests ?? const <String>[])
        if (byId.containsKey(id)) byId[id]!,
    ];
    final selected =
        _selectedSportId != null &&
            mySports.any((s) => s.id == _selectedSportId)
        ? mySports.firstWhere((s) => s.id == _selectedSportId)
        : null;
    final sportProfiles = sportsState.profiles;
    final shown = selected == null
        ? sportProfiles
        : sportProfiles
              .where(
                (p) =>
                    p.sportId == selected.id ||
                    p.sportId.toLowerCase() == selected.sportKey?.toLowerCase(),
              )
              .toList();
    final personaType =
        profile?.personaType ?? profile?.profileType ?? 'player';
    final sportsLoading = profileSportsLoading(sportsState, personaType);
    // KAN-1135: the cards or the catalogue they resolve against did not load.
    // Said as such, never as "no sports" or a 0.
    final Object? cardsError =
        sportsState.profiles.isEmpty && personaType != 'organiser'
        ? sportsState.errorMessage
        : null;
    final Object? sportsError = cardsError ?? firstLoadError([catalogue]);
    void retrySports() {
      if (catalogue.hasError) ref.invalidate(sportsProvider);
      if (cardsError != null && profile != null) {
        ref
            .read(sportsProfileControllerProvider.notifier)
            .loadSportsProfiles(profile.userId, profileId: profile.id);
      }
    }

    final counters = <AsyncValue<Object?>?>[
      postsAsync,
      followingAsync,
      followersAsync,
    ];
    // Without a sports picker the counters are where the sports show.
    final bool sportsInCounters =
        personaType == 'socialiser' || isPartnerPersona(personaType);
    void retryCounts() {
      if (postsAsync.hasError) ref.invalidate(myPostsCountProvider);
      if (profileId == null) return;
      if (followingAsync?.hasError ?? false) {
        ref.invalidate(followingCountProvider(profileId));
      }
      if (followersAsync?.hasError ?? false) {
        ref.invalidate(followersCountProvider(profileId));
      }
    }

    final allSub = profileAllSportsSub(context, sportProfiles, byId, mySports);
    final isContributor =
        personaTypeOrNull(personaType) == PersonaType.contributor;
    final isPartner = isPartnerPersona(personaType);
    final canOpen =
        profile?.userId != null &&
        (personaType == 'player' ||
            personaType == 'organiser' ||
            isContributor);
    // The game lists; omitted until they load, or when the read fails.
    final AsyncValue<GameCounts>? countsAsync =
        isContributor && profile?.userId != null && profileId != null
        ? ref.watch(
            profileGameCountsProvider((
              userId: profile!.userId,
              profileId: profileId,
            )),
          )
        : null;
    final GameCounts? counts = ownProfileCountsData(countsAsync);
    final bool newContributor = ownProfileIsNewContributor(countsAsync);

    // What a Contributor follows and does not play: with the figures on a wide
    // window, above Upcoming in one column.
    final List<Sport> onlyFollowed = sportsLoading
        ? const <Sport>[]
        : OwnProfileFollowedSports.onlyFollowed(
            followedSports,
            mySports.map((Sport s) => s.id),
          );
    Widget partnerBody(ProfilePart part) => PartnerProfileBody(
      userId: profile!.userId,
      profileId: profileId!,
      own: true,
      part: part,
      view: _partnerView,
      sports: sportsLoading ? null : mySports,
      primarySportId: profile.primarySport,
      interests: followedSports,
      onManageSports: () => ManageSportsSheet.show(context),
      now: widget.now,
    );

    return ProfileLayout(
      phoneColumn: true,
      topBar: topBar,
      controller: _scroll,
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      bottomPadding: DabblerSpacing.space9,
      onRefresh: _refreshProfileWithCacheClear,
      person: [
        MeasuredHeader(
          onHeight: _collapse.measure,
          child: ReloadWhenBack(
            error:
                firstLoadError(counters) ??
                (sportsInCounters ? sportsError : null),
            onReload: () {
              retryCounts();
              if (sportsInCounters && sportsError != null) retrySports();
            },
            child: OwnProfileHeader(
              profile: profile,
              posts: postsAsync.valueOrNull ?? 0,
              following: followingAsync?.valueOrNull ?? 0,
              followers: followersAsync?.valueOrNull ?? 0,
              postsState: profileCountState(postsAsync),
              followingState: profileCountState(followingAsync),
              followersState: profileCountState(followersAsync),
              sportsState: sportsError != null
                  ? ProfileCounterState.failed
                  : ProfileCounterState.data,
              onRetryCounts: () {
                retryCounts();
                if (sportsError != null) retrySports();
              },
              sportsCount: personaType == 'socialiser' ? mySports.length : null,
              partner: isPartner || isContributor,
              showPersonaBadge: !isContributor && !isPartner,
              onCopyLink: profileId == null
                  ? null
                  : () => copyOwnProfileLink(profileId),
              linkCopied: linkCopied,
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
            ),
          ),
        ),
        // KAN-706: On bench badge + line; nothing when not benched.
        const BenchProfileIndicator(),
        const DabblerGap.v(DabblerSpacing.space8),
        if (personaType != 'socialiser' && !isPartner) ...<Widget>[
          sportsLoading
              ? const ProfileSportsSkeleton()
              : sportsError != null
              ? Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: DabblerSpacing.space6,
                  ),
                  child: LoadError(
                    error: sportsError,
                    title: l10n.sports_prefs_load_failed,
                    size: DabblerEmptyStateSize.inline,
                    onRetry: retrySports,
                  ),
                )
              : OwnProfileSportPicker(
                  sports: mySports,
                  title: newContributor
                      ? l10n.profile_section_sports_you_play
                      : null,
                  selectedId: selected?.id,
                  primaryId: profile?.primarySport,
                  onSelect: (id) => setState(() => _selectedSportId = id),
                  titleOnly: newContributor && mySports.isEmpty,
                  onManage: () => ManageSportsSheet.show(context),
                ),
          const DabblerGap.v(DabblerSpacing.space8),
        ],
        if (isContributor && profileId != null && profile?.userId != null)
          OwnContributorBento(
            userId: profile!.userId,
            profileId: profileId,
            sportsCount:
                sportsLoading || allSports.isEmpty || sportsError != null
                ? null
                : mySports.length,
            selected: selected,
            now: widget.now,
            onSports: mySports.isEmpty
                ? null
                : () => showSportProfilesSheet(
                    context,
                    userId: profile.userId,
                    profileId: profileId,
                    sports: mySports,
                    onOpen: (Sport s) => openSportProfile(
                      context,
                      profile,
                      s,
                      fallbackPersona: 'player',
                    ),
                  ),
          )
        else if (isPartner && profileId != null && profile != null)
          partnerBody(split ? ProfilePart.figures : ProfilePart.all)
        else
          OwnProfileStats(
            posts: postsAsync.valueOrNull,
            postsFailed: postsFailed,
            sportsCount: mySports.length,
            // KAN-1077 D8: cards resolve to sports only with the catalogue.
            sportsLoading:
                sportsLoading || allSports.isEmpty || sportsError != null,
            gamesPlayed: sportProfiles.isEmpty
                ? (personaType == 'socialiser'
                      ? null
                      : profile?.statistics.totalGamesPlayed)
                : shown.fold<int>(0, (a, p) => a + p.gamesPlayed),
            rating: shown.isEmpty
                ? (sportProfiles.isEmpty && personaType != 'socialiser'
                      ? profile?.statistics.averageRating
                      : null)
                : shown.fold<double>(0, (a, p) => a + p.averageRating) /
                      shown.length,
            minutesPlayed: personaType == 'player'
                ? ((profile?.statistics.totalHoursPlayed ?? 0) * 60).round()
                : null,
            primarySports: sportProfiles.where((p) => p.isPrimarySport).length,
            sportsLabel: personaType == 'socialiser'
                ? l10n.profile_stat_sports_followed
                : null,
            sportsTone: personaType == 'socialiser'
                ? DabblerStatTileTone.ink
                : DabblerStatTileTone.card,
            scoped: selected != null,
            heroLabel: selected == null
                ? null
                : l10n.profile_stat_sport_matches(
                    selected.localizedName(context),
                  ),
            heroSub: selected == null
                ? (allSub.isEmpty ? null : allSub)
                : (shown.isEmpty ? null : shown.first.getSkillLevelName()),
            accent: switch (personaType) {
              'socialiser' => DabblerSportAccent.socialRamp,
              'organiser' => DabblerSportAccent.mainRamp,
              _ => DabblerSportAccent.of(
                selected == null
                    ? null
                    : OwnProfileSportPicker.sportKeyOf(selected),
              ),
            },
            // Selected sport: its personal Sport Profile. All sports: no
            // entry — KAN-852 moved the owner's All Activities (KAN-688) into
            // Home bell → Activity log.
            onOpenSport: selected != null && canOpen
                ? () => openSportProfile(
                    context,
                    profile,
                    selected,
                    fallbackPersona: 'player',
                  )
                : null,
          ),
        if (!isPartner) ...<Widget>[
          const DabblerGap.v(DabblerSpacing.space8),
          if (!isContributor)
            ShowUpRateSection(userId: profile?.userId, own: true),
          RatingSummary(userId: profile?.userId),
        ],
        if (personaType == 'socialiser') ...<Widget>[
          OwnProfileFollowedSports(sports: followedSports),
          const DabblerGap.v(DabblerSpacing.space8),
        ],
        if (split && counts != null && onlyFollowed.isNotEmpty)
          OwnProfileFollowedSports(
            sports: onlyFollowed,
            note: l10n.profile_partner_follows_note,
          ),
      ],
      content: [
        if (split && isPartner && profileId != null && profile != null)
          partnerBody(ProfilePart.content),
        if (counts != null)
          ContributorGamesSections(
            counts: counts,
            now: widget.now,
            followed: split ? const <Sport>[] : onlyFollowed,
          ),
      ],
      feed: profileId == null
          ? const Padding(
              padding: EdgeInsets.all(DabblerSpacing.space11),
              child: Center(child: DabblerSpinner()),
            )
          : OwnProfileFeed(
              profileId: profileId,
              own: true,
              partner: isPartner || isContributor,
              tab: _feedTab,
            ),
    );
  }
}
