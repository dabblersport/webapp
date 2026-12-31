import 'package:dabbler/core/utils/sport_keys.dart';
import 'package:dabbler/core/errors/error_text.dart';
import 'package:dabbler/widgets/load_error.dart';
import 'package:dabbler/features/profile/utils/persona_label.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_filter_item.dart';
import 'package:dabbler/features/profile/domain/models/persona_rules.dart';
import 'package:dabbler/features/location/presentation/active_location_label.dart';
import 'package:dabbler/core/feedback/shell_action_area_host.dart';
import 'package:dabbler/features/location/presentation/set_location_when_denied.dart';
import 'package:dabbler/features/games/presentation/utils/favourite_toast.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/auth_onboarding/presentation/providers/auth_profile_providers.dart'
    show currentUserIdProvider;
import 'package:dabbler/features/games/providers/games_providers.dart'
    as games_providers;
import 'package:dabbler/features/location/presentation/widgets/home_location_picker_sheet.dart';
import 'package:dabbler/features/location/presentation/widgets/nearby_filter_chips.dart';
import 'package:dabbler/features/location/providers/active_location_provider.dart';
import 'package:dabbler/features/location/providers/area_names_provider.dart';
import 'package:dabbler/features/location/providers/listing_city.dart';
import 'package:dabbler/features/social/domain/posted_from.dart'
    show localizedKnownCity;
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_parts.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_refresh.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_scaffold.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/features/venues/domain/venue_rating_display.dart';
import 'package:dabbler/features/venues/data/models/venue_with_sport_model.dart';
import 'package:dabbler/features/venues/presentation/utils/venue_distance_label.dart';
import 'package:dabbler/features/venues/presentation/widgets/venue_amenity_chips.dart'
    show amenityLabel;
import 'package:dabbler/features/venues/domain/venue_listing_filters.dart';
import 'package:dabbler/features/venues/presentation/providers/nearby_venues_provider.dart';
import 'package:dabbler/features/venues/presentation/providers/venues_with_sports_providers.dart';
import 'package:dabbler/providers.dart' hide nearbyVenuesProvider;
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:dabbler/features/venues/experiment/places_ui_kit_experiment.dart';

// =============================================================================
// SCREEN
// =============================================================================

class VenuesScreen extends ConsumerWidget {
  const VenuesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sportsAsync = ref.watch(activeSportsByProfileCountryProvider);

    return sportsAsync.when(
      skipError: isConnectionError(sportsAsync.error),
      loading: () => const DabblerPageLayout(
        type: DabblerPageType.cards,
        child: Center(child: DabblerSpinner()),
      ),
      error: (e, _) => DabblerPageLayout(
        type: DabblerPageType.cards,
        child: Center(
          child: LoadError(
            error: e,
            title: AppLocalizations.of(context).listing_load_venues_failed,
            retryLabel: AppLocalizations.of(context).feed_retry,
            onRetry: () => ref.invalidate(activeSportsByProfileCountryProvider),
          ),
        ),
      ),
      data: (catalogue) {
        // KAN-1052: tabs for the viewer's sports only (every sport when
        // they have none).
        final mine = ref.watch(mySportsNowProvider);
        final sports = mine.scope(catalogue, SportSection.venues, (s) => s.id);
        return _VenuesTabScreen(
          key: ValueKey(sports.map((s) => s.id).join()),
          sports: sports,
        );
      },
    );
  }
}

// =============================================================================
// TAB SCREEN — created fresh when sport list changes
// =============================================================================

class _VenuesTabScreen extends ConsumerStatefulWidget {
  const _VenuesTabScreen({super.key, required this.sports});

  final List<Sport> sports;

  @override
  ConsumerState<_VenuesTabScreen> createState() => _VenuesTabScreenState();
}

class _VenuesTabScreenState extends ConsumerState<_VenuesTabScreen> {
  void _resetFilters() {
    ref.read(nearbyVenuesFilterEnabledProvider.notifier).state = false;
    ref.read(nearbyVenueSortProvider.notifier).state = VenueSortOrder.distance;
    ref.read(venueIndoorFilterProvider.notifier).state = null;
    ref.read(venueMaxPriceFilterProvider.notifier).state = null;
    ref.read(venueMinRatingFilterProvider.notifier).state = null;
  }

