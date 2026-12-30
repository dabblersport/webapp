import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dabbler/core/services/location_service.dart';
import 'package:dabbler/data/models/active_location.dart';
import 'package:dabbler/data/models/area.dart';
import 'package:dabbler/data/models/social/post.dart';
import 'package:dabbler/data/repositories/area_repository.dart';
import 'package:dabbler/data/repositories/area_repository_impl.dart';
import 'package:dabbler/core/data/supabase_remote_data_source.dart';
import 'package:dabbler/features/location/providers/active_location_provider.dart';
import 'package:dabbler/features/social/providers/post_providers.dart';

// =============================================================================
// REPOSITORY
// =============================================================================

final areaRepositoryProvider = Provider<AreaRepository>((ref) {
  final svc = ref.watch(supabaseServiceProvider);
  return AreaRepositoryImpl(svc);
});

// =============================================================================
// AREA LOOKUPS
// =============================================================================

/// Active areas, scoped to the city the user chose by hand (KAN-587): Areas
/// are children of a City, so a manual city shows only its own Areas, and a
/// same-named city of another country (Paris, France / Paris, Texas) shows
/// none of them. With no manual city (Auto, or nothing chosen) it is every
/// active area, as before.
final activeAreasProvider = FutureProvider.autoDispose<List<Area>>((ref) async {
  final repo = ref.watch(areaRepositoryProvider);
  final result = await repo.getActiveAreas();
  final List<Area> all = result.fold((err) => throw err, (areas) => areas);
  final ActiveLocationState? loc = ref
      .watch(activeLocationProvider)
      .valueOrNull;
  return scopeAreasToCity(all, loc);
});

/// The [areas] that belong to the city of [loc] when it is a manual choice;
/// all of them otherwise.
List<Area> scopeAreasToCity(List<Area> areas, ActiveLocationState? loc) {
  String? city;
  String? country;
  String? code;
  if (loc is ActiveLocationCityOnly) {
    city = loc.city;
    country = loc.country;
    code = loc.countryCode;
  } else if (loc is ActiveLocationReady &&
      loc.location.source == ActiveLocationSource.manual) {
    city = loc.location.area.city.trim().isEmpty
        ? null
        : loc.location.area.city;
    country = loc.location.area.country;
  }
  if (city == null) return areas;
  final String c = city.toLowerCase();
  bool same(String? a, String? b) =>
      a != null && b != null && a.toLowerCase() == b.toLowerCase();
  return <Area>[
    for (final Area a in areas)
      if (a.city.toLowerCase() == c &&
          (country == null && code == null ||
              same(a.country, code) ||
              same(a.country, country)))
        a,
  ];
}

/// In-memory cache for area names. Avoids repeated fetches for the same
/// `area_id` when rendering PostLocationChip across the feed.
final _areaNameCache = <String, String>{};

/// Resolve an area name by ID. Returns cached value if available, otherwise
/// fetches from the DB and caches the result.
final areaNameProvider = FutureProvider.autoDispose.family<String, String>((
  ref,
  areaId,
) async {
  // Check in-memory cache first.
  if (_areaNameCache.containsKey(areaId)) {
    return _areaNameCache[areaId]!;
  }

  final repo = ref.watch(areaRepositoryProvider);
  final result = await repo.getArea(areaId);
  return result.fold((_) => 'Unknown area', (area) {
    _areaNameCache[areaId] = area.name;
    return area.name;
  });
});

/// Find the nearest area to given coordinates.
final nearestAreaProvider = FutureProvider.autoDispose
    .family<Area?, ({double lat, double lng})>((ref, coords) async {
      final repo = ref.watch(areaRepositoryProvider);
      final result = await repo.getNearestArea(
        lat: coords.lat,
        lng: coords.lng,
      );
      return result.fold((_) => null, (area) => area);
    });

// =============================================================================
// LOCATION-AWARE FEED
// =============================================================================

/// Posts filtered by the user's nearest area. Falls back to the standard home
/// feed if location permission is denied or no area is found.
final areaFeedProvider = FutureProvider.autoDispose.family<List<Post>, int>((
  ref,
  page,
) async {
  final locationService = LocationService();
  final position = locationService.currentPosition;

  // Fall back to home feed if no location available.
  if (position == null) {
    final homeFeed = await ref.watch(homeFeedProvider(page).future);
    return homeFeed;
  }

  // Find nearest area.
  final nearestArea = await ref.watch(
    nearestAreaProvider((
      lat: position.latitude,
      lng: position.longitude,
    )).future,
  );

  if (nearestArea == null) {
    final homeFeed = await ref.watch(homeFeedProvider(page).future);
    return homeFeed;
  }

  final repo = ref.watch(postRepositoryProvider);
  final result = await repo.getAreaFeed(
    areaId: nearestArea.id,
    limit: 20,
    offset: page * 20,
  );
  return result.fold((_) => <Post>[], (posts) => posts);
});
