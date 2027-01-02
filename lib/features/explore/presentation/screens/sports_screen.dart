import 'package:dabbler/core/utils/sport_short_names.dart';
import 'package:dabbler/core/errors/error_text.dart';
import 'package:dabbler/widgets/load_error.dart';
import 'package:dabbler/features/profile/utils/persona_label.dart';
import 'package:dabbler/core/utils/clock_format.dart';
import 'package:dabbler/features/profile/domain/models/persona_rules.dart';
import 'package:dabbler/utils/transitions/app_sheet_route.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_parts.dart'
    show ListingCards;
import 'package:dabbler/utils/transitions/page_transitions.dart'
    show FramedPageRoute;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:geolocator/geolocator.dart';

import 'package:dabbler/core/config/feature_flags.dart';
import 'package:dabbler/core/config/sport_filters_config.dart';
import 'package:dabbler/core/services/location_service.dart';
import 'package:dabbler/core/utils/sport_id_mapping.dart';
import 'package:dabbler/core/utils/sport_keys.dart';
import 'package:dabbler/features/explore/presentation/widgets/explore_filter_labels.dart';
import 'package:dabbler/features/explore/presentation/screens/sports_library_screen.dart';
import 'package:dabbler/features/explore/presentation/widgets/location_permission_drawer.dart';
import 'package:dabbler/core/services/location_permission_state.dart';
import 'package:dabbler/features/location/presentation/set_location_when_denied.dart';
import 'package:dabbler/features/explore/presentation/widgets/sport_specific_filters.dart';
import 'package:dabbler/features/games/presentation/controllers/venues_controller.dart'
    as vc;
import 'package:dabbler/features/games/presentation/screens/join_game/game_detail_screen.dart';
import 'package:dabbler/features/games/providers/games_providers.dart';
import 'package:dabbler/features/home/presentation/screens/main_navigation_screen.dart'
    show sportsSubTabProvider;
import 'package:dabbler/features/location/providers/location_providers.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/venues/presentation/providers/venues_with_sports_providers.dart';
import 'package:dabbler/features/venues/presentation/screens/venue_detail_screen.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler/utils/helpers/date_formatter.dart';
import 'package:dabbler/features/sports/presentation/widgets/sport_page_link.dart';
import 'package:dabbler/l10n/app_localizations.dart';

/// No design frame exists for this screen (route `/sports-explore`): it is
/// rebuilt with design-system defaults in the same structure.

const EdgeInsetsDirectional _gutter = EdgeInsetsDirectional.symmetric(
  horizontal: DabblerSpacing.space6,
);

/// A sport's DS icon from its display name ('Football' -> `football`).
Widget _sportIcon(String sport, {double size = 16, Color? color}) =>
    DabblerSportIcon.fromKey(
      designSportKey(sport) ?? '',
      size: size,
      color: color,
    );

/// KAN-1081 QA D2: a chip's sport name (English, the filter key) in the
/// viewer's language.
String _sportChipLabel(AppLocalizations l, String name) =>
    switch (name.trim().toLowerCase()) {
      'all' => l.explore_sport_all,
      'equestrian' => l.explore_sport_equestrian,
      'shooting' => l.explore_sport_shooting,
      _ => sportLabel(l, name),
    };

/// A venue card. Public API (map + onTap + isLoading) is unchanged; it renders
/// the canonical DS event card row ([DabblerCardEventMedium]).
class VenueCard extends StatelessWidget {
  final Map<String, dynamic> venue;
  final VoidCallback? onTap;
  final bool isLoading;