  void _openFilters() {
    showListingFilterSheet(
      context,
      onReset: _resetFilters,
      builder: (_) => const _VenuesFilterBody(),
      footerBuilder: (ctx) => DabblerButton(
        label: AppLocalizations.of(ctx).listing_show_venues,
        fullWidth: true,
        onPressed: () => Navigator.of(ctx).pop(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final nearby = ref.watch(nearbyVenuesFilterEnabledProvider);
    final radius = ref.watch(nearbyRadiusProvider);
    final sort = ref.watch(nearbyVenueSortProvider);
    final indoor = ref.watch(venueIndoorFilterProvider);
    final maxPrice = ref.watch(venueMaxPriceFilterProvider);
    final minRating = ref.watch(venueMinRatingFilterProvider);
    final locState = ref.watch(activeLocationProvider).valueOrNull;
    final activeProfile = ref.watch(profileControllerProvider).profile;
    final isOrganiser =
        activeProfile?.profileType == 'organiser' ||
        personaTypeOrNull(
              activeProfile?.personaType,
            )?.hasOrganiserCapabilities ==
            true;
    // KAN-1115: a Partner submits venues too.
    final isPartner = isPartnerPersona(activeProfile?.personaType);
    final sports = widget.sports;

    final active = <DabblerFilterRailItem>[
      if (nearby)
        listingFilterItem(
          l,
          label: nearbyRadiusLabel(l, radius),
          onRemove: () =>
              ref.read(nearbyVenuesFilterEnabledProvider.notifier).state =
                  false,
        ),
      if (indoor != null)
        listingFilterItem(
          l,
          label: indoor ? l.listing_indoor : l.listing_outdoor,
          onRemove: () =>
              ref.read(venueIndoorFilterProvider.notifier).state = null,
        ),
      if (maxPrice != null)
        listingFilterItem(
          l,
          label: l.listing_price_up_to(maxPrice.toStringAsFixed(0)),
          onRemove: () =>
              ref.read(venueMaxPriceFilterProvider.notifier).state = null,
        ),
      if (minRating != null)
        listingFilterItem(
          l,
          label: l.listing_rating_and_up(minRating.toStringAsFixed(1)),
          onRemove: () =>
              ref.read(venueMinRatingFilterProvider.notifier).state = null,
        ),
      if (sort != VenueSortOrder.distance)
        listingFilterItem(
          l,
          label: _sortLabel(l, sort),
          onRemove: () => ref.read(nearbyVenueSortProvider.notifier).state =
              VenueSortOrder.distance,
        ),
    ];

    final denied = activeLocationNeedsManualChange(locState);

    return SetLocationWhenDenied(
      child: DabblerPage(
        body: sports.isEmpty
            ? const DabblerPageLayout.bare(
                type: DabblerPageType.cards,
                child: SizedBox.shrink(),
              )
            : ListingScaffold(
                head: DabblerListingHead.tint,
                header: DabblerPageHeader(
                  safeArea: false,
                  contentPadding: DabblerPageHeader.listingVenuesPadding,
                  title: AppLocalizations.of(context).nav_venues,
                  locationLabel: activeLocationLabel(l, locState),
                  onLocationPressed: () => denied
                      ? showSetLocationDrawer(context)
                      : HomeLocationPickerSheet.show(context),
                  actions: <DabblerPageHeaderAction>[
                    if (isOrganiser || isPartner)
                      DabblerPageHeaderAction(
                        icon: 'add',
                        semanticLabel: isPartner
                            ? l.profile_partner_add_venue
                            : l.listing_add_venue,
                        onPressed: () =>
                            context.push(RoutePaths.createVenueSubmission),
                      ),
                    DabblerPageHeaderAction(
                      icon: 'heart',
                      semanticLabel: l.fav_title,
                      onPressed: () => context.push(
                        '${RoutePaths.favourites}?tab=${FavouriteKind.venue.name}',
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
                      onPressed: _openFilters,
                      count: active.length,
                    ),
                  ],
                ),
                tabs: <DabblerTabItem>[
                  for (final sport in sports)
                    DabblerTabItem(
                      id: sport.id,
                      label: sport.chipName(context),
                    ),
                ],
                filters: active,
                clearAllLabel: l.listing_clear_all,
                onClearAll: _resetFilters,
                pages: [
                  for (final sport in sports) _AllVenuesList(sport: sport),
                ],
              ),
      ),
    );
  }
}

// =============================================================================
// FILTER SHEET
// =============================================================================

String _sortLabel(AppLocalizations l, VenueSortOrder sort) => switch (sort) {
  VenueSortOrder.distance => l.listing_venue_sort_distance,
  VenueSortOrder.rating => l.listing_venue_sort_rating,
  VenueSortOrder.price => l.listing_venue_sort_price,
};

/// The venues filter groups (`Listings.dc.html:1832-1839`): Distance,
/// Indoor / outdoor, Price per hour, Rating and Sort by.
class _VenuesFilterBody extends ConsumerWidget {
  const _VenuesFilterBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final indoor = ref.watch(venueIndoorFilterProvider);
    final maxPrice = ref.watch(venueMaxPriceFilterProvider);
    final minRating = ref.watch(venueMinRatingFilterProvider);
    final sort = ref.watch(nearbyVenueSortProvider);
    // Distance needs an Area or a location (KAN-586).
    final canUseDistance = ref.watch(distanceControlsEnabledProvider);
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
            nearbyVenuesFilterEnabledProvider,
          ),
        ),
        DabblerFilterGroup(
          label: l.listing_group_setting,
          children: [
            for (final value in const [true, false])
              DabblerChip(
                label: value ? l.listing_indoor : l.listing_outdoor,
                selected: indoor == value,
                onTap: () =>
                    ref.read(venueIndoorFilterProvider.notifier).state =
                        indoor == value ? null : value,
              ),
          ],
        ),
        DabblerFilterGroup(
          label: l.listing_group_price_hour,
          children: [
            for (final price in kVenueMaxPricePresets)
              DabblerChip(
                label: l.listing_price_up_to(price.toStringAsFixed(0)),
                selected: maxPrice == price,
                onTap: () =>
                    ref.read(venueMaxPriceFilterProvider.notifier).state =
                        price,
              ),
            DabblerChip(
              label: l.listing_any_price,
              selected: maxPrice == null,
              onTap: () =>
                  ref.read(venueMaxPriceFilterProvider.notifier).state = null,
            ),
          ],
        ),
        DabblerFilterGroup(
          label: l.listing_group_rating,
          children: [
            for (final rating in kVenueMinRatingPresets)
              DabblerChip(
                label: l.listing_rating_and_up(rating.toStringAsFixed(1)),
                selected: minRating == rating,
                onTap: () =>
                    ref.read(venueMinRatingFilterProvider.notifier).state =
                        minRating == rating ? null : rating,
              ),
          ],
        ),
        DabblerFilterGroup(
          label: l.listing_group_sort,
          children: [
            for (final value in VenueSortOrder.values)
              DabblerChip(
                label: _sortLabel(l, value),
                selected:
                    sort == value &&
                    (canUseDistance || value != VenueSortOrder.distance),
                onTap: value == VenueSortOrder.distance && !canUseDistance
                    ? null
                    : () => ref.read(nearbyVenueSortProvider.notifier).state =
                          value,
              ),
          ],
        ),
      ],
    );
  }
}

