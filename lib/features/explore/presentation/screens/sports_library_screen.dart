import 'package:dabbler/core/utils/sport_keys.dart';
import 'package:dabbler/core/errors/error_text.dart';
import 'package:dabbler/widgets/load_error.dart';
import 'package:dabbler/core/utils/clock_format.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:dabbler/utils/transitions/page_transitions.dart'
    show FramedPageRoute;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dabbler/features/explore/presentation/screens/sports_history_screen.dart'
    show pastGamesProvider;
import 'package:dabbler/features/games/presentation/screens/join_game/game_detail_screen.dart';
import 'package:dabbler/features/venues/presentation/screens/venue_detail_screen.dart';
import 'package:dabbler/features/venues/providers.dart' as venues_providers;
import 'package:dabbler/utils/helpers/date_formatter.dart';
import 'package:dabbler/features/sports/presentation/widgets/sport_page_link.dart';
import 'package:dabbler/l10n/app_localizations.dart';

/// "My Sports" library (History / Bookmarks). Reached from the Explore header
/// and the venues screen. No design frame: design-system defaults in the same
/// structure.
class SportsLibraryScreen extends StatefulWidget {
  const SportsLibraryScreen({super.key, this.initialTabIndex = 0});

  /// 0 = History, 1 = Bookmarks
  final int initialTabIndex;

  @override
  State<SportsLibraryScreen> createState() => _SportsLibraryScreenState();
}

const EdgeInsetsDirectional _gutter = EdgeInsetsDirectional.symmetric(
  horizontal: DabblerSpacing.space6,
);

class _SportsLibraryScreenState extends State<SportsLibraryScreen> {
  late int _selectedIndex;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialTabIndex.clamp(0, 1);
  }

  @override
  Widget build(BuildContext context) {
    // One layout at every width (the Material adaptive-scaffold rail wrapper
    // is not a DS component).
    return DabblerPageLayout(
      type: DabblerPageType.feed,
      topBar: DabblerNavigationTopBar.titled(
        title: AppLocalizations.of(context).sports_prefs_my_sports,
        backLabel: AppLocalizations.of(context).auth_back,
        onBack: () => Navigator.of(context).maybePop(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: _gutter,
            child: DabblerTabs(
              variant: DabblerTabsVariant.segmented,
              fullWidth: true,
              value: '$_selectedIndex',
              onChanged: (id) {
                final newIndex = int.parse(id);
                if (_selectedIndex != newIndex) {
                  setState(() {
                    _selectedIndex = newIndex;
                  });
                }
              },
              items: [
                DabblerTabItem(
                  id: '0',
                  label: AppLocalizations.of(context).tab_history,
                  icon: const DabblerIcon('clock', size: DabblerSizing.iconSm),
                ),
                DabblerTabItem(
                  id: '1',
                  label: AppLocalizations.of(context).tab_bookmarks,
                  icon: const DabblerIcon(
                    'bookmark',
                    size: DabblerSizing.iconSm,
                  ),
                ),
              ],
            ),
          ),
          const DabblerGap.v(DabblerSpacing.space3),
          Expanded(
            child: IndexedStack(
              index: _selectedIndex,
              children: const [_SportsHistoryTab(), _VenueBookmarksTab()],
            ),
          ),
        ],
      ),
    );
  }
}

class _SportsHistoryTab extends ConsumerStatefulWidget {
  const _SportsHistoryTab();

  @override
  ConsumerState<_SportsHistoryTab> createState() => _SportsHistoryTabState();
}

class _SportsHistoryTabState extends ConsumerState<_SportsHistoryTab> {
  String? _selectedSport;

  static const List<String> _sports = [
    'All',
    'Football',
    'Cricket',
    'Padel',
    'Basketball',
    'Volleyball',
  ];