  const VenueCard({
    super.key,
    required this.venue,
    this.onTap,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const DabblerSkeleton.card();
    }

    final name = venue['name'] as String? ?? 'Unknown Venue';
    final area = venue['location'] as String? ?? 'Location not available';
    final sports = (venue['sports'] as List<dynamic>?)?.cast<String>() ?? [];
    final visibleSports = sports.take(2).toList();
    final overflowCount = sports.length > visibleSports.length
        ? sports.length - visibleSports.length
        : 0;
    final rating = (venue['rating'] as num?)?.toDouble() ?? 0.0;
    final isClosed = venue['isOpen'] == false;
    final distance = venue['distance'] as String? ?? '';
    final reviews =
        (venue['reviews'] as List<dynamic>?)?.cast<Map<String, dynamic>>() ??
        [];
    final showRating = reviews.length >= 3 && rating >= 3.0;

    // The design system's venue card: closed state, sports (+overflow) and
    // rating as tags, distance beside the area.
    return DabblerCardVenue(
      name: name,
      area: area,
      distance: distance.isEmpty ? null : distance,
      tags: <Widget>[
        if (isClosed)
          DabblerBadge(
            label: 'Closed',
            status: DabblerColors.of(context).status(DabblerStatusTone.error),
          ),
        if (showRating)
          DabblerCardVenue.rating(rating: rating.toStringAsFixed(1)),
        for (final sport in visibleSports)
          DabblerBadge(
            label: sportChipLabel(context, sport),
            tone: DabblerBadgeTone.warning,
          ),
        if (overflowCount > 0)
          DabblerBadge(
            label: '+$overflowCount',
            tone: DabblerBadgeTone.warning,
          ),
      ],
      onTap: onTap,
      semanticLabel: name,
    );
  }
}

class ExploreScreen extends ConsumerStatefulWidget {
  final String? initialTab;
  final Map<String, dynamic>? initialFilters;

  const ExploreScreen({super.key, this.initialTab, this.initialFilters});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  // Tab index kept in a plain int (was a Material TabController with no
  // TabBar attached: it only stored the index and synced the provider).
  int _mainTabIndex = 0;
  late LocationService _locationService;
  final ScrollController _mainScrollController = ScrollController();
  int _selectedSportIndex = 0;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _isSortAscending = true; // default sort by start date ascending

  // Filter state
  String? _selectedArea;
  DabblerSliderRange _selectedPriceRange = const DabblerSliderRange(0, 500);
  double _selectedRating = 0;
  final Set<String> _selectedAmenities = {};

  // Sport-specific filters (e.g., ball type for cricket, game type for football)
  final Map<String, dynamic> _sportSpecificFilters = {};

  // Primary sports shown in chips
  final List<Map<String, dynamic>> _sports = [
    {'name': 'Football', 'description': 'Find football games near you'},
    {'name': 'Cricket', 'description': 'Join cricket games and tournaments'},
    {'name': 'Padel', 'description': 'Discover padel courts and players'},
    {'name': 'Basketball', 'description': 'Find basketball courts and games'},
    {'name': 'Tennis', 'description': 'Discover tennis courts and games'},
    {'name': 'Badminton', 'description': 'Find badminton venues and matches'},
    {'name': 'Running', 'description': 'Explore running routes and events'},
    {'name': 'Swimming', 'description': 'Find swimming pools and sessions'},
    {'name': 'Volleyball', 'description': 'Find volleyball courts and games'},
    {'name': 'Cycling', 'description': 'Join group rides near you'},
    {'name': 'Gym', 'description': 'Find gym sessions and partners'},
    {
      'name': 'Equestrian',
      'description': 'Discover equestrian venues and activities',
    },
    {'name': 'Shooting', 'description': 'Find shooting ranges and sessions'},
  ];

  List<Map<String, dynamic>> _sportsForChips() {
    // Always show all available sports from the catalog
    return _sports;
  }

  int _safeSelectedSportIndex(int sportsLength) {
    if (sportsLength <= 0) return 0;
    if (_selectedSportIndex < 0 || _selectedSportIndex >= sportsLength) {
      return 0;
    }
    return _selectedSportIndex;
  }

  @override
  void initState() {
    super.initState();
    _locationService = LocationService();
    _locationService.addListener(_onLocationChanged);
    // If games are hidden, default to venues tab
    if (!FeatureFlags.enableGameBrowsing) {
      _mainTabIndex = 1;
    }
    _initLocation();
  }

  void _onLocationChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _initLocation() async {
    // Initialize location service (loads cache and fetches if permitted)
    await _locationService.init();
    // Check if we should show permission prompt
    await _checkLocationPermission();
  }

  /// The "Set location" drawer opens at most once per visit (KAN-526).
  bool _setLocationShown = false;