// =============================================================================
// ALL VENUES LIST
// =============================================================================

class _AllVenuesList extends ConsumerWidget {
  const _AllVenuesList({required this.sport});

  final Sport sport;

  String get sportId => sport.id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final areaNames = watchAreaNames(context, ref);
    final nearbyEnabled = ref.watch(nearbyVenuesFilterEnabledProvider);
    final locState = ref.watch(activeLocationProvider).valueOrNull;
    final location = locState is ActiveLocationReady ? locState.location : null;
    final sort = ref.watch(nearbyVenueSortProvider);
    final indoor = ref.watch(venueIndoorFilterProvider);
    final maxPrice = ref.watch(venueMaxPriceFilterProvider);
    final minRating = ref.watch(venueMinRatingFilterProvider);

    // KAN-588: the location is still settling, then no city selected: nothing
    // to list, a way to choose one.
    if (ref.watch(listingCityPendingProvider)) return _loading();
    if (ref.watch(listingCityMissingProvider)) {
      return const ListingChooseCity();
    }

    // Nearby path: PostGIS RPC filtered by the active location + radius.
    // While the filter is on but location isn't ready (locating/denied),
    // fall back to the unfiltered list.
    if (nearbyEnabled && location != null) {
      final params = (
        lat: location.lat,
        lng: location.lng,
        radiusMeters: location.nearbyRadiusMeters,
        sportId: sportId,
        sortOrder: sort,
        indoor: indoor,
        maxPrice: maxPrice,
        minRating: minRating,
      );
      final nearbyAsync = ref.watch(nearbyVenuesProvider(params));
      // KAN-598: the feed's pull-to-refresh, waiting for THIS query (filters
      // untouched), one refresh at a time, dismissed on success or error.
      Future<void> refresh() =>
          ref.read(listingRefresherProvider('venues')).run(() async {
            ref.invalidate(nearbyVenuesProvider);
            ref.invalidate(venuesBySportWithFiltersProvider);
            await settle(ref.read(nearbyVenuesProvider(params).future));
            // KAN-606: the list stays; the failure is a transient toast.
            if (refreshFailedWithRows(ref.read(nearbyVenuesProvider(params)))) {
              if (context.mounted) showListingRefreshFailedToast(context);
            }
          });

      // KAN-606: a failed refetch with rows keeps them.
      return nearbyAsync.when(
        skipError: keepsRows(nearbyAsync),
        loading: _loading,
        error: (e, _) => _error(context, ref, e, refresh),
        data: (venues) => venues.isEmpty
            ? _empty(
                context,
                ref,
                refresh,
                hint: l.listing_venues_radius_text(
                  (location.nearbyRadiusMeters / 1000).round(),
                ),
              )
            : _cards(
                context,
                ref,
                refresh,
                venues
                    .map(
                      (v) => _VenueCardData(
                        id: v.id,
                        name: isArabic && (v.nameAr?.isNotEmpty ?? false)
                            ? v.nameAr!
                            : v.nameEn,
                        city: v.city,
                        area: areaNames.arabic(v.area) ?? v.area,
                        pricePerHour: v.pricePerHour,
                        isIndoor: v.isIndoor,
                        // KAN-446: missing coordinates read as unavailable.
                        distanceLabel: v.latitude == null || v.longitude == null
                            ? null
                            : formatVenueDistance(l, v.distanceMeters),
                        sports: _sportNames(isArabic, v.sports, v.sportsAr),
                        amenities: v.amenities,
                        coverUrl: v.coverUrl,
                        rating: v.rating,
                        ratingCount: v.ratingCount,
                        googleRating: v.googleRating,
                        isVerified: v.isVerified,
                        isOpenNow: v.isOpenNow,
                        favoriteCount: v.favoriteCount,
                        favouritedByMe: v.favouritedByMe,
                      ),
                    )
                    .toList(),
              ),
      );
    }

