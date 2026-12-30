import 'package:dabbler/core/errors/error_text.dart';
import 'package:dabbler/widgets/load_error.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_filter_item.dart';
import 'package:dabbler/features/location/presentation/active_location_label.dart';
import 'package:dabbler/core/feedback/shell_action_area_host.dart';
import 'package:dabbler/features/location/presentation/set_location_when_denied.dart';
import 'package:dabbler/features/games/presentation/utils/favourite_toast.dart';
import 'dart:async';

import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/explore/presentation/widgets/games_map_view.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_parts.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_refresh.dart';
import 'package:dabbler/features/games/data/models/nearby_game_model.dart';
import 'package:dabbler/features/games/presentation/providers/games_following_provider.dart';
import 'package:dabbler/features/games/presentation/providers/nearby_games_provider.dart';
import 'package:dabbler/features/games/presentation/utils/games_listing_copy.dart';
import 'package:dabbler/features/games/presentation/widgets/games_listing_card.dart';
import 'package:dabbler/features/location/domain/models/nearby_sort_order.dart';
import 'package:dabbler/features/location/presentation/widgets/home_location_picker_sheet.dart';
import 'package:dabbler/features/location/presentation/widgets/nearby_filter_chips.dart';
import 'package:dabbler/features/location/providers/active_location_provider.dart';
import 'package:dabbler/features/location/providers/listing_city.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_scaffold.dart';
import 'package:dabbler/features/explore/presentation/widgets/upcoming_rail.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/providers.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

// =============================================================================
// SCREEN — outer shell; waits for country-filtered sport list
// =============================================================================

class GamesScreen extends ConsumerWidget {
  const GamesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Only list challenge-eligible sports (sports.is_challenge_sport = true).
    final sportsAsync = ref.watch(
      activeChallengeSportsByProfileCountryProvider,
    );

    return sportsAsync.when(
      skipError: isConnectionError(sportsAsync.error),
      loading: () => const DabblerPage(body: Center(child: DabblerSpinner())),
      error: (e, _) => DabblerPage(
        body: Center(
          child: LoadError(
            error: e,
            title: AppLocalizations.of(context).listing_load_sports_failed,
            retryLabel: AppLocalizations.of(context).feed_retry,
            onRetry: () =>
                ref.invalidate(activeChallengeSportsByProfileCountryProvider),
          ),
        ),
      ),
      data: (catalogue) {
        // KAN-1052: tabs for the viewer's challenge sports only, or every
        // sport when they have none.
        final mine = ref.watch(mySportsNowProvider);
        final sports = mine.scope(catalogue, SportSection.games, (s) => s.id);
        final scoped = sports.length < catalogue.length;
        return _GamesTabScreen(
          key: ValueKey(sports.map((s) => s.id).join()),
          sports: sports,
          scopeNames: scoped
              ? {for (final s in sports) s.nameEn.toLowerCase()}
              : null,
        );
      },
    );
  }
}

// =============================================================================
// LIST FILTERS — shared by the body, the rail and the sheet footer
// =============================================================================

/// The query for [sportId] under the current nearby filter.
NearbyGamesParams _paramsFor(WidgetRef ref, String? sportId) {
  final nearbyEnabled = ref.watch(nearbyGamesFilterEnabledProvider);
  final locState = nearbyEnabled
      ? ref.watch(activeLocationProvider).valueOrNull
      : null;
  final location = locState is ActiveLocationReady ? locState.location : null;
  return (
    lat: location?.lat,
    lng: location?.lng,
    radiusMeters: location == null ? null : ref.watch(gamesRadiusProvider),
    sportId: sportId,
    sortOrder:
        ref.watch(nearbyGameSortProvider) ?? NearbySortOrder.defaultOrder,
    city: ref.watch(listingCityProvider),
  );
}

/// Whether [g] survives the list filters. Past and cancelled games never show
/// here — history lives in My Sports → History.
bool _passes(WidgetRef ref, NearbyGameModel g, DateTime now) {
  if (g.status == 'ended' || g.status == 'cancelled') return false;
  if (!ref.watch(gamesSkillFilterProvider).matches(g.minSkill, g.maxSkill)) {
    return false;
  }
  return ref.watch(gamesDateFilterProvider).matches(g.scheduledAt, now);
}

// =============================================================================
// TAB SCREEN — recreated when the sport list changes
// =============================================================================

class _GamesTabScreen extends ConsumerStatefulWidget {
  const _GamesTabScreen({super.key, required this.sports, this.scopeNames});

