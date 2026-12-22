// KAN-1090: the Play tab. A player opens the app to play their sport, so games
// and meetups are one list, ordered by start time, under one set of filters.
// No "game"/"meetup" tag: each row keeps its own card.

import 'package:dabbler/core/config/feature_flags.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_refresh.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_scaffold.dart';
import 'package:dabbler/features/games/presentation/providers/nearby_games_provider.dart';
import 'package:dabbler/features/games/presentation/utils/favourite_toast.dart';
import 'package:dabbler/features/location/presentation/active_location_label.dart';
import 'package:dabbler/features/location/presentation/set_location_when_denied.dart';
import 'package:dabbler/features/location/presentation/widgets/home_location_picker_sheet.dart';
import 'package:dabbler/features/location/providers/active_location_provider.dart';
import 'package:dabbler/features/meetups/domain/models/meetup_models.dart';
import 'package:dabbler/features/meetups/presentation/widgets/meetup_formatters.dart';
import 'package:dabbler/features/play/presentation/providers/play_filters.dart';
import 'package:dabbler/features/play/presentation/widgets/play_filter_sheet.dart';
import 'package:dabbler/features/play/presentation/widgets/play_list_body.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/providers.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// One sport chip of the Play tab: the union of game and meetup sports.
class PlaySportTab {
  const PlaySportTab({
    required this.id,
    required this.label,
    required this.games,
    required this.meetups,
  });
  final String id;
  final String label;

  /// Whether this sport has a games list and a meetups list.
  final bool games;
  final bool meetups;
}

/// The union of [gameSports] and [meetupSports] by id, games first.
List<PlaySportTab> unionPlaySports({
  required List<({String id, String label})> gameSports,
  required List<({String id, String label})> meetupSports,
}) {
  final meetupIds = {for (final s in meetupSports) s.id};
  final gameIds = {for (final s in gameSports) s.id};
  return <PlaySportTab>[
    for (final s in gameSports)
      PlaySportTab(
        id: s.id,
        label: s.label,
        games: true,
        meetups: meetupIds.contains(s.id),
      ),
    for (final s in meetupSports)
      if (!gameIds.contains(s.id))
        PlaySportTab(id: s.id, label: s.label, games: false, meetups: true),
  ];
}

class PlayScreen extends ConsumerWidget {
  const PlayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final mine = ref.watch(mySportsNowProvider);
    final wantsGames = mine.showsGames;
    // QA KAN-1090: Play is the one listing that replaced the gated Meetups
    // tab, so its meetups no longer hide behind `showsMeetups`. A viewer
    // whose sports are all challenge sports (e.g. Padel + Football) saw no
    // meetups at all, and "Browse all sports" could not bring them back.
    // Their meetup sports fall back to the whole catalogue (`scope`).
    const wantsMeetups = FeatureFlags.enableMeetups;
    final gameCat = wantsGames
        ? ref.watch(activeChallengeSportsByProfileCountryProvider)
        : const AsyncValue<List<Sport>>.data(<Sport>[]);
    final meetupCat = wantsMeetups
        ? ref.watch(meetupSportsProvider)
        : const AsyncValue<List<MeetupSport>>.data(<MeetupSport>[]);

    if ((gameCat.isLoading && !gameCat.hasValue) ||
        (meetupCat.isLoading && !meetupCat.hasValue)) {
      return const DabblerPage(body: Center(child: DabblerSpinner()));
    }
    if (!gameCat.hasValue && !meetupCat.hasValue) {
      return DabblerPage(
        body: Center(
          child: DabblerEmptyState.error(
            title: l.listing_load_sports_failed,
            retryLabel: l.feed_retry,
            onRetry: () {
              ref.invalidate(activeChallengeSportsByProfileCountryProvider);
              ref.invalidate(meetupSportsProvider);
            },
          ),
        ),
      );
    }

    final gCatalogue = gameCat.valueOrNull ?? const <Sport>[];
    final mCatalogue = meetupCat.valueOrNull ?? const <MeetupSport>[];
    final gSports = mine.scope(
      gCatalogue,
      SportSection.games,
      (s) => s.id,
      browseAll: ref.watch(browseAllSportsProvider(SportSection.games)),
    );
    final mSports = mine.scope(
      mCatalogue,
      SportSection.meetups,
      (s) => s.id,
      browseAll: ref.watch(browseAllSportsProvider(SportSection.meetups)),
    );
    final tabs = unionPlaySports(
      gameSports: [
        for (final s in gSports) (id: s.id, label: s.localizedName(context)),
      ],
      meetupSports: [
        for (final s in mSports) (id: s.id, label: meetupSportName(context, s)),
      ],
    );
    return _PlayTabs(
      key: ValueKey(tabs.map((t) => t.id).join()),
      tabs: tabs,
      gameSports: gSports,
      includeGames: wantsGames && gameCat.hasValue,
      includeMeetups: wantsMeetups && meetupCat.hasValue,
      gameScopeNames: gSports.length < gCatalogue.length
          ? {for (final s in gSports) s.nameEn.toLowerCase()}
          : null,
      meetupScopeIds: mSports.length < mCatalogue.length
          ? {for (final s in mSports) s.id}
          : null,
      hasMoreSports:
          (wantsGames &&
              mine.hasMore(gCatalogue, SportSection.games, (s) => s.id)) ||
          (wantsMeetups &&
              mine.hasMore(mCatalogue, SportSection.meetups, (s) => s.id)),
    );
  }
}

