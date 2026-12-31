import 'package:dabbler/core/utils/instant.dart';
import 'package:dabbler/features/games/data/datasources/nearby_games_datasource.dart'
    show placeNameOf;

/// A game returned by the unified search RPC, which carries only its id and
/// title. Everything else comes from the game's `v_game_card` row and is null
/// when the read of those rows failed: unknown, never a stand-in value. (A
/// game the viewer has no row for is left out of the results.)
class GameSearchResult {
  final String id;
  final String title;
  final DateTime? startAt;
  final DateTime? endAt;
  final String? sportKey;
  final String? sportNameEn;
  final String? sportNameAr;

  /// The venue, else the Area.
  final String? place;
  final int? capacity;

  /// People in the game, by the view's `roster_count` (the count the game's
  /// own page and the game cards show).
  final int? playersIn;

  const GameSearchResult({
    required this.id,
    required this.title,
    this.startAt,
    this.endAt,
    this.sportKey,
    this.sportNameEn,
    this.sportNameAr,
    this.place,
    this.capacity,
    this.playersIn,
  });

  /// The `v_game_card` columns [withCard] reads.
  static const String cardColumns =
      'id, start_at, end_at, sport_key, sport_name_en, sport_name_ar, '
      'venue_name, area_name, capacity, roster_count';

  factory GameSearchResult.fromJson(Map<String, dynamic> json) =>
      GameSearchResult(
        id: (json['entity_id'] ?? json['id'] ?? '').toString(),
        title: (json['title'] ?? '').toString(),
      );

  /// This result with the details of its `v_game_card` [row].
  GameSearchResult withCard(Map<String, dynamic> row) => GameSearchResult(
    id: id,
    title: title,
    startAt: parseInstantLocal(row['start_at']),
    endAt: parseInstantLocal(row['end_at']),
    sportKey: row['sport_key'] as String?,
    sportNameEn: row['sport_name_en'] as String?,
    sportNameAr: row['sport_name_ar'] as String?,
    place: placeNameOf(row),
    capacity: (row['capacity'] as num?)?.toInt(),
    playersIn: (row['roster_count'] as num?)?.toInt(),
  );

  /// Whether the game is over at [now], by the game page's own rule.
  bool hasEnded(DateTime now) => endAt?.isBefore(now) ?? false;

  /// Whether both halves of "3/10 spots" are known.
  bool get hasSpots => playersIn != null && (capacity ?? 0) > 0;
}
