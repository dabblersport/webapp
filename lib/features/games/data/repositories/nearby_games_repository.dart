import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/core/fp/result.dart';
import 'package:dabbler/features/location/domain/models/nearby_sort_order.dart';
import 'package:dabbler/features/games/data/datasources/nearby_games_datasource.dart';
import 'package:dabbler/features/games/data/models/nearby_game_model.dart';

abstract class NearbyGamesRepository {
  Future<Result<List<NearbyGameModel>, Failure>> getNearbyGames({
    required double lat,
    required double lng,
    required int radiusMeters,
    String? sportId,
    NearbySortOrder sortOrder = NearbySortOrder.nearest,
  });

  Future<Result<List<NearbyGameModel>, Failure>> getAllGames({
    String? sportId,
    List<String>? areaIds,
    double? originLat,
    double? originLng,
  });

  Future<Result<List<NearbyGameModel>, Failure>> getMyUpcomingGames({
    String? sportId,
    double? originLat,
    double? originLng,
  });

  /// See [NearbyGamesDatasource.getMyRecord].
  Future<Result<List<NearbyGameModel>, Failure>> getMyRecord({
    required bool organisedOnly,
    required int limit,
    DateTime? before,
    double? originLat,
    double? originLng,
  });
}

class NearbyGamesRepositoryImpl implements NearbyGamesRepository {
  const NearbyGamesRepositoryImpl(this._datasource);

  final NearbyGamesDatasource _datasource;

  @override
  Future<Result<List<NearbyGameModel>, Failure>> getNearbyGames({
    required double lat,
    required double lng,
    required int radiusMeters,
    String? sportId,
    NearbySortOrder sortOrder = NearbySortOrder.nearest,
  }) => _datasource.getNearbyGames(
    lat: lat,
    lng: lng,
    radiusMeters: radiusMeters,
    sportId: sportId,
    sortOrder: sortOrder,
  );

  @override
  Future<Result<List<NearbyGameModel>, Failure>> getAllGames({
    String? sportId,
    List<String>? areaIds,
    double? originLat,
    double? originLng,
  }) => _datasource.getAllGames(
    sportId: sportId,
    areaIds: areaIds,
    originLat: originLat,
    originLng: originLng,
  );

  @override
  Future<Result<List<NearbyGameModel>, Failure>> getMyUpcomingGames({
    String? sportId,
    double? originLat,
    double? originLng,
  }) => _datasource.getMyUpcomingGames(
    sportId: sportId,
    originLat: originLat,
    originLng: originLng,
  );

  @override
  Future<Result<List<NearbyGameModel>, Failure>> getMyRecord({
    required bool organisedOnly,
    required int limit,
    DateTime? before,
    double? originLat,
    double? originLng,
  }) => _datasource.getMyRecord(
    organisedOnly: organisedOnly,
    limit: limit,
    before: before,
    originLat: originLat,
    originLng: originLng,
  );
}