    // KAN-588: the unlocated list is the selected city's. With no distance
    // point it is alphabetical (the server orders by name); an explicit
    // rating or price sort still applies.
    final filters = VenuesBySportFilters(
      sportId: sportId,
      city: ref.watch(listingCityProvider)?.name,
      isActive: true,
      isIndoor: indoor,
      maxPrice: maxPrice,
      minRating: minRating,
      sortOrder: sort,
      limit: 200,
    );
    final venuesAsync = ref.watch(venuesBySportWithFiltersProvider(filters));
    // KAN-598: see the nearby branch.
    Future<void> refresh() =>
        ref.read(listingRefresherProvider('venues')).run(() async {
          ref.invalidate(nearbyVenuesProvider);
          ref.invalidate(venuesBySportWithFiltersProvider);
          await settle(
            ref.read(venuesBySportWithFiltersProvider(filters).future),
          );
          // KAN-606: see the nearby branch.
          if (refreshFailedWithRows(
            ref.read(venuesBySportWithFiltersProvider(filters)),
          )) {
            if (context.mounted) showListingRefreshFailedToast(context);
          }
        });

    // KAN-606: see the nearby branch.
    return venuesAsync.when(
      skipError: keepsRows(venuesAsync),
      loading: _loading,
      error: (e, _) => _error(context, ref, e, refresh),
      data: (rows) {
        // The view has one row per venue and sport setting; keep the first.
        final seen = <String>{};
        final venues = [
          for (final v in rows)
            if (seen.add(v.id)) v,
        ];
        double? metres(VenueWithSportModel v) =>
            location == null || v.latitude == null || v.longitude == null
            ? null
            : haversineMeters(
                location.lat,
                location.lng,
                v.latitude!,
                v.longitude!,
              );
        if (sort == VenueSortOrder.distance && location != null) {
          venues.sort(
            (a, b) => (metres(a) ?? double.infinity).compareTo(
              metres(b) ?? double.infinity,
            ),
          );
        }
        if (venues.isEmpty) return _empty(context, ref, refresh);
        return _cards(
          context,
          ref,
          refresh,
          venues.map((v) {
            final m = metres(v);
            return _VenueCardData(
              id: v.id,
              name: isArabic && (v.nameAr?.isNotEmpty ?? false)
                  ? v.nameAr!
                  : v.nameEn,
              city: v.city,
              area: areaNames.arabic(v.area) ?? v.area,
              pricePerHour: v.pricePerHour,
              isIndoor: v.isIndoor,
              distanceLabel: m == null ? null : formatVenueDistance(l, m),
              sports: _sportNames(isArabic, v.sports, v.sportsAr),
              amenities: v.amenities,
              coverUrl: v.coverUrl,
              rating: v.rating,
              ratingCount: v.ratingCount,
              googleRating: v.googleRating,
              isVerified: v.isVerified,
              isOpenNow: v.isOpenNow,
              favoriteCount: v.favoriteCount,
              favouritedByMe: v.favouritedByMe,
            );
          }).toList(),
        );
      },
    );
  }

  static List<String> _sportNames(
    bool isArabic,
    List<String> en,
    List<String> ar,
  ) => isArabic && ar.isNotEmpty ? ar : en;

  Widget _loading() =>
      const ListingSkeletons(kind: DabblerListingSkeletonKind.venue);

  Widget _error(
    BuildContext context,
    WidgetRef ref,
    Object error,
    Future<void> Function() onRefresh,
  ) => ListingError(
    error: error,
    title: AppLocalizations.of(context).listing_load_venues_failed,
    retryLabel: AppLocalizations.of(context).feed_retry,
    onRetry: () {
      ref.invalidate(nearbyVenuesProvider);
      ref.invalidate(venuesBySportWithFiltersProvider);
    },
    onRefresh: onRefresh,
  );

  Widget _empty(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function() onRefresh, {
    String? hint,
  }) => ListingEmpty(
    onRefresh: onRefresh,
    // `Listings.dc.html:740` — the bold location glyph.
    icon: 'location',
    title: AppLocalizations.of(context).listing_venues_none_title,
    // With a filter applied the useful advice is to loosen it, not to try
    // another sport.
    text: _filtersApplied(ref)
        ? AppLocalizations.of(context).listing_venues_none_filters_text
        : hint ?? AppLocalizations.of(context).listing_venues_none_text,
    action: DabblerButton(
      label: AppLocalizations.of(context).listing_expand_search,
      onPressed: () => _expandSearch(ref),
    ),
  );

  bool _filtersApplied(WidgetRef ref) =>
      ref.read(venueIndoorFilterProvider) != null ||
      ref.read(venueMaxPriceFilterProvider) != null ||
      ref.read(venueMinRatingFilterProvider) != null;

  /// "Expand search area" (`Listings.dc.html:760`): widens the radius to the
  /// next step while the distance filter is on; otherwise (nothing to widen)
  /// it clears the indoor, price and rating filters that narrowed the list.
  void _expandSearch(WidgetRef ref) {
    final enabled = ref.read(nearbyVenuesFilterEnabledProvider);
    final radius = ref.read(nearbyRadiusProvider);
    final next = enabled ? nextVenueRadius(radius) : null;
    if (next != null) {
      ref.read(activeLocationProvider.notifier).setRadiusOverride(next);
      return;
    }
    ref.read(venueIndoorFilterProvider.notifier).state = null;
    ref.read(venueMaxPriceFilterProvider.notifier).state = null;
    ref.read(venueMinRatingFilterProvider.notifier).state = null;
  }

  Widget _cards(
    BuildContext context,
    WidgetRef ref,
    Future<void> Function() onRefresh,
    List<_VenueCardData> venues,
  ) {
    return DabblerRefresh(
      onRefresh: onRefresh,
      child: DabblerCardGridBuilder(
        gap: ListingLayout.venueCardGap,
        builder: (context, columns) => ListView(
          padding: ListingLayout.listPadding.add(
            EdgeInsetsDirectional.only(bottom: ShellOverlayInset.of(context)),
          ),
          physics: const AlwaysScrollableScrollPhysics(),
          children: listingCardRows(
            columns: columns,
            gap: ListingLayout.venueCardGap,
            cards: [for (final v in venues) _VenueCard(venue: v)],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// VENUE CARD
// =============================================================================

/// View-model for [_VenueCard] so the same card renders both the default
/// list ([VenueWithSportModel]) and the nearby list (NearbyVenueModel).
class _VenueCardData {
  const _VenueCardData({
    required this.id,
    required this.name,
    required this.city,
    this.area,
    this.pricePerHour,
    this.isIndoor,
    this.distanceLabel,
    this.sports = const [],
    this.amenities = const [],
    this.coverUrl,
    this.rating,
    this.ratingCount = 0,
    this.googleRating,
    this.isVerified = false,
    this.isOpenNow = false,
    this.favoriteCount = 0,
    this.favouritedByMe = false,
  });

  final String id;
  final String name;
  final String city;
  final String? area;
  final double? pricePerHour;
  final bool? isIndoor;

  /// Formatted distance (e.g. "1.2 km"); null when there is no ready active
  /// location or the venue lacks a coordinate (the card then shows
  /// "Distance unavailable").
  final String? distanceLabel;

  /// The sports the venue is listed under.
  final List<String> sports;

  /// `amenities_catalog` keys; the ones with a glyph show as facilities.
  final List<String> amenities;

  final String? coverUrl;

  /// Aggregate rating (null: not rated yet) and its review count.
  final double? rating;
  final int ratingCount;

  /// KAN-1067: shown, labelled Google, only when Dabbler has no rating.
  final double? googleRating;
  final bool isVerified;
  final bool isOpenNow;

  /// `favorites` rows for the venue, and whether the viewer has one.
  final int favoriteCount;
  final bool favouritedByMe;
}

/// A venue on the design system's venue card (`Listings.dc.html:750-820`):
/// no cover (KAN-638), the aggregate rating, the "Top rated" / "Verified" /
/// "Open now" badges, the distance chip, every sport and the keyed
/// facilities; the heart toggles the favourite (`toggle_favorite`, `favorites`
/// table) and the share glyph shares the venue's link.
class _VenueCard extends ConsumerStatefulWidget {
  const _VenueCard({required this.venue});

  final _VenueCardData venue;

  @override
  ConsumerState<_VenueCard> createState() => _VenueCardState();
}

class _VenueCardState extends ConsumerState<_VenueCard> {
  /// The favourite as the viewer sees it: set on a tap (optimistic), and back
  /// to the previous state if the toggle fails. Null: the list's own.
  ({int count, bool mine})? _favourite;
  bool _busy = false;

  Future<void> _toggle(({int count, bool mine}) current) async {
    if (_busy) return;
    final userId = ref.read(currentUserIdProvider);
    if (userId == null || userId.isEmpty) return;
    setState(() {
      _busy = true;
      _favourite = (
        count: current.mine
            ? (current.count > 0 ? current.count - 1 : 0)
            : current.count + 1,
        mine: !current.mine,
      );
    });
    final repository = ref.read(games_providers.venuesRepositoryProvider);
    final result = await repository.toggleVenueFavorite(widget.venue.id);
    if (!mounted) return;
    result.fold(
      (_) {
        setState(() {
          _busy = false;
          _favourite = current;
        });
        showFavouriteToast(context, FavouriteKind.venue, added: null);
      },
      (favourited) {
        ref.invalidate(favoriteVenuesForCurrentUserProvider);
        ref.invalidate(favoriteVenueIdsForCurrentUserProvider);
        // Reconcile with the server's `favourited`: the count follows it.
        final base = current.mine ? current.count - 1 : current.count;
        setState(() {
          _busy = false;
          _favourite = (
            count: favourited
                ? (base < 0 ? 0 : base) + 1
                : (base < 0 ? 0 : base),
            mine: favourited,
          );
        });
        showFavouriteToast(context, FavouriteKind.venue, added: favourited);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final venue = widget.venue;
    final fav =
        _favourite ?? (count: venue.favoriteCount, mine: venue.favouritedByMe);
    final colors = DabblerColors.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final catalog = ref
        .watch(venueAmenityCatalogProvider)
        .maybeWhen(
          data: (c) => c,
          orElse: () => const <String, VenueAmenityLabel>{},
        );
    final ratingDisplay = VenueRatingDisplay.resolve(
      dabblerAverage: venue.rating,
      dabblerCount: venue.ratingCount,
      googleRating: venue.googleRating,
    );

    final locationLine = [
      if (venue.area?.isNotEmpty == true) venue.area!,
      localizedKnownCity(venue.city, dubai: l.post_legacy_city),
    ].join(', ');

    final String? priceLabel = venue.pricePerHour == null
        ? null
        : (venue.pricePerHour! > 0
              ? l.listing_price_per_hour(venue.pricePerHour!.toStringAsFixed(0))
              : l.listing_free);

    return DabblerCardVenue(
      name: venue.name,
      // KAN-638: details-only card; with no experiment the cover slot is
      // omitted, so no media space is reserved whether or not the venue has a
      // photo.
      // KAN-629: the experiment returns null (no cover) unless its default-off
      // flag is on and the venue is one of the nine.
      cover: experimentCover(
        venueId: venue.id,
        height: DabblerCardVenue.coverHeight,
        baseline: null,
      ),
      area: locationLine,
      tags: [
        // KAN-446: the tag always shows; without a distance it says so.
        DabblerCardVenue.distanceTag(
          label: venue.distanceLabel == null
              ? l.listing_distance_unavailable
              : l.listing_km_away(venue.distanceLabel!),
        ),
        if (ratingDisplay case VenueRatingDabbler(:final count))
          DabblerCardVenue.rating(
            rating: ratingDisplay.starsLabel!,
            reviews: l.venue_rating_count(count),
          )
        else if (ratingDisplay is VenueRatingGoogle)
          DabblerCardVenue.rating(
            rating: ratingDisplay.starsLabel!,
            reviews: l.venue_rating_google,
          ),
        if (ratingDisplay case VenueRatingDabbler(
          :final average,
        ) when average >= kVenueTopRated)
          DabblerBadge(
            label: l.listing_badge_top_rated,
            status: colors.warning,
            tone: DabblerBadgeTone.warning,
          ),
        if (venue.isVerified)
          DabblerBadge(
            label: l.listing_badge_verified,
            status: colors.success,
            tone: DabblerBadgeTone.success,
          ),
        if (venue.isOpenNow)
          DabblerBadge(
            label: l.listing_badge_open_now,
            status: colors.info,
            tone: DabblerBadgeTone.info,
          ),
        // The setting, as the meetup card tags it (`Listings.dc.html:1866`).
        if (venue.isIndoor != null)
          DabblerListingTag(
            label: venue.isIndoor! ? l.listing_indoor : l.listing_outdoor,
            tone: DabblerListingTagTone.brandTint,
          ),
      ],
      sports: [
        for (final s in venue.sports)
          DabblerListingTag.outlined(
            label: sportChipLabel(AppLocalizations.of(context), s),
          ),
      ],
      facilities: [
        for (final key in venue.amenities)
          if (kVenueAmenityIcons[key] != null)
            DabblerCardVenue.facility(
              icon: kVenueAmenityIcons[key]!,
              // KAN-1072: the catalog's label for the locale, else the ARB
              // label (also while the catalog loads), never the raw key.
              label:
                  (isArabic ? catalog[key]?.ar : catalog[key]?.en) ??
                  amenityLabel(l, key),
            ),
      ],
      // The heart alone (Listings 2026-10-08b `:795-799`): no chip, no count,
      // no share; red and bold when favourited.
      favourite: DabblerFeedAction(
        icon: 'heart',
        metrics: DabblerFeedMetrics.drawn,
        weight: fav.mine ? DabblerIconWeight.bold : DabblerIconWeight.linear,
        color: fav.mine ? colors.error.base : null,
        semanticLabel: fav.mine ? l.listing_remove_saved : l.listing_save_venue,
        onTap: _busy ? null : () => _toggle(fav),
      ),
      price: priceLabel,
      priceCaption: priceLabel == null ? null : l.listing_starting_from,
      // The button leads the price row (`:836-840`).
      actionFirst: true,
      trailing: DabblerButton(
        label: l.listing_view_venue,
        onPressed: () => context.push(RoutePaths.venueDetail(venue.id)),
      ),
      onTap: () => context.push(RoutePaths.venueDetail(venue.id)),
      semanticLabel: venue.name,
    );
  }
}
