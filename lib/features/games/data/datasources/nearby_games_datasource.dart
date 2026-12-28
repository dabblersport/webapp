import 'package:dabbler/core/errors/request_timeout.dart';
import 'package:dabbler/core/utils/instant.dart';
import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/core/fp/result.dart';
import 'package:dabbler/features/location/domain/models/nearby_sort_order.dart';
import 'package:dabbler/core/data/supabase_remote_data_source.dart';
import 'package:dabbler/features/games/data/models/nearby_game_model.dart';
import 'package:dabbler/features/venues/domain/venue_listing_filters.dart'
    show haversineMeters;

abstract class NearbyGamesDatasource {
  Future<Result<List<NearbyGameModel>, Failure>> getNearbyGames({
    required double lat,
    required double lng,
    required int radiusMeters,
    String? sportId,
    NearbySortOrder sortOrder = NearbySortOrder.nearest,
  });

  /// Public upcoming games; with [areaIds] only those in those Areas (a city).
  /// With [originLat]/[originLng] each game carries its distance from there.
  Future<Result<List<NearbyGameModel>, Failure>> getAllGames({
    String? sportId,
    List<String>? areaIds,
    double? originLat,
    double? originLng,
  });

  /// The viewer's own upcoming games — created by them or where they're on
  /// the active roster. Location-independent (pinned "My games" section).
  Future<Result<List<NearbyGameModel>, Failure>> getMyUpcomingGames({
    String? sportId,
    double? originLat,
    double? originLng,
  });

  /// The viewer's games, coming, past and cancelled, newest first (Games
  /// history, KAN-1119): the ones they organised or took a place in, or with
  /// [organisedOnly] the first. At most [limit], starting before [before];
  /// with an origin each carries its distance from there.
  Future<Result<List<NearbyGameModel>, Failure>> getMyRecord({
    required bool organisedOnly,
    required int limit,
    DateTime? before,
    double? originLat,
    double? originLng,
  });
}

/// Reads only. KAN-743: `rpc_get_nearby_games` (KAN-723, B04) and
/// `v_game_card` (KAN-720, B01) are event-backed under the same names and
/// columns; every row's `id` is the game id.
class SupabaseNearbyGamesDatasource implements NearbyGamesDatasource {
  const SupabaseNearbyGamesDatasource(this._svc);

  final SupabaseService _svc;

  @override
  Future<Result<List<NearbyGameModel>, Failure>> getNearbyGames({
    required double lat,
    required double lng,
    required int radiusMeters,
    String? sportId,
    NearbySortOrder sortOrder = NearbySortOrder.nearest,
  }) => guardWithTimeout(() async {
    final response = await _svc.client.rpc(
      'rpc_get_nearby_games',
      params: {
        'p_lat': lat,
        'p_lng': lng,
        'p_radius_meters': radiusMeters,
        if (sportId != null) 'p_sport_id': sportId,
        'p_sort': sortOrder == NearbySortOrder.nearest ? 'distance' : 'default',
      },
    );

    final rows = <Map<String, dynamic>>[
      for (final r in response as List<dynamic>)
        Map<String, dynamic>.from(r as Map),
    ];
    await _fillPlaceNames(rows);
    return rows.map(NearbyGameModel.fromJson).toList();
  }, mapError: (e) => Failure.from(e));

  /// KAN-1092 QA: the RPC names only a venue, so a game held in an Area with
  /// no venue came back with no place. Fill those rows' `venue_name` from
  /// `v_game_card`'s `area_name`, the name the city list shows. A failed
  /// lookup leaves the rows as they are.
  Future<void> _fillPlaceNames(List<Map<String, dynamic>> rows) async {
    final missing = <String>[
      for (final r in rows)
        if (placeNameOf(r) == null) r['id'] as String,
    ];
    if (missing.isEmpty) return;
    try {
      final found =
          await _svc.client
                  .from(SupabaseConfig.vGameCardTable)
                  .select('id, venue_name, area_name')
                  .inFilter('id', missing)
              as List<dynamic>;
      final names = <String, String>{
        for (final f in found)
          if (placeNameOf(Map<String, dynamic>.from(f as Map)) case final n?)
            f['id'] as String: n,
      };
      for (final r in rows) {
        r['venue_name'] ??= names[r['id']];
      }
    } catch (_) {
      // Keep the RPC's rows; the card then shows the distance alone.
    }
  }

  static const _cardColumns =
      'id, title, sport_name_en, start_at, end_at, is_cancelled, '
      'venue_name, area_name, capacity, roster_count, sport_id, '
      'is_creator, is_joined, min_skill, max_skill, variant_name_en, '
      'variant_name_ar, host_verified, favorite_count, favourited_by_me, '
      'price_aed, latitude, longitude';

