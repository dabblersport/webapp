// KAN-1090: one Play tab page — the games and meetups of one sport (or of all
// the tab's sports), fetched in parallel with the existing queries and merged
// by start time. Each row keeps its own card.

import 'package:dabbler/core/errors/error_text.dart';
import 'package:dabbler/core/feedback/shell_action_area_host.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_parts.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_refresh.dart';
import 'package:dabbler/features/games/data/models/nearby_game_model.dart';
import 'package:dabbler/features/games/presentation/providers/games_following_provider.dart';
import 'package:dabbler/features/games/presentation/providers/nearby_games_provider.dart';
import 'package:dabbler/features/games/presentation/widgets/games_listing_card.dart';
import 'package:dabbler/features/location/domain/models/nearby_sort_order.dart';
import 'package:dabbler/features/location/providers/active_location_provider.dart';
import 'package:dabbler/features/location/providers/listing_city.dart';
import 'package:dabbler/features/meetups/domain/models/meetup_models.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_filters.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_providers.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_setting.dart';
import 'package:dabbler/features/meetups/presentation/widgets/meetup_listing_card.dart';
import 'package:dabbler/features/meetups/presentation/widgets/meetup_load_more.dart';
import 'package:dabbler/features/play/presentation/providers/play_filters.dart';
import 'package:dabbler/features/play/presentation/providers/play_scope.dart';
import 'package:dabbler/features/play/presentation/providers/play_upcoming.dart';
import 'package:dabbler/features/play/presentation/widgets/play_empty_state.dart';
import 'package:dabbler/features/play/presentation/widgets/play_upcoming_row.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// The games query for [sportId] under Play's shared filters.
NearbyGamesParams playGamesParams(WidgetRef ref, String? sportId) {
  final nearby = ref.watch(playNearbyProvider);
  final nearest = ref.watch(playSortProvider) == PlaySort.nearest;
  // "Nearest" needs the viewer's location even at any distance, so every game
  // carries a distance to sort by; the radius applies only with the chip on.
  final loc = nearby || nearest
      ? ref.watch(activeLocationProvider).valueOrNull
      : null;
  final location = loc is ActiveLocationReady ? loc.location : null;
  return (
    lat: location?.lat,
    lng: location?.lng,
    radiusMeters: location == null || !nearby
        ? null
        : ref.watch(playRadiusProvider),
    sportId: sportId,
    sortOrder: ref.watch(playSortProvider) == PlaySort.nearest
        ? NearbySortOrder.nearest
        : NearbySortOrder.defaultOrder,
    city: ref.watch(listingCityProvider),
  );
}

class PlayListBody extends ConsumerWidget {
  const PlayListBody({
    super.key,
    required this.sportId,
    required this.includeGames,
    required this.includeMeetups,
    this.gameScopeNames,
    this.meetupScopeIds,
    this.sportLabel,
    this.emptySport,
    required this.onChangeFilters,
  });

  final String? sportId;
  final bool includeGames;
  final bool includeMeetups;

  /// On the "All" tab while the viewer's sports narrow it: the games' sports
  /// (English names, lower case) and the meetups' sport ids. Null lists all.
  final Set<String>? gameScopeNames;
  final Set<String>? meetupScopeIds;

  /// A game's sport (the RPC's English name) in the viewer's language.
  final String? Function(String? name)? sportLabel;
  final VoidCallback onChangeFilters;

  /// The tab's sport for its empty answer; null on the All tab.
  final PlayEmptySport? emptySport;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    if (ref.watch(listingCityPendingProvider)) {
      return const ListingSkeletons(kind: DabblerListingSkeletonKind.game);
    }
    if (ref.watch(listingCityMissingProvider)) {
      return const ListingChooseCity(icon: 'game');
    }
    final city = ref.watch(listingCityProvider);
    final cityAreas = city == null || !includeMeetups
        ? null
        : ref.watch(listingCityAreaIdsProvider(city));
    if (cityAreas != null && !cityAreas.hasValue && !cityAreas.hasError) {
      return const ListingSkeletons(kind: DabblerListingSkeletonKind.game);
    }

    final params = playGamesParams(ref, sportId);
    const empty = AsyncValue<List<Never>>.data(<Never>[]);
    final AsyncValue<List<NearbyGameModel>> gamesAsync = includeGames
        ? ref.watch(nearbyGamesProvider(params))
        : empty;
    final AsyncValue<List<MeetupListItem>> meetupsAsync = includeMeetups
        ? ref.watch(meetupListProvider(sportId))
        : empty;

    Future<void> refresh() => ref.read(listingRefresherProvider('play')).run(
      () async {
        if (includeGames) ref.invalidate(nearbyGamesProvider);
        if (includeMeetups) ref.invalidate(meetupListProvider);
        ref.invalidate(myPinnedGamesProvider);
        ref.invalidate(myUpcomingMeetupsProvider);
        await Future.wait(<Future<void>>[
          settle(ref.read(myPinnedGamesProvider(sportId).future)),
          settle(ref.read(myUpcomingMeetupsProvider(sportId).future)),
          if (includeGames)
            settle(ref.read(nearbyGamesProvider(params).future)),
          if (includeMeetups)
            settle(ref.read(meetupListProvider(sportId).future)),
        ]);
        final failed =
            (includeGames &&
                refreshFailedWithRows(ref.read(nearbyGamesProvider(params)))) ||
            (includeMeetups &&
                refreshFailedWithRows(ref.read(meetupListProvider(sportId))));
        if (failed && context.mounted) showListingRefreshFailedToast(context);
      },
    );

    void retry() {
      ref.invalidate(nearbyGamesProvider);
      ref.invalidate(meetupListProvider);
      if (city != null) ref.invalidate(listingCityAreaIdsProvider(city));
    }