  final List<Sport> sports;

  /// KAN-1052: the "All" tab's sports (English names, lower case) while the
  /// viewer's sports narrow the list; null shows every sport.
  final Set<String>? scopeNames;

  @override
  ConsumerState<_GamesTabScreen> createState() => _GamesTabScreenState();
}

class _GamesTabScreenState extends ConsumerState<_GamesTabScreen> {
  // Index 0 = "All", then one tab per sport
  late final List<ScrollController> _scrollControllers;

  int get _tabCount => widget.sports.length + 1; // +1 for "All"

  @override
  void initState() {
    super.initState();
    _scrollControllers = List.generate(_tabCount, (_) => ScrollController());
  }

  @override
  void dispose() {
    for (final sc in _scrollControllers) {
      sc.dispose();
    }
    super.dispose();
  }

  // index 0 → null (all sports), index N → sport id at N-1
  String? _sportIdForTab(int index) {
    if (index == 0) return null;
    return widget.sports[index - 1].id;
  }

  void _resetFilters() {
    ref.read(nearbyGamesFilterEnabledProvider.notifier).state = false;
    ref.read(gamesDateFilterProvider.notifier).state = GamesDateFilter.any;
    ref.read(gamesSkillFilterProvider.notifier).state = GamesSkillFilter.any;
    ref.read(nearbyGameSortProvider.notifier).state = null;
  }