  @override
  Future<Result<List<NearbyGameModel>, Failure>> getAllGames({
    String? sportId,
    List<String>? areaIds,
    double? originLat,
    double? originLng,
  }) => guardWithTimeout(() async {
    // KAN-588: a city with no Area rows holds no game; ask nothing.
    if (areaIds != null && areaIds.isEmpty) return <NearbyGameModel>[];

    var query = _svc.client
        .from(SupabaseConfig.vGameCardTable)
        .select(_cardColumns);

    if (sportId != null) {
      query = query.eq('sport_id', sportId);
    }
    if (areaIds != null) {
      query = query.inFilter('area_id', areaIds);
    }

    final rows = await query.order('start_at').limit(100) as List<dynamic>;
    return mapGameCardRows(rows, originLat: originLat, originLng: originLng);
  }, mapError: (e) => Failure.from(e));

  @override
  Future<Result<List<NearbyGameModel>, Failure>> getMyUpcomingGames({
    String? sportId,
    double? originLat,
    double? originLng,
  }) => guardWithTimeout(() async {
    var query = _svc.client
        .from(SupabaseConfig.vGameCardTable)
        .select(_cardColumns)
        .or('is_creator.eq.true,is_joined.eq.true')
        .eq('is_cancelled', false)
        .gt('end_at', DateTime.now().toUtc().toIso8601String());

    if (sportId != null) {
      query = query.eq('sport_id', sportId);
    }

    final rows = await query.order('start_at').limit(50) as List<dynamic>;
    return mapGameCardRows(rows, originLat: originLat, originLng: originLng);
  }, mapError: (e) => Failure.from(e));

  @override
  Future<Result<List<NearbyGameModel>, Failure>> getMyRecord({
    required bool organisedOnly,
    required int limit,
    DateTime? before,
    double? originLat,
    double? originLng,
  }) => guardWithTimeout(() async {
    var query = _svc.client
        .from(SupabaseConfig.vGameCardTable)
        .select(_cardColumns)
        .or(
          organisedOnly
              ? 'is_creator.eq.true'
              : 'is_creator.eq.true,is_joined.eq.true',
        );
    if (before != null) {
      query = query.lt('start_at', before.toUtc().toIso8601String());
    }
    final rows =
        await query.order('start_at', ascending: false).limit(limit)
            as List<dynamic>;
    return mapGameCardRows(rows, originLat: originLat, originLng: originLng);
  }, mapError: (e) => Failure.from(e));
}

/// Maps v_game_card rows to [NearbyGameModel] (status computed here — the
/// view has no status column; distance is 0 unless an origin is given and the row has coordinates;
/// price_aed is passed through).
List<NearbyGameModel> mapGameCardRows(
  List<dynamic> rows, {
  double? originLat,
  double? originLng,
}) {
  final now = DateTime.now();
  return rows.map((r) {
    final row = Map<String, dynamic>.from(r as Map);
    final startAt = parseInstantLocal(row['start_at']);
    final endAt = parseInstantLocal(row['end_at']);
    final isCancelled = row['is_cancelled'] as bool? ?? false;

    final String status;
    if (isCancelled) {
      status = 'cancelled';
    } else if (startAt != null && now.isBefore(startAt)) {
      status = 'upcoming';
    } else if (startAt != null &&
        endAt != null &&
        now.isAfter(startAt) &&
        now.isBefore(endAt)) {
      status = 'live';
    } else {
      status = 'ended';
    }

    final capacity = row['capacity'] as int? ?? 0;
    final rosterCount = row['roster_count'] as int? ?? 0;

    return NearbyGameModel(
      id: row['id'] as String,
      title: row['title'] as String? ?? 'Untitled Game',
      sportName: row['sport_name_en'] as String?,
      sportId: row['sport_id'] as String?,
      scheduledAt: startAt,
      status: status,
      venueName: placeNameOf(row),
      distanceMeters: _distanceFrom(originLat, originLng, row),
      playerCount: rosterCount,
      spotsRemaining: capacity > 0 ? capacity - rosterCount : null,
      isPublic: true,
      isCreated: row['is_creator'] as bool? ?? false,
      isJoined: row['is_joined'] as bool? ?? false,
      minSkill: row['min_skill'] as int?,
      maxSkill: row['max_skill'] as int?,
      endAt: endAt,
      variantNameEn: row['variant_name_en'] as String?,
      variantNameAr: row['variant_name_ar'] as String?,
      hostVerified: row['host_verified'] as bool? ?? false,
      favoriteCount: (row['favorite_count'] as num?)?.toInt() ?? 0,
      favouritedByMe: row['favourited_by_me'] as bool? ?? false,
      priceAed: (row['price_aed'] as num?)?.toDouble(),
    );
  }).toList();
}

/// A game card's place: its venue, else its Area (the city list's rule).
String? placeNameOf(Map<String, dynamic> row) {
  for (final key in const <String>['venue_name', 'area_name']) {
    final v = row[key] as String?;
    if (v != null && v.isNotEmpty) return v;
  }
  return null;
}

double _distanceFrom(double? lat, double? lng, Map<String, dynamic> row) {
  final la = (row['latitude'] as num?)?.toDouble();
  final lo = (row['longitude'] as num?)?.toDouble();
  if (lat == null || lng == null || la == null || lo == null) return 0;
  return haversineMeters(lat, lng, la, lo);
}