    // The viewer's own coming games and meetups stand over the list, whatever
    // the filters; they are not listed again below (KAN-1117).
    final own = ref.watch(playUpcomingProvider(sportId));
    if (own == null) {
      return const ListingSkeletons(kind: DabblerListingSkeletonKind.game);
    }
    final ownGames = <String>{
      for (final o in own)
        if (o is PlayGame) o.id,
    };
    final ownMeetups = <String>{
      for (final o in own)
        if (o is PlayMeetup) o.id,
    };

    final games = gamesAsync.valueOrNull;
    final meetups = meetupsAsync.valueOrNull;
    if ((games == null && gamesAsync.isLoading) ||
        (meetups == null && meetupsAsync.isLoading && !meetupsAsync.hasError)) {
      return const ListingSkeletons(kind: DabblerListingSkeletonKind.game);
    }

    final now = ref.read(meetupClockProvider)();
    final date = ref.watch(playDateProvider);
    final skill = ref.watch(playSkillProvider);
    final sort = ref.watch(playSortProvider) ?? PlaySort.soonest;
    final nearby = ref.watch(playNearbyProvider);
    final meetupDistances = includeMeetups
        ? ref.watch(playMeetupDistancesProvider)
        : (distances: const <String, double>{}, complete: false);
    final distances = meetupDistances.distances;

    final listedGames = watchGamesWithFollowing(ref, <NearbyGameModel>[
      for (final g in games ?? const <NearbyGameModel>[])
        if (!ownGames.contains(g.id) &&
            playGameInScope(g, gameScopeNames) &&
            playGamePasses(g, date: date, skill: skill, now: now))
          g,
    ]);
    final scopeIds = meetupScopeIds;
    final listedMeetups = applyMeetupFilters(
      <MeetupListItem>[
        for (final m in meetups ?? const <MeetupListItem>[])
          if (!m.isCancelled &&
              !ownMeetups.contains(m.id) &&
              (scopeIds == null || scopeIds.contains(m.sportId)))
            m,
      ],
      distances: distances,
      radiusMeters: nearby ? ref.watch(playRadiusProvider) : null,
      distancesComplete: meetupDistances.complete,
      areaIds: cityAreas == null ? null : <String>{...?cityAreas.valueOrNull},
      date: meetupDateFor(date),
      indoor: ref.watch(playIndoorProvider),
      settings: includeMeetups
          ? ref.watch(meetupSettingsProvider).valueOrNull ??
                const <String, bool?>{}
          : const <String, bool?>{},
      now: now,
    );
    final pages = includeMeetups
        ? ref.watch(meetupListPagesProvider(sportId))
        : 1;
    final items = mergePlayItems(
      games: listedGames,
      meetups: listedMeetups,
      meetupDistances: distances,
      sort: sort,
      meetupsHaveMore: meetups != null && meetupListHasMore(meetups, pages),
    );

    final failures = <Object?>[
      if (gamesAsync.hasError && games == null) gamesAsync.error,
      if (meetupsAsync.hasError && meetups == null) meetupsAsync.error,
      if (cityAreas != null && !cityAreas.hasValue) cityAreas.error,
    ];
    if (items.isEmpty && failures.isNotEmpty) {
      return ListingError(
        error: failures.firstWhere(
          isConnectionError,
          orElse: () => failures.first,
        ),
        title: l.play_load_failed,
        retryLabel: l.feed_retry,
        onRetry: retry,
        onRefresh: refresh,
      );
    }
    if (items.isEmpty) {
      final filtersActive =
          date != GamesDateFilter.any ||
          nearby ||
          ref.watch(playSortProvider) != null ||
          skill != GamesSkillFilter.any ||
          ref.watch(playIndoorProvider) != null;
      final kind = playEmptyKind(
        filtersActive: filtersActive,
        sportId: sportId,
      );
      return PlayEmpty(
        kind: kind,
        above: own.isEmpty ? null : PlayUpcomingRow(items: own, now: now),
        sport: emptySport,
        onCreate: playCreateAction(context, ref, emptySport?.id ?? sportId),
        onClearFilters: () => resetPlayFilters(ref),
        onRefresh: refresh,
      );
    }

    const gutter = EdgeInsetsDirectional.symmetric(
      horizontal: ListingLayout.gutter,
    );
    final settings = includeMeetups
        ? ref.watch(meetupSettingsProvider).valueOrNull ??
              const <String, bool?>{}
        : const <String, bool?>{};
    return DabblerRefresh(
      onRefresh: refresh,
      child: DabblerCardGridBuilder(
        builder: (context, columns) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsetsDirectional.only(
            top: ListingLayout.listTop,
            bottom: ListingLayout.listBottom + ShellOverlayInset.of(context),
          ),
          children: <Widget>[
            if (own.isNotEmpty) ...<Widget>[
              PlayUpcomingRow(items: own, now: now),
              const DabblerGap.v(ListingLayout.cardGap),
            ],
            for (final row in listingCardRows(
              columns: columns,
              gap: ListingLayout.cardGap,
              cards: <Widget>[
                for (final item in items)
                  switch (item) {
                    PlayGame(:final game) => GamesListingCard(
                      game: game,
                      sportLabel: sportLabel?.call(game.sportName),
                    ),
                    PlayMeetup(:final meetup) => MeetupListingCard(
                      meetup: meetup,
                      distanceMeters: distances[meetup.id],
                      isIndoor: settings[meetup.id],
                      now: now,
                      onOpen: () =>
                          context.push(RoutePaths.meetupDetail(meetup.id)),
                    ),
                  },
              ],
            ))
              Padding(padding: gutter, child: row),
            if (includeMeetups) MeetupLoadMore(sportId: sportId),
          ],
        ),
      ),
    );
  }
}