  Future<void> _checkLocationPermission() async {
    final permission = await _locationService.checkPermissionStatus();
    if (!mounted) return;
    final denied =
        permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever;
    if (!denied) return;

    // KAN-521: the OS was already asked once on this device, so asking again
    // is not possible. Offer the manual drawer instead (KAN-526).
    if (await LocationPermissionState.asked()) {
      if (!mounted || _setLocationShown || _locationService.hasLocation) {
        return;
      }
      _setLocationShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showSetLocationDrawer(context);
      });
      return;
    }

    final shouldShow = await _locationService.shouldShowLocationPrompt();
    if (!shouldShow || !mounted) return;

    // Not asked yet: the old prompt drawer, whose Allow goes through
    // LocationPermissionState.requestOnce (asks the OS at most once).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _showLocationDrawer();
    });
  }

  void _showLocationDrawer() {
    showAppSheet<void>(
      context: context,
      title: AppLocalizations.of(context).explore_enable_location,
      detent: DabblerSheetDetent.content,
      builder: (context) {
        return LocationPermissionDrawer(
          onAllowLocation: () async {
            Navigator.pop(context);
            await _locationService.saveLocationPreference('allow');
            await _locationService.fetchLocation(requestPermission: true);
          },
          onRemindLater: () async {
            Navigator.pop(context);
            await _locationService.saveLocationPreference('remind_later');
          },
          onNoThanks: () async {
            Navigator.pop(context);
            await _locationService.saveLocationPreference('never');
          },
        );
      },
    );
  }

  @override
  void dispose() {
    _locationService.removeListener(_onLocationChanged);
    _mainScrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() {
      _searchQuery = value;
    });
  }

  void _handleSortTap() {
    if (_mainTabIndex == 0 && FeatureFlags.enableGameBrowsing) {
      setState(() {
        _isSortAscending = !_isSortAscending;
      });
    } else {
      final venuesState = ref.read(venuesControllerProvider);
      final notifier = ref.read(venuesControllerProvider.notifier);
      final nextAscending = venuesState.sortBy == vc.VenueSortBy.distance
          ? !venuesState.ascending
          : true;
      notifier.updateSorting(vc.VenueSortBy.distance, ascending: nextAscending);
    }
  }

  bool _shouldShowJoinButton() {
    final profileState = ref.watch(profileControllerProvider);
    final profileType = profileState.profile?.profileType;
    final persona = personaTypeOrNull(
      profileState.profile?.personaType ?? profileType,
    );

    if (profileType == 'player' || persona == PersonaType.contributor) {
      return FeatureFlags.enablePlayerGameJoining;
    } else if (profileType == 'organiser') {
      return FeatureFlags.enableOrganiserGameJoining;
    }
    return false;
  }

  String _sortTooltip(WidgetRef ref) {
    if (_mainTabIndex == 0 && FeatureFlags.enableGameBrowsing) {
      return _isSortAscending
          ? AppLocalizations.of(context).explore_sort_soonest
          : AppLocalizations.of(context).explore_sort_latest;
    }

    final venuesState = ref.watch(venuesControllerProvider);
    final ascending = venuesState.sortBy == vc.VenueSortBy.distance
        ? venuesState.ascending
        : true;
    return ascending
        ? AppLocalizations.of(context).explore_sort_closest
        : AppLocalizations.of(context).explore_sort_farthest;
  }

  void _showFilterModal() {
    showAppSheet<void>(
      context: context,
      title: AppLocalizations.of(context).explore_filter_title,
      detent: DabblerSheetDetent.content,
      builder: (context) => _buildFiltersBottomSheetContent(),
    );
  }

  List<DabblerSelectOption<String>> _areaOptions() {
    final allAreas = ref.watch(activeAreasProvider).valueOrNull ?? [];

    // Determine the user's country from the nearest area.
    final position = _locationService.currentPosition;
    String? userCountry;
    if (position != null) {
      userCountry = ref
          .watch(
            nearestAreaProvider((
              lat: position.latitude,
              lng: position.longitude,
            )),
          )
          .valueOrNull
          ?.country;
    }

    // Filter by country when known; otherwise show all.
    final filtered = userCountry != null
        ? allAreas.where((a) => a.country == userCountry).toList()
        : allAreas;

    return [
      for (final area in filtered)
        DabblerSelectOption<String>(value: area.name, label: area.name),
    ];
  }

  Widget _buildFiltersBottomSheetContent() {
    final sports = _sportsForChips();
    final selectedIndex = _safeSelectedSportIndex(sports.length);

    return StatefulBuilder(
      builder: (context, setModalState) {
        final l = AppLocalizations.of(context);
        Widget label(String text) => DabblerText(
          text,
          style: DabblerType.subheadline,
          weight: DabblerTextWeight.semibold,
        );
        Widget caption(String text) => DabblerText(
          text,
          style: DabblerType.footnote,
          tone: DabblerTextTone.secondary,
        );

        void onSportFilter(String key, dynamic value) {
          setModalState(() {
            if (value == null || value == 'All') {
              _sportSpecificFilters.remove(key);
            } else {
              _sportSpecificFilters[key] = value;
            }
          });
        }

        final sportFilters =
            SportFiltersConfig.hasSportSpecificFilters(
              sports[selectedIndex]['name'],
            )
            ? SportSpecificFiltersFactory.create(
                sport: sports[selectedIndex]['name'],
                selectedFilters: _sportSpecificFilters,
                onFilterChanged: onSportFilter,
              )
            : null;

        // The sheet owns the inset and scrolls; the trailing gap keeps the
        // last row clear of the keyboard.
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sport-Specific Filters
            if (sportFilters != null) ...[
              sportFilters,
              const DabblerGap.v(DabblerSpacing.space5),
            ],
            // Area
            DabblerSelect<String>(
              label: l.explore_filter_area,
              placeholder: l.explore_filter_select_area,
              value: _selectedArea,
              options: _areaOptions(),
              onChanged: (value) => setModalState(() => _selectedArea = value),
            ),
            const DabblerGap.v(DabblerSpacing.space5),
            // Price Range
            label(l.explore_filter_price),
            DabblerSlider.range(
              values: _selectedPriceRange,
              min: 0,
              max: 500,
              step: 50,
              onChanged: (values) =>
                  setModalState(() => _selectedPriceRange = values),
            ),
            caption(
              l.explore_filter_price_value(
                _selectedPriceRange.low.round(),
                _selectedPriceRange.high.round(),
              ),
            ),
            const DabblerGap.v(DabblerSpacing.space5),
            // Rating
            label(l.explore_filter_min_rating),
            DabblerSlider(
              value: _selectedRating,
              min: 0,
              max: 5,
              step: 1,
              onChanged: (value) =>
                  setModalState(() => _selectedRating = value),
            ),
            caption(
              _selectedRating == 0
                  ? l.explore_filter_any_rating
                  : l.explore_filter_rating_value(
                      _selectedRating.toStringAsFixed(1),
                    ),
            ),
            const DabblerGap.v(DabblerSpacing.space5),
            // Amenities
            label(l.explore_filter_amenities),
            const DabblerGap.v(DabblerSpacing.space2),
            Wrap(
              spacing: DabblerSpacing.space2,
              runSpacing: DabblerSpacing.space2,
              children: [
                for (final amenity in const [
                  'Parking',
                  'Showers',
                  'Indoor',
                  'Outdoor',
                  'Cafeteria',
                ])
                  DabblerChip(
                    label: exploreFilterOptionLabel(l, amenity),
                    selected: _selectedAmenities.contains(amenity),
                    onTap: () {
                      setModalState(() {
                        if (!_selectedAmenities.remove(amenity)) {
                          _selectedAmenities.add(amenity);
                        }
                      });
                    },
                  ),
              ],
            ),
            const DabblerGap.v(DabblerSpacing.space8),
            Row(
              children: [
                Expanded(
                  child: DabblerButton(
                    label: AppLocalizations.of(context).listing_clear_all,
                    tone: DabblerButtonTone.text,
                    fullWidth: true,
                    onPressed: () {
                      setModalState(() {
                        _selectedArea = null;
                        _selectedPriceRange = const DabblerSliderRange(0, 500);
                        _selectedRating = 0;
                        _selectedAmenities.clear();
                        _sportSpecificFilters.clear();
                      });
                    },
                  ),
                ),
                const DabblerGap.h(DabblerSpacing.space3),
                Expanded(
                  child: DabblerButton(
                    label: l.explore_filter_apply,
                    fullWidth: true,
                    onPressed: () {
                      setState(() {
                        // Apply filters
                      });
                      Navigator.of(context).pop();
                    },
                  ),
                ),
              ],
            ),
            const DabblerGap.v(DabblerSpacing.space4),
            SizedBox(height: MediaQuery.viewInsetsOf(context).bottom),
          ],
        );
      },
    );
  }

  Future<void> _handleRefresh() async {
    if (_mainTabIndex == 0 && FeatureFlags.enableGameBrowsing) {
      final _ = await ref.refresh(publicGamesProvider.future);
    } else {
      await ref.read(venuesControllerProvider.notifier).refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Sync shared sub-tab provider → local tab index (driven by nav bar)
    final externalSubTab = ref.watch(sportsSubTabProvider);
    if (_mainTabIndex != externalSubTab) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _mainTabIndex != externalSubTab) {
          setState(() {
            _mainTabIndex = externalSubTab;
          });
        }
      });
    }

    // One layout at every width (the Material adaptive-scaffold rail wrapper
    // is not a DS component; the app shell owns wide navigation).
    return DabblerPageLayout(
      type: DabblerPageType.cards,
      child: DabblerRefresh(
        onRefresh: _handleRefresh,
        child: CustomScrollView(
          controller: _mainScrollController,
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            const DabblerGap.sliver(DabblerSpacing.space2),
            // ── Header ──
            SliverToBoxAdapter(child: _buildHeader()),
            // ── Search row ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsetsDirectional.only(
                  top: DabblerSpacing.space3,
                ),
                child: _buildSearchRow(),
              ),
            ),
            // ── Sports chips ──
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsetsDirectional.only(
                  top: DabblerSpacing.space3,
                  bottom: DabblerSpacing.space3,
                ),
                child: _buildSportsChips(),
              ),
            ),
            SliverToBoxAdapter(
              child: (_mainTabIndex == 0 && FeatureFlags.enableGameBrowsing)
                  ? _buildGamesTabContent()
                  : _buildVenuesTabContent(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGamesTabContent() {
    final publicGamesAsync = publicGamesProvider;
    final sports = _sportsForChips();
    final selectedIndex = _safeSelectedSportIndex(sports.length);

    return Padding(
      padding: _gutter,
      child: Consumer(
        builder: (context, ref, child) {
          final gamesAsync = ref.watch(publicGamesAsync);

          return gamesAsync.when(
            skipError: isConnectionError(gamesAsync.error),
            data: (allGames) {
              // Filter by sport (or show all when 'All' is selected)
              final selectedSportName =
                  (sports[selectedIndex]['name'] as String).toLowerCase();
              final sportFilteredGames = selectedSportName == 'all'
                  ? allGames
                  : allGames
                        .where(
                          (game) =>
                              canonicalSportKey(game.sport) ==
                              canonicalSportKey(selectedSportName),
                        )
                        .toList();

              // Filter out past games - only show upcoming games
              final now = DateTime.now();
              final upcomingGames = sportFilteredGames.where((game) {
                final gameStartTime = game.getScheduledStartDateTime();
                return gameStartTime.isAfter(now);
              }).toList();

              // Filter by search query if any
              final searchFilteredGames = _searchQuery.isEmpty
                  ? upcomingGames
                  : upcomingGames.where((game) {
                      return game.title.toLowerCase().contains(
                            _searchQuery.toLowerCase(),
                          ) ||
                          game.description.toLowerCase().contains(
                            _searchQuery.toLowerCase(),
                          );
                    }).toList();

              // Sort by scheduled start date by default; toggle via sort icon
              searchFilteredGames.sort(
                (a, b) => _isSortAscending
                    ? a.scheduledDate.compareTo(b.scheduledDate)
                    : b.scheduledDate.compareTo(a.scheduledDate),
              );

              if (searchFilteredGames.isEmpty) {
                return DabblerEmptyState(
                  icon: 'game',
                  title: AppLocalizations.of(context).explore_no_games(
                    _sportChipLabel(
                      AppLocalizations.of(context),
                      sports[selectedIndex]['name'] as String,
                    ),
                  ),
                  text: AppLocalizations.of(context).explore_no_games_hint,
                );
              }

              return Padding(
                padding: const EdgeInsetsDirectional.only(
                  bottom: DabblerSpacing.space3,
                ),
                child: ListingCards(
                  gap: DabblerSpacing.space3,
                  cards: [
                    for (final game in searchFilteredGames)
                      _buildGameCard(game),
                  ],
                ),
              );
            },
            loading: () => const Padding(
              padding: EdgeInsetsDirectional.all(DabblerSpacing.space6),
              child: Center(child: DabblerSpinner()),
            ),
            error: (error, stack) => LoadError(
              error: error,
              title: AppLocalizations.of(context).listing_load_games_failed,
              size: DabblerEmptyStateSize.inline,
              onRetry: () => ref.refresh(publicGamesAsync),
            ),
          );
        },
      ),
    );
  }

  void _openGame(String gameId) {
    Navigator.of(context).push(
      FramedPageRoute(
        pageType: DabblerPageType.details,
        builder: (context) => GameDetailScreen(gameId: gameId),
      ),
    );
  }

  Widget _buildGameCard(game) {
    return DabblerCardEventMedium(
      title: game.title as String,
      sport: DabblerSport.fromKey(designSportKey(game.sport as String) ?? ''),
      dateTime:
          '${DateFormatter.formatDate(game.scheduledDate)} • ${localeClockFromHm(context, game.startTime as String)} - ${localeClockFromHm(context, game.endTime as String)}',
      location: game.venueName ?? 'Venue TBD',
      onTap: () => _openGame(game.id as String),
      // The card's listing slots (DS gaps 6): players with the sport,
      // skill and time-from-now line under the bar, and Join.
      progress: DabblerCardEventPlayers(
        label: '${game.currentPlayers}/${game.maxPlayers}',
        joined: game.currentPlayers as int,
        capacity: game.maxPlayers as int,
        note:
            '${game.sport} · ${game.skillLevel} · ${_getTimeFromNow(game.scheduledDate)}',
      ),
      // Only show Join button for players with permission; it opens
      // the game detail to join.
      action: _shouldShowJoinButton()
          ? DabblerCardEventListing.joinButton(
              label: AppLocalizations.of(context).sfx_join,
              onPressed: () => _openGame(game.id as String),
            )
          : null,
    );
  }

  String _getTimeFromNow(DateTime scheduledDate) {
    final now = DateTime.now();
    final difference = scheduledDate.difference(now);

    if (difference.inDays > 0) {
      return '${difference.inDays}d';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m';
    } else {
      return 'now';
    }
  }

  Widget _buildVenuesTabContent() {
    final sports = _sportsForChips();
    final selectedIndex = _safeSelectedSportIndex(sports.length);
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: DabblerSpacing.space8),
      child: _VenuesTabContent(
        key: ValueKey('venues_${sports[selectedIndex]['name']}'),
        selectedSport: sports[selectedIndex]['name'],
        searchQuery: _searchQuery,
        sportSpecificFilters: _sportSpecificFilters,
        filterArea: _selectedArea,
        priceRange: _selectedPriceRange,
        rating: _selectedRating,
        amenities: _selectedAmenities,
      ),
    );
  }

  Widget _buildHeader() {
    final colors = DabblerColors.of(context);

    final profileState = ref.watch(profileControllerProvider);
    final profileType = profileState.profile?.profileType;
    final isOrganiser =
        profileType == 'organiser' ||
        personaTypeOrNull(
              profileState.profile?.personaType,
            )?.hasOrganiserCapabilities ==
            true;
    // KAN-1115: a Partner submits venues too.
    final isPartner = isPartnerPersona(profileState.profile?.personaType);
    final isVenuesTab = _mainTabIndex == 1;

    // Prefer GPS-reverse-geocoded area; fall back to the nearest area from the
    // DB when that is unavailable (e.g. web where geocoding is unsupported).
    final position = _locationService.currentPosition;
    String? areaLabel = _locationService.currentArea;
    if (areaLabel == null && position != null) {
      final nearest = ref.watch(
        nearestAreaProvider((lat: position.latitude, lng: position.longitude)),
      );
      areaLabel = nearest.valueOrNull?.name;
    }

    return Padding(
      padding: _gutter,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DabblerText(
                  AppLocalizations.of(context).explore_title,
                  style: DabblerType.title1,
                  weight: DabblerTextWeight.bold,
                ),
                const DabblerGap.v(DabblerSpacing.space1),
                Row(
                  children: [
                    DabblerIcon(
                      'location',
                      size: DabblerSizing.iconInline,
                      color: colors.brandPrimary,
                    ),
                    const DabblerGap.h(DabblerSpacing.space1),
                    Flexible(
                      child: DabblerText(
                        areaLabel ??
                            AppLocalizations.of(
                              context,
                            ).explore_location_unavailable,
                        style: DabblerType.footnote,
                        tone: DabblerTextTone.brand,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const DabblerGap.h(DabblerSpacing.space1),
                    DabblerButton.icon(
                      icon: 'refresh',
                      semanticLabel: AppLocalizations.of(
                        context,
                      ).location_change_title,
                      tone: DabblerButtonTone.text,
                      size: DabblerButtonSize.small,
                      onPressed: () => showSetLocationDrawer(context),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const DabblerGap.h(DabblerSpacing.space3),
          if ((isOrganiser || isPartner) && isVenuesTab) ...[
            DabblerButton.icon(
              icon: 'add',
              semanticLabel: isPartner
                  ? AppLocalizations.of(context).profile_partner_add_venue
                  : AppLocalizations.of(context).listing_add_venue,
              onPressed: () => context.push(RoutePaths.createVenueSubmission),
            ),
            const DabblerGap.h(DabblerSpacing.space2),
          ],
          DabblerButton.icon(
            icon: 'archive',
            semanticLabel: AppLocalizations.of(context).explore_library,
            onPressed: () {
              Navigator.of(context).push(
                FramedPageRoute(
                  pageType: DabblerPageType.feed,
                  builder: (context) =>
                      const SportsLibraryScreen(initialTabIndex: 1),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSearchRow() {
    return Padding(
      padding: _gutter,
      child: Row(
        children: [
          Expanded(
            child: DabblerSearchField(
              clearLabel: AppLocalizations.of(context).sfx_clear,
              controller: _searchController,
              placeholder: FeatureFlags.enableGameBrowsing
                  ? AppLocalizations.of(context).explore_search_games_venues
                  : AppLocalizations.of(context).explore_search_venues,
              onChanged: _onSearchChanged,
              onCleared: () => _onSearchChanged(''),
            ),
          ),
          const DabblerGap.h(DabblerSpacing.space2),
          DabblerButton.icon(
            icon: 'setting-4',
            semanticLabel: AppLocalizations.of(context).listing_filters,
            onPressed: _showFilterModal,
          ),
          DabblerButton.icon(
            icon: 'sort',
            semanticLabel: _sortTooltip(ref),
            onPressed: _handleSortTap,
          ),
        ],
      ),
    );
  }

  Widget _buildSportsChips() {
    final isVenuesTab = _mainTabIndex == 1;
    final sports = _sportsForChips();
    final selectedIndex = _safeSelectedSportIndex(sports.length);

    if (_selectedSportIndex != selectedIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() {
          _selectedSportIndex = selectedIndex;
        });
      });
    }

    return DabblerRailArrows(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: _gutter,
        child: Row(
          children: [
            for (var index = 0; index < sports.length; index++)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  end: DabblerSpacing.space2,
                ),
                child: _buildSportChip(
                  sports[index]['name'] as String,
                  selected: selectedIndex == index,
                  showCount: selectedIndex == index && isVenuesTab,
                  onTap: () => setState(() => _selectedSportIndex = index),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSportChip(
    String name, {
    required bool selected,
    required bool showCount,
    required VoidCallback onTap,
  }) {
    // Get the actual venue count from the new provider when selected
    int venueCount = 0;
    if (showCount) {
      final sportId = SportIdMapping.getSportId(name.trim().toLowerCase());
      if (sportId != null) {
        final filters = VenuesBySportFilters(
          sportId: sportId,
          city: _selectedArea,
          isActive: true,
        );
        final venuesAsync = ref.watch(
          venuesBySportWithFiltersProvider(filters),
        );
        venueCount = venuesAsync.maybeWhen(
          data: (venues) => venues.length,
          orElse: () => 0,
        );
      }
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        DabblerChip(
          label: sportChipLabel(
            context,
            _sportChipLabel(AppLocalizations.of(context), name),
            key: name,
          ),
          selected: selected,
          leadingIcon: _sportIcon(name),
          onTap: onTap,
        ),
        if (selected && name.trim().toLowerCase() != 'all')
          SportPageLink(sportName: name),
        if (showCount) ...[
          const DabblerGap.h(DabblerSpacing.space1),
          DabblerBadge(label: '$venueCount'),
        ],
      ],
    );
  }
}

class _VenuesTabContent extends ConsumerStatefulWidget {
  final String selectedSport;
  final String searchQuery;
  final Map<String, dynamic>? sportSpecificFilters;
  final String? filterArea;
  final DabblerSliderRange? priceRange;
  final double? rating;
  final Set<String>? amenities;

  const _VenuesTabContent({
    super.key,
    required this.selectedSport,
    required this.searchQuery,
    this.sportSpecificFilters,
    this.filterArea,
    this.priceRange,
    this.rating,
    this.amenities,
  });

  @override
  ConsumerState<_VenuesTabContent> createState() => _VenuesTabContentState();
}

class _VenuesTabContentState extends ConsumerState<_VenuesTabContent> {
  @override
  void initState() {
    super.initState();
    // Load venues with sport filter on init
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _applyFilter();
    });
  }

  @override
  void didUpdateWidget(_VenuesTabContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedSport != widget.selectedSport ||
        oldWidget.filterArea != widget.filterArea) {
      // Delay provider update to avoid modifying during build
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _applyFilter();
      });
    }
  }

  void _applyFilter() {
    // Invalidate the provider to trigger a refetch with new filters
    final selectedSportName = widget.selectedSport.trim();
    final sportId = SportIdMapping.getSportId(selectedSportName.toLowerCase());

    if (sportId == null) {
      // If sport ID not found, do nothing
      return;
    }

    final filters = VenuesBySportFilters(
      sportId: sportId,
      city: widget.filterArea,
      isActive: true,
    );

    // Invalidate to force refetch
    ref.invalidate(venuesBySportWithFiltersProvider(filters));
  }

  Future<void> _refreshVenues() async {
    await ref.read(venuesControllerProvider.notifier).refresh();
  }

  void _onVenueTap(String venueId) {
    Navigator.of(context).push(
      FramedPageRoute(
        pageType: DabblerPageType.details,
        builder: (context) => VenueDetailScreen(venueId: venueId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedSportName = widget.selectedSport.trim();
    final sportId = SportIdMapping.getSportId(selectedSportName.toLowerCase());

    // If sport ID not found, show empty state
    if (sportId == null) {
      return _buildEmptyState();
    }

    // Use the new v_venues_with_sports view provider
    final filters = VenuesBySportFilters(
      sportId: sportId,
      city: widget.filterArea,
      isActive: true,
    );

    final venuesAsync = ref.watch(venuesBySportWithFiltersProvider(filters));

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: DabblerSpacing.space6),
      child: venuesAsync.when(
        loading: _buildLoadingState,
        error: (error, stack) => _buildErrorState(error),
        data: (venues) {
          // Apply search query filter
          final query = widget.searchQuery.toLowerCase();
          final filteredVenues = query.isEmpty
              ? venues
              : venues.where((venue) {
                  final name = venue.nameEn.toLowerCase();
                  final city = venue.city.toLowerCase();
                  return name.contains(query) || city.contains(query);
                }).toList();

          if (filteredVenues.isEmpty) {
            return _buildEmptyState();
          }

          return Padding(
            padding: _gutter,
            child: ListingCards(
              gap: DabblerSpacing.space3,
              cards: [
                for (var i = 0; i < filteredVenues.length; i++)
                  VenueCard(
                    venue: {
                      'id': filteredVenues[i].id,
                      'name': filteredVenues[i].nameEn,
                      'location': filteredVenues[i].area != null
                          ? '${filteredVenues[i].area}, ${filteredVenues[i].city}'
                          : filteredVenues[i].city,
                      'sports': <String>[selectedSportName],
                      'images': [],
                      'rating': filteredVenues[i].compositeScore ?? 0.0,
                      'isOpen': true,
                      'slots': [],
                      'reviews': [],
                      'distance': '', // Can add distance calculation
                      'price': filteredVenues[i].pricePerHour != null
                          ? 'AED ${filteredVenues[i].pricePerHour!.toStringAsFixed(0)}/hr'
                          : 'Price N/A',
                      'amenities': filteredVenues[i].amenities,
                    },
                    onTap: () => _onVenueTap(filteredVenues[i].id),
                    isLoading: false,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildLoadingState() {
    return Padding(
      padding: _gutter,
      child: ListingCards(
        gap: DabblerSpacing.space3,
        cards: List.filled(5, const VenueCard(venue: {}, isLoading: true)),
      ),
    );
  }

  Widget _buildErrorState(Object error) {
    return Padding(
      padding: _gutter,
      child: LoadError(
        error: error,
        title: AppLocalizations.of(context).listing_load_venues_failed,
        size: DabblerEmptyStateSize.inline,
        onRetry: _refreshVenues,
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: _gutter,
      child: DabblerEmptyState(
        icon: 'location',
        title: AppLocalizations.of(context).explore_no_venues(
          _sportChipLabel(AppLocalizations.of(context), widget.selectedSport),
        ),
        text: AppLocalizations.of(context).explore_no_venues_hint,
        action: DabblerButton(
          label: AppLocalizations.of(context).listing_add_venue,
          icon: 'add-circle',
          onPressed: () {
            // TODO: Navigate to add venue screen
          },
        ),
      ),
    );
  }
}
