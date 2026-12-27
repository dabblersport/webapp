import 'package:dabbler/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dabbler/core/cache/cache_providers.dart';
import 'package:dabbler/core/fp/result.dart';

import 'package:dabbler/features/location/domain/models/nearby_sort_order.dart';
import 'package:dabbler/features/location/providers/active_location_provider.dart';
import 'package:dabbler/features/location/providers/listing_city.dart';
import 'package:dabbler/core/data/supabase_remote_data_source.dart';
import 'package:dabbler/features/games/data/datasources/nearby_games_datasource.dart';
import 'package:dabbler/features/games/data/models/nearby_game_model.dart';
import 'package:dabbler/features/games/data/repositories/favorites_repository.dart';
import 'package:dabbler/features/games/data/repositories/nearby_games_repository.dart';

// =============================================================================
// PROVIDERS
// =============================================================================

final nearbyGamesDatasourceProvider = Provider<NearbyGamesDatasource>((ref) {
  return SupabaseNearbyGamesDatasource(ref.watch(supabaseServiceProvider));
});

final nearbyGamesRepositoryProvider = Provider<NearbyGamesRepository>((ref) {
  return NearbyGamesRepositoryImpl(ref.watch(nearbyGamesDatasourceProvider));
});

/// The radius preselected in the distance picker when the viewer turns the
/// filter on. The list itself opens with no distance filter.
const int kGamesDefaultRadiusMeters = 5000;

/// The games list's sort, or null for the default: "Starting soonest" (start
/// time ascending, CEO 2026-10-08), which shows no rail chip. "Nearest" is an
/// option, and a chip when chosen; without a location it stays a chip only,
/// since the unlocated query is always in start-time order.
final nearbyGameSortProvider = StateProvider<NearbySortOrder?>((ref) => null);

/// Whether the "nearby" distance filter is active on the games list. Off by
/// default (CEO 2026-11-26: no default distance filter, no chip, no badge);
/// on only once the viewer picks a distance.
final nearbyGamesFilterEnabledProvider = StateProvider<bool>((ref) => false);

/// The games list's own radius, in metres — the preset shown when the viewer
/// turns the distance filter on. Kept apart from the location's saved radius so the
/// games default does not move other listings.
final gamesRadiusProvider = StateProvider<int>(
  (ref) => kGamesDefaultRadiusMeters,
);

// =============================================================================
// LIST FILTERS (client-side, applied to the fetched list)
// =============================================================================

enum GamesDateFilter { any, today, tomorrow, thisWeek, thisWeekend }

extension GamesDateFilterLabel on GamesDateFilter {
  String get label => switch (this) {
    GamesDateFilter.any => 'Any date',
    GamesDateFilter.today => 'Today',
    GamesDateFilter.tomorrow => 'Tomorrow',
    GamesDateFilter.thisWeek => 'This week',
    GamesDateFilter.thisWeekend => 'This weekend',
  };

  /// Whether a game at [scheduledAt] falls in this window, seen from [now].
  ///
  /// "This weekend" is the UAE weekend, Saturday and Sunday (since 2022): the
  /// coming Saturday and Sunday, or what is left of them when [now] is already
  /// on one. A Friday is not weekend. Days are local calendar days.
  bool matches(DateTime? scheduledAt, DateTime now) {
    if (this == GamesDateFilter.any) return true;
    if (scheduledAt == null) return false;
    final today = DateTime(now.year, now.month, now.day);
    final gameDay = DateTime(
      scheduledAt.year,
      scheduledAt.month,
      scheduledAt.day,
    );
    final diff = gameDay.difference(today).inDays;
    return switch (this) {
      GamesDateFilter.any => true,
      GamesDateFilter.today => diff == 0,
      GamesDateFilter.tomorrow => diff == 1,
      GamesDateFilter.thisWeek => diff >= 0 && diff < 7,
      GamesDateFilter.thisWeekend =>
        diff >= 0 &&
            diff <= (DateTime.sunday - now.weekday) % 7 &&
            (gameDay.weekday == DateTime.saturday ||
                gameDay.weekday == DateTime.sunday),
    };
  }
}

/// Date window filter for the games list.
final gamesDateFilterProvider = StateProvider<GamesDateFilter>(
  (ref) => GamesDateFilter.any,
);