  void _openFilters() {
    showListingFilterSheet(
      context,
      onReset: _resetFilters,
      builder: (_) => const _GamesFilterBody(),
      footerBuilder: (_) => const _ShowGamesButton(),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    // The header's count and the applied-filters rail both follow every filter
    // that narrows the list.
    // KAN-755: a title, time, place or cancel change refetches this listing.
    ref.watch(
      listingChangeFeedProvider(
        ListingChangeSignalArgs(
          'games',
          () async => ref.invalidate(nearbyGamesProvider),
        ),
      ),
    );
    final l = AppLocalizations.of(context);
    final nearby = ref.watch(nearbyGamesFilterEnabledProvider);
    final radius = ref.watch(gamesRadiusProvider);
    final dateFilter = ref.watch(gamesDateFilterProvider);
    final skillFilter = ref.watch(gamesSkillFilterProvider);
    final sortOrder = ref.watch(nearbyGameSortProvider);
    final locState = ref.watch(activeLocationProvider).valueOrNull;
    final active = <DabblerFilterRailItem>[
      if (nearby)
        listingFilterItem(
          l,
          label: nearbyRadiusLabel(l, radius),
          onRemove: () =>
              ref.read(nearbyGamesFilterEnabledProvider.notifier).state = false,
        ),
      if (dateFilter != GamesDateFilter.any)
        listingFilterItem(
          l,
          label: _dateLabel(l, dateFilter),
          onRemove: () => ref.read(gamesDateFilterProvider.notifier).state =
              GamesDateFilter.any,
        ),
      if (skillFilter != GamesSkillFilter.any)
        listingFilterItem(
          l,
          label: _skillLabel(l, skillFilter),
          onRemove: () => ref.read(gamesSkillFilterProvider.notifier).state =
              GamesSkillFilter.any,
        ),
      // Every applied key is a chip, the sort included
      // (`Listings.2026-10-08.dc.html:2009-2021`).
      if (sortOrder != null)
        listingFilterItem(
          l,
          label: gamesSortLabel(l, sortOrder),
          onRemove: () =>
              ref.read(nearbyGameSortProvider.notifier).state = null,
        ),
    ];

    final denied = activeLocationNeedsManualChange(locState);
    final mapMode = ref.watch(gamesMapModeProvider);

    return SetLocationWhenDenied(
      child: DabblerPage(
        body: ListingScaffold(
          // The header block is the section brand tinted over the card colour
          // (`gamesHead: 'tint'` with `sectionThemes`, `Listings.dc.html:2085-2088`);
          // under the sport theme that is the sport pastel green, dark-resolved by the DS.
          head: DabblerListingHead.tint,
          mutedTabs: true,
          header: DabblerPageHeader(
            safeArea: false,
            contentPadding: DabblerPageHeader.listingPadding,
            title: AppLocalizations.of(context).nav_games,
            locationLabel: activeLocationLabel(l, locState),
            onLocationPressed: () => denied
                ? showSetLocationDrawer(context)
                : HomeLocationPickerSheet.show(context),
            actions: <DabblerPageHeaderAction>[
              // KAN-1117: the viewer's past games.
              DabblerPageHeaderAction(
                icon: 'clock',
                semanticLabel: l.games_history,
                onPressed: () => context.push(RoutePaths.gamesHistory),
              ),
              // The Favourites entry (`Listings.2026-10-08b.dc.html:96-98`).
              DabblerPageHeaderAction(
                icon: 'heart',
                semanticLabel: l.fav_title,
                onPressed: () => context.push(
                  '${RoutePaths.favourites}?tab=${FavouriteKind.game.name}',
                ),
              ),
              DabblerPageHeaderAction(
                icon: 'search-normal',
                semanticLabel: l.listing_search,
                onPressed: () => context.push(RoutePaths.socialSearch),
              ),
              // KAN-669: List (default) / Map toggle.
              DabblerPageHeaderAction(
                icon: mapMode ? 'row-vertical' : 'map',
                semanticLabel: mapMode ? l.games_view_list : l.games_view_map,
                onPressed: () =>
                    ref.read(gamesMapModeProvider.notifier).state = !mapMode,
              ),
              DabblerPageHeaderAction(
                icon: 'filter',
                semanticLabel: l.listing_filters,
                onPressed: _openFilters,
                count: active.length,
              ),
            ],
          ),
          tabs: <DabblerTabItem>[
            DabblerTabItem(id: 'all', label: l.listing_all_sports),
            for (final sport in widget.sports)
              DabblerTabItem(id: sport.id, label: sport.localizedName(context)),
          ],
          filters: active,
          clearAllLabel: l.listing_clear_all,
          onClearAll: _resetFilters,
          // The whole rail opens the sheet (`Listings.2026-10-08.dc.html:111`).
          onFiltersTap: _openFilters,
          filtersTapSemanticLabel: l.listing_filters_open,
          pages: List.generate(
            _tabCount,
            (i) => _GameTabBody(
              sports: widget.sports,
              sportId: _sportIdForTab(i),
              scopeNames: i == 0 ? widget.scopeNames : null,
              scrollController: _scrollControllers[i],
              onRetry: () {
                ref.invalidate(nearbyGamesProvider);
                ref.invalidate(myPinnedGamesProvider);
              },
              onChangeFilters: _openFilters,
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// FILTER SHEET
// =============================================================================

/// The design's groups: Distance, Date, Skill level and Sort by
/// (`Listings.2026-10-08.dc.html:1816-1823`; the price group waits for a price
/// source). Everything writes straight to its provider.
class _GamesFilterBody extends ConsumerWidget {
  const _GamesFilterBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final dateFilter = ref.watch(gamesDateFilterProvider);
    final skillFilter = ref.watch(gamesSkillFilterProvider);
    final sortOrder = ref.watch(nearbyGameSortProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: DabblerSpacing.space6,
      children: [
        DabblerFilterGroup(
          label: l.listing_group_distance,
          children: nearbyDistanceChips(
            context,
            ref,
            nearbyGamesFilterEnabledProvider,
            radiusProvider: gamesRadiusProvider,
          ),
        ),
        DabblerFilterGroup(
          label: l.listing_group_date,
          children: [
            for (final f in GamesDateFilter.values)
              if (f != GamesDateFilter.any)
                DabblerChip(
                  label: _dateLabel(l, f),
                  selected: f == dateFilter,
                  onTap: () =>
                      ref.read(gamesDateFilterProvider.notifier).state =
                          f == dateFilter ? GamesDateFilter.any : f,
                ),
          ],
        ),
        DabblerFilterGroup(
          label: l.listing_group_skill,
          children: [
            for (final f in GamesSkillFilter.values)
              if (f != GamesSkillFilter.any)
                DabblerChip(
                  label: _skillLabel(l, f),
                  selected: f == skillFilter,
                  onTap: () =>
                      ref.read(gamesSkillFilterProvider.notifier).state =
                          f == skillFilter ? GamesSkillFilter.any : f,
                ),
          ],
        ),
        DabblerFilterGroup(
          label: l.listing_group_sort,
          children: [
            for (final o in NearbySortOrder.values)
              DabblerChip(
                label: gamesSortLabel(l, o),
                selected: o == sortOrder,
                onTap: () => ref.read(nearbyGameSortProvider.notifier).state =
                    o == sortOrder ? null : o,
              ),
          ],
        ),
      ],
    );
  }
}

/// The sheet's closing action: "Show N games", N being what the "All sports"
/// list holds under the filters as they stand.
class _ShowGamesButton extends ConsumerWidget {
  const _ShowGamesButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final games = ref.watch(nearbyGamesProvider(_paramsFor(ref, null)));
    final now = DateTime.now();
    final count = games.valueOrNull?.where((g) => _passes(ref, g, now)).length;
    return DabblerButton(
      label: count == null
          ? AppLocalizations.of(context).listing_show_games_plain
          : AppLocalizations.of(context).listing_show_games(count),
      fullWidth: true,
      onPressed: () => Navigator.of(context).pop(),
    );
  }
}

// =============================================================================
// GAME TAB BODY
// =============================================================================

class _GameTabBody extends ConsumerWidget {
  const _GameTabBody({
    required this.sports,
    required this.sportId,
    this.scopeNames,
    required this.scrollController,
    required this.onRetry,
    required this.onChangeFilters,
  });

  /// The listing's sports, to show a game's sport in the viewer's language.
  final List<Sport> sports;
  final String? sportId;

  /// KAN-1052: on the "All" tab, the sports it lists; null lists every sport.
  final Set<String>? scopeNames;

  bool _inScope(NearbyGameModel g) {
    final names = scopeNames;
    if (names == null) return true;
    final n = g.sportName?.toLowerCase();
    return n != null && names.contains(n);
  }

  final ScrollController scrollController;
  final VoidCallback onRetry;
  final VoidCallback onChangeFilters;

  /// [name] (the RPC's English sport name) in the viewer's language.
  String? _sportLabel(BuildContext context, String? name) {
    if (name == null) return null;
    for (final s in sports) {
      if (s.nameEn.toLowerCase() == name.toLowerCase()) {
        return s.localizedName(context);
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    // KAN-588: the location is still settling, then no city selected: nothing
    // to list, a way to choose one.
    if (ref.watch(listingCityPendingProvider)) {
      return const ListingSkeletons(kind: DabblerListingSkeletonKind.game);
    }
    if (ref.watch(listingCityMissingProvider)) {
      return const ListingChooseCity(icon: 'game');
    }
    final params = _paramsFor(ref, sportId);
    final isFiltered = params.lat != null;

    final gamesAsync = ref.watch(nearbyGamesProvider(params));
    // Pinned section: the viewer's created/joined upcoming games,
    // independent of the location filter.
    // KAN-606: a failed refetch keeps the rows it had (valueOrNull); a first
    // load that failed has none, and is never read as "no games".
    final pinnedAsync = ref.watch(myPinnedGamesProvider(sportId));
    final pinned = pinnedAsync.valueOrNull ?? const <NearbyGameModel>[];
    final pinnedFailed = pinnedAsync.hasError && !pinnedAsync.hasValue;

    // KAN-598: the feed's pull-to-refresh on every state with a list or an
    // answer. Refetches THIS tab's query under the current filters (they are
    // untouched), and the pinned section, and waits for both, so the loader
    // turns for the real query and is dismissed on success or error. One
    // refresh at a time across the tabs.
    Future<void> refresh() =>
        ref.read(listingRefresherProvider('games')).run(() async {
          ref.invalidate(nearbyGamesProvider);
          ref.invalidate(myPinnedGamesProvider);
          await Future.wait(<Future<void>>[
            settle(ref.read(nearbyGamesProvider(params).future)),
            settle(ref.read(myPinnedGamesProvider(sportId).future)),
          ]);
          // KAN-606: the list stays; the failure is a transient toast.
          if (refreshFailedWithRows(ref.read(nearbyGamesProvider(params))) ||
              refreshFailedWithRows(ref.read(myPinnedGamesProvider(sportId)))) {
            if (context.mounted) showListingRefreshFailedToast(context);
          }
        });

    Widget failed(Object? e) => ListingError(
      error: e,
      title: l.listing_load_games_failed,
      retryLabel: l.feed_retry,
      onRetry: onRetry,
      onRefresh: refresh,
    );

    // KAN-606: a failed refetch with rows keeps them; the error answer is for
    // a list with nothing to show.
    return gamesAsync.when(
      skipError: keepsRows(gamesAsync),
      loading: () =>
          const ListingSkeletons(kind: DabblerListingSkeletonKind.game),
      error: (e, _) => failed(e),
      data: (games) {
        if (ref.watch(gamesMapModeProvider)) {
          final now = DateTime.now();
          return GamesMapView(
            games: games
                .where((g) => _inScope(g) && _passes(ref, g, now))
                .toList(),
          );
        }
        final pinnedIds = {for (final g in pinned) g.id};

        // Pinned "Upcoming" games stay visible — the filters narrow
        // discovery, not your own commitments.
        final now = DateTime.now();
        final dateFilter = ref.watch(gamesDateFilterProvider);
        final filtersActive =
            dateFilter != GamesDateFilter.any ||
            ref.watch(gamesSkillFilterProvider) != GamesSkillFilter.any;

        final listed = games
            .where((g) => !pinnedIds.contains(g.id))
            .where(_inScope)
            .where((g) => _passes(ref, g, now))
            .toList();
        // Default order is starting soonest (CEO 2026-10-08), whichever path
        // served the rows; "Nearest" keeps the server's distance order. With
        // only a city and no sort chosen the list is alphabetical (KAN-588).
        final chosenSort = ref.watch(nearbyGameSortProvider);
        if (chosenSort == null && ref.watch(listingCityOnlyProvider)) {
          listed.sort(_byTitle);
        } else if (chosenSort != NearbySortOrder.nearest) {
          listed.sort(_bySoonest);
        }
        // One "N following" fetch per set of visible cards, either data path.
        final others = watchGamesWithFollowing(ref, listed);

        // KAN-606: nothing listed and the pinned fetch failed is a failure,
        // not "no games".
        if (pinnedFailed && others.isEmpty) return failed(pinnedAsync.error);
        if (pinned.isEmpty && others.isEmpty) {
          // `Listings.2026-10-08.dc.html:211-212` whenever anything narrows
          // the list; "No games yet" only for the bare, unlocated list, which
          // the design has no frame for.
          final narrowed = filtersActive || isFiltered;
          return ListingEmpty(
            icon: 'game',
            title: narrowed
                ? l.listing_games_nearby_title
                : l.listing_games_none_title,
            text: narrowed
                ? gamesEmptyText(
                    l,
                    radiusMeters: params.radiusMeters,
                    date: dateFilter,
                  )
                : l.listing_games_none_text,
            action: DabblerButton(
              label: l.listing_change_filters,
              onPressed: onChangeFilters,
            ),
            onRefresh: refresh,
          );
        }

        const EdgeInsetsDirectional gutter = EdgeInsetsDirectional.symmetric(
          horizontal: ListingLayout.gutter,
        );
        return DabblerRefresh(
          onRefresh: refresh,
          child: ListView(
            controller: scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            // The rail bleeds to the screen edge (`margin: 0 -18px`), so the
            // gutter is per row rather than on the list.
            padding: EdgeInsetsDirectional.only(
              top: ListingLayout.listTop,
              bottom: ListingLayout.listBottom + ShellOverlayInset.of(context),
            ),
            children: [
              if (pinned.isNotEmpty) ...[
                UpcomingRow(
                  now: now,
                  items: <UpcomingEvent>[
                    for (final (i, g) in pinned.indexed)
                      UpcomingEvent(
                        id: g.id,
                        title: g.title,
                        toneIndex: i,
                        startAt: g.scheduledAt,
                        endAt: g.endAt,
                        place: g.venueName,
                        distanceMeters: g.distanceMeters,
                        onTap: () => context.push(RoutePaths.gameDetail(g.id)),
                      ),
                  ],
                ),
                const DabblerGap.v(ListingLayout.cardGap),
              ],
              for (var i = 0; i < others.length; i++) ...[
                if (i > 0) const DabblerGap.v(ListingLayout.cardGap),
                Padding(
                  padding: gutter,
                  child: GamesListingCard(
                    game: others[i],
                    sportLabel: _sportLabel(context, others[i].sportName),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

int _byTitle(NearbyGameModel a, NearbyGameModel b) {
  final int byName = a.title.toLowerCase().compareTo(b.title.toLowerCase());
  return byName != 0 ? byName : _bySoonest(a, b);
}

int _bySoonest(NearbyGameModel a, NearbyGameModel b) {
  final x = a.scheduledAt, y = b.scheduledAt;
  if (x == null) return y == null ? 0 : 1;
  if (y == null) return -1;
  return x.compareTo(y);
}

String _dateLabel(AppLocalizations l, GamesDateFilter f) => switch (f) {
  GamesDateFilter.any => l.listing_date_any,
  GamesDateFilter.today => l.listing_today,
  GamesDateFilter.tomorrow => l.listing_tomorrow,
  GamesDateFilter.thisWeek => l.listing_this_week,
  GamesDateFilter.thisWeekend => l.listing_this_weekend,
};

String _skillLabel(AppLocalizations l, GamesSkillFilter f) =>
    gamesSkillTierLabel(l, f);