  @override
  Widget build(BuildContext context) {
    final colors = DabblerColors.of(context);
    final pastGamesAsync = ref.watch(pastGamesProvider);

    return Column(
      children: [
        DabblerRailArrows(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: _gutter,
            child: Row(
              children: [
                for (final sport in _sports) ...[
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      end: DabblerSpacing.space2,
                    ),
                    child: DabblerChip(
                      label: sport,
                      selected:
                          _selectedSport == sport ||
                          (_selectedSport == null && sport == 'All'),
                      leadingIcon: sport == 'All'
                          ? null
                          : DabblerSportIcon.fromKey(
                              designSportKey(sport) ?? '',
                              size: DabblerSizing.iconInline,
                            ),
                      onTap: () {
                        setState(() {
                          _selectedSport = sport == 'All' ? null : sport;
                        });
                      },
                    ),
                  ),
                  if (_selectedSport != null && _selectedSport == sport)
                    SportPageLink(sportName: sport),
                ],
              ],
            ),
          ),
        ),
        const DabblerGap.v(DabblerSpacing.space3),
        Expanded(
          child: pastGamesAsync.when(
            skipError: isConnectionError(pastGamesAsync.error),
            loading: () => const Center(child: DabblerSpinner()),
            error: (error, _) => LoadError(
              error: error,
              title: AppLocalizations.of(context).games_history_failed,
              onRetry: () => ref.refresh(pastGamesProvider),
            ),
            data: (allGames) {
              final filteredGames = _selectedSport == null
                  ? allGames
                  : allGames
                        .where(
                          (g) =>
                              canonicalSportKey(g.sport) ==
                              canonicalSportKey(_selectedSport),
                        )
                        .toList();

              if (filteredGames.isEmpty) {
                return const DabblerEmptyState(
                  icon: 'clock',
                  title: 'No history yet',
                  text: 'Completed games will appear here',
                  size: DabblerEmptyStateSize.page,
                );
              }

              return ListView.separated(
                padding: _gutter,
                itemCount: filteredGames.length,
                separatorBuilder: (_, __) =>
                    const DabblerGap.v(DabblerSpacing.space3),
                itemBuilder: (context, index) {
                  final game = filteredGames[index];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DabblerCardEventMedium(
                        title: game.title,
                        sport: DabblerSport.fromKey(
                          designSportKey(game.sport) ?? '',
                        ),
                        dateTime:
                            '${DateFormatter.formatDate(game.scheduledDate)} • ${localeClockFromHm(context, game.startTime)} - ${localeClockFromHm(context, game.endTime)}',
                        location: game.venueName ?? 'Venue TBD',
                        onTap: () {
                          Navigator.of(context).push(
                            FramedPageRoute(
                              pageType: DabblerPageType.details,
                              builder: (_) => GameDetailScreen(gameId: game.id),
                            ),
                          );
                        },
                      ),
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          start: DabblerSpacing.space2,
                          top: DabblerSpacing.space1,
                        ),
                        child: Row(
                          children: [
                            DabblerIcon(
                              'people',
                              size: DabblerSizing.iconInline,
                              color: colors.brandPrimary,
                            ),
                            const DabblerGap.h(DabblerSpacing.space1),
                            DabblerText(
                              '${game.sport} · ${game.currentPlayers}/${game.maxPlayers} players',
                              style: DabblerType.caption1,
                              tone: DabblerTextTone.secondary,
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _VenueBookmarksTab extends ConsumerWidget {
  const _VenueBookmarksTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoritesAsync = ref.watch(
      venues_providers.favoriteVenuesForCurrentUserProvider,
    );

    return favoritesAsync.when(
      skipError: isConnectionError(favoritesAsync.error),
      loading: () => const Center(child: DabblerSpinner()),
      error: (error, _) => LoadError(
        error: error,
        title: AppLocalizations.of(context).fav_load_failed,
        onRetry: () => ref.invalidate(
          venues_providers.favoriteVenuesForCurrentUserProvider,
        ),
      ),
      data: (venues) {
        if (venues.isEmpty) {
          return const DabblerEmptyState(
            icon: 'bookmark',
            title: 'No bookmarks yet',
            text: 'Tap the bookmark on a venue to save it here',
            size: DabblerEmptyStateSize.page,
          );
        }

        return ListView.separated(
          padding: _gutter,
          itemCount: venues.length,
          separatorBuilder: (_, __) =>
              const DabblerGap.v(DabblerSpacing.space3),
          itemBuilder: (context, index) {
            final venue = venues[index];

            final location = venue.state.isNotEmpty
                ? '${venue.state}, ${venue.city}'
                : '${venue.city}, ${venue.country}';

            return DabblerCardEventMedium(
              title: venue.name,
              location: location,
              onTap: () {
                Navigator.of(context).push(
                  FramedPageRoute(
                    pageType: DabblerPageType.details,
                    builder: (_) => VenueDetailScreen(venueId: venue.id),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}