/// Skill-level filter — the app's one three-level scale (Beginner 1-3,
/// Intermediate 4-6, Advanced 7-10), the same as the game and meetup
/// composers' skill pickers (min_skill/max_skill on the game).
enum GamesSkillFilter { any, beginner, intermediate, advanced }

extension GamesSkillFilterX on GamesSkillFilter {
  String get label => switch (this) {
    GamesSkillFilter.any => 'Any skill',
    GamesSkillFilter.beginner => 'Beginner',
    GamesSkillFilter.intermediate => 'Intermediate',
    GamesSkillFilter.advanced => 'Advanced',
  };

  (int, int)? get range => switch (this) {
    GamesSkillFilter.any => null,
    GamesSkillFilter.beginner => (1, 3),
    GamesSkillFilter.intermediate => (4, 6),
    GamesSkillFilter.advanced => (7, 10),
  };

  /// A game matches when its skill window overlaps this tier. Games without
  /// a skill range are open to everyone and always match.
  bool matches(int? gameMin, int? gameMax) {
    final r = range;
    if (r == null) return true;
    if (gameMin == null && gameMax == null) return true;
    final gMin = gameMin ?? 1;
    final gMax = gameMax ?? 10;
    return gMin <= r.$2 && gMax >= r.$1;
  }
}

/// The tier name for a skill window, by its lower bound — the same bands the
/// skill filter uses — or null when the game sets no skill range.
GamesSkillFilter? gamesSkillTierFor(int? min, int? max) {
  final level = min ?? max;
  if (level == null) return null;
  for (final tier in GamesSkillFilter.values) {
    final r = tier.range;
    if (r != null && level >= r.$1 && level <= r.$2) return tier;
  }
  return null;
}

/// The tier's localised name.
String gamesSkillTierLabel(AppLocalizations l, GamesSkillFilter f) =>
    switch (f) {
      GamesSkillFilter.any => l.listing_skill_any,
      GamesSkillFilter.beginner => l.listing_skill_beginner,
      GamesSkillFilter.intermediate => l.listing_skill_intermediate,
      GamesSkillFilter.advanced => l.listing_skill_advanced,
    };

/// Selected skill tier for the games list.
final gamesSkillFilterProvider = StateProvider<GamesSkillFilter>(
  (ref) => GamesSkillFilter.any,
);

// =============================================================================
// PARAMS
// =============================================================================

/// Parameters that drive a games query.
/// lat/lng/radiusMeters are null when no location filter is active. [city]
/// (KAN-588) scopes the unlocated list to the selected city.
typedef NearbyGamesParams = ({
  double? lat,
  double? lng,
  int? radiusMeters,
  String? sportId,
  NearbySortOrder sortOrder,
  ListingCity? city,
});

// =============================================================================
// MAIN PROVIDER
// =============================================================================

/// Fetches games. When lat/lng are null, returns the public upcoming games of
/// the selected city ([NearbyGamesParams.city]; all of them when there is none).
/// When lat/lng and a radius are provided, uses the PostGIS RPC for proximity
/// filtering; lat/lng without a radius keep the city list with distances.
final nearbyGamesProvider = FutureProvider.autoDispose
    .family<List<NearbyGameModel>, NearbyGamesParams>((ref, params) {
      final repo = ref.read(nearbyGamesRepositoryProvider);

      final lat = params.lat;
      final lng = params.lng;
      final city = params.city;
      // KAN-605: stale-while-revalidate; the first page for this filter set
      // is kept on the device per account.
      return swrFetch<List<NearbyGameModel>>(
        ref,
        key:
            'games.list.${_geo(lat)}.${_geo(lng)}.${params.radiusMeters}'
            '.${params.sportId}.${params.sortOrder.name}'
            '.${city == null ? 'x' : '${city.name}|${city.country}|${city.countryCode}'}',
        fetch: () async {
          // The Areas of the city, resolved before the query so a city change
          // never serves the previous city's rows (KAN-588).
          // A location with no radius (Play's "Nearest" at any distance):
          // the city's list, each game with its distance from there.
          final radius = params.radiusMeters;
          final useRpc = lat != null && lng != null && radius != null;
          final List<String>? areaIds = !useRpc && city != null
              ? await ref.read(listingCityAreaIdsProvider(city).future)
              : null;
          final result = useRpc
              ? await repo.getNearbyGames(
                  lat: lat,
                  lng: lng,
                  radiusMeters: radius,
                  sportId: params.sportId,
                  sortOrder: params.sortOrder,
                )
              : await repo.getAllGames(
                  sportId: params.sportId,
                  areaIds: areaIds,
                  originLat: lat,
                  originLng: lng,
                );
          return result.fold((f) => throw Exception(f.message), (g) => g);
        },
        encode: (games) => [for (final g in games) g.toJson()],
        decode: (json) => [
          for (final j in (json as List))
            NearbyGameModel.fromJson(Map<String, dynamic>.from(j as Map)),
        ],
      );
    });