class _PlayTabs extends ConsumerWidget {
  const _PlayTabs({
    super.key,
    required this.tabs,
    required this.gameSports,
    required this.includeGames,
    required this.includeMeetups,
    this.gameScopeNames,
    this.meetupScopeIds,
    required this.hasMoreSports,
  });

  final List<PlaySportTab> tabs;
  final List<Sport> gameSports;
  final bool includeGames;
  final bool includeMeetups;
  final Set<String>? gameScopeNames;
  final Set<String>? meetupScopeIds;
  final bool hasMoreSports;

  bool _browseAll(WidgetRef ref) =>
      ref.watch(browseAllSportsProvider(SportSection.games)) ||
      ref.watch(browseAllSportsProvider(SportSection.meetups));

  void _setBrowseAll(WidgetRef ref, bool on) {
    ref.read(browseAllSportsProvider(SportSection.games).notifier).state = on;
    ref.read(browseAllSportsProvider(SportSection.meetups).notifier).state = on;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(
      listingChangeFeedProvider(
        ListingChangeSignalArgs('play', () async {
          ref.invalidate(nearbyGamesProvider);
          ref.invalidate(meetupListProvider);
        }),
      ),
    );
    final l = AppLocalizations.of(context);
    final loc = ref.watch(activeLocationProvider).valueOrNull;
    final denied = activeLocationNeedsManualChange(loc);
    final active = playActiveFilters(context, ref);
    final browseAll = _browseAll(ref);
    void openFilters() => showPlayFilterSheet(context, ref);

    String? sportLabel(String? name) {
      if (name == null) return null;
      for (final s in gameSports) {
        if (s.nameEn.toLowerCase() == name.toLowerCase()) {
          return s.localizedName(context);
        }
      }
      return null;
    }

    return SetLocationWhenDenied(
      child: DabblerPage(
        body: ListingScaffold(
          head: DabblerListingHead.tint,
          header: DabblerPageHeader(
            safeArea: false,
            contentPadding: DabblerPageHeader.listingPadding,
            title: l.nav_play,
            locationLabel: activeLocationLabel(l, loc),
            onLocationPressed: () => denied
                ? showSetLocationDrawer(context)
                : HomeLocationPickerSheet.show(context),
            actions: <DabblerPageHeaderAction>[
              if (hasMoreSports && !browseAll)
                DabblerPageHeaderAction(
                  icon: 'global',
                  semanticLabel: l.sports_browse_all,
                  onPressed: () => _setBrowseAll(ref, true),
                ),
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
              DabblerPageHeaderAction(
                icon: 'filter',
                semanticLabel: l.listing_filters,
                onPressed: openFilters,
                count: active.length,
              ),
            ],
          ),
          tabs: <DabblerTabItem>[
            DabblerTabItem(id: 'all', label: l.listing_all_sports),
            for (final t in tabs) DabblerTabItem(id: t.id, label: t.label),
          ],
          filters: <DabblerFilterRailItem>[
            if (browseAll)
              DabblerFilterRailItem(
                label: l.listing_all_sports,
                removeSemanticLabel: l.sports_show_mine,
                onRemove: () => _setBrowseAll(ref, false),
              ),
            ...active,
          ],
          clearAllLabel: l.listing_clear_all,
          onClearAll: () => resetPlayFilters(ref),
          onFiltersTap: openFilters,
          filtersTapSemanticLabel: l.listing_filters_open,
          pages: <Widget>[
            PlayListBody(
              sportId: null,
              includeGames: includeGames,
              includeMeetups: includeMeetups,
              gameScopeNames: gameScopeNames,
              meetupScopeIds: meetupScopeIds,
              sportLabel: sportLabel,
              onChangeFilters: openFilters,
            ),
            for (final t in tabs)
              PlayListBody(
                sportId: t.id,
                includeGames: includeGames && t.games,
                includeMeetups: includeMeetups && t.meetups,
                sportLabel: sportLabel,
                onChangeFilters: openFilters,
              ),
          ],
        ),
      ),
    );
  }
}