String _geo(double? v) => v == null ? 'x' : v.toStringAsFixed(3);

/// The viewer's own upcoming games (created or joined), pinned at the top of
/// the games list. Location-independent — a quick game without a venue never
/// shows in the nearby results but still belongs here. Param = sportId.
final myPinnedGamesProvider = FutureProvider.autoDispose
    .family<List<NearbyGameModel>, String?>((ref, sportId) {
      final svc = ref.read(supabaseServiceProvider);
      if (svc.client.auth.currentUser == null) {
        return Future.value(const <NearbyGameModel>[]);
      }

      // The tiles say how far each game is, when there is a location.
      final from = ref.watch(
        activeLocationProvider.select((v) {
          final at = v.valueOrNull;
          return at is ActiveLocationReady
              ? (lat: at.location.lat, lng: at.location.lng)
              : null;
        }),
      );
      final repo = ref.read(nearbyGamesRepositoryProvider);
      return swrFetch<List<NearbyGameModel>>(
        ref,
        key: 'games.mine.$sportId.${_geo(from?.lat)}.${_geo(from?.lng)}',
        fetch: () async {
          final result = await repo.getMyUpcomingGames(
            sportId: sportId,
            originLat: from?.lat,
            originLng: from?.lng,
          );
          return result.fold((f) => throw Exception(f.message), (g) => g);
        },
        encode: (games) => [for (final g in games) g.toJson()],
        decode: (json) => [
          for (final j in (json as List))
            NearbyGameModel.fromJson(Map<String, dynamic>.from(j as Map)),
        ],
      );
    });

// =============================================================================
// FAVOURITES (the card's heart; not likes)
// =============================================================================

final favoritesRepositoryProvider = Provider<FavoritesRepository>((ref) {
  return SupabaseFavoritesRepository(ref.watch(supabaseServiceProvider));
});

/// Whether a viewer is signed in, for the heart: signed out, a tap is ignored.
final favouriteSignedInProvider = Provider<bool>((ref) {
  try {
    return ref.watch(supabaseServiceProvider).client.auth.currentUser != null;
  } catch (_) {
    return false;
  }
});

/// The viewer's favourite changes this session, by game id, laid over the
/// fetched rows so a toggle shows at once on every list that holds the game.
final gameFavouriteOverridesProvider =
    StateProvider<Map<String, FavoriteState>>((ref) => const {});

/// [game] with this session's favourite change applied.
NearbyGameModel gameWithFavourite(
  Map<String, FavoriteState> overrides,
  NearbyGameModel game,
) {
  final o = overrides[game.id];
  return o == null
      ? game
      : game.withFavourite(favourited: o.favourited, count: o.count);
}

/// Toggles the favourite on [game]: optimistic, then the server's answer, or
/// back to where it was on error. Returns false when nothing was sent (signed
/// out) or the call failed.
Future<bool> toggleGameFavourite(
  ProviderContainer container,
  NearbyGameModel game,
) async {
  if (!container.read(favouriteSignedInProvider)) return false;
  final overrides = container.read(gameFavouriteOverridesProvider.notifier);
  final before = gameWithFavourite(overrides.state, game);
  final FavoriteState previous = (
    favourited: before.favouritedByMe,
    count: before.favoriteCount,
  );
  final next = !previous.favourited;
  overrides.state = {
    ...overrides.state,
    game.id: (
      favourited: next,
      count: next
          ? previous.count + 1
          : (previous.count > 0 ? previous.count - 1 : 0),
    ),
  };
  final result = await container
      .read(favoritesRepositoryProvider)
      .toggle(FavoriteTarget.game, game.id);
  if (result case Ok(:final value)) {
    overrides.state = {...overrides.state, game.id: value};
    return true;
  }
  overrides.state = {...overrides.state, game.id: previous};
  return false;
}
