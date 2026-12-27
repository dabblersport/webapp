// KAN-1113: reads the games behind the sport profile tracker.

import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/core/errors/request_timeout.dart';
import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/core/fp/result.dart';
import 'package:dabbler/core/utils/instant.dart';
import 'package:dabbler/features/post_activity/data/post_activity_repository.dart';
import 'package:dabbler/features/profile/domain/models/sport_tracker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SportTrackerRepository {
  const SportTrackerRepository(this._db, this._results);

  final SupabaseClient _db;
  final PostActivityRepository _results;

  /// How many recent matches the rail shows.
  static const int recentLimit = 5;

  // The live view has no `event_id`: a game and its event share one id.
  static const String _columns =
      'id, start_at, end_at, is_cancelled, venue_name, area_name';

  /// The tracker of [userId] in [sportId]. Counts only what the signed-in
  /// viewer may see: `game_roster` and `v_game_card` both gate their rows.
  Future<Result<SportTracker, Failure>> load({
    required String userId,
    required String sportId,
  }) => guardWithTimeout(() async {
    final viewer = _db.auth.currentUser?.id;
    final isOwn = viewer != null && viewer == userId;

    final roster = await _db
        .from(SupabaseConfig.gameRosterTable)
        .select('game_id')
        .eq('user_id', userId)
        .eq('status', 'active')
        .neq('role', 'spectator');
    final ids = {for (final r in roster) r['game_id'] as String};
    if (ids.isEmpty) return SportTracker.fromGames(const []);

    var query = _db
        .from(SupabaseConfig.vGameCardTable)
        .select(_columns)
        .eq('sport_id', sportId)
        .lt('end_at', DateTime.now().toUtc().toIso8601String());
    // The viewer's own games have a flag; anyone else's need the id list.
    query = isOwn
        ? query.eq('is_joined', true)
        : query.inFilter('id', ids.toList());
    final rows = await query.order('start_at', ascending: false);

    final games = [
      for (final r in rows)
        if (ids.contains(r['id'])) ?_game(r),
    ];
    final recent = SportTracker.finished(games).take(recentLimit).toList();
    return SportTracker.fromGames(
      games,
      recent: await _matches(recent, userId, isOwn: isOwn),
    );
  });

  /// Writes the owner's settings for one sport. A null level means that row
  /// does not exist and is left alone.
  Future<Result<void, Failure>> savePreferences({
    required String profileId,
    required String sportKey,
    int? skillLevel,
    String? position,
    int? organiserLevel,
  }) => guardWithTimeout(() async {
    final sport = sportKey.toLowerCase();
    if (skillLevel != null) {
      await _db
          .from(SupabaseConfig.sportProfilesTable)
          .update({'skill_level': skillLevel, 'primary_position': ?position})
          .eq('profile_id', profileId)
          .eq('sport', sport);
    }
    if (organiserLevel != null) {
      await _db
          .from(SupabaseConfig.organiserTable)
          .update({'organiser_level': organiserLevel})
          .eq('profile_id', profileId)
          .eq('sport', sport);
    }
  });

  static TrackedGame? _game(Map<String, dynamic> r) {
    final start = parseInstantLocal(r['start_at']);
    final end = parseInstantLocal(r['end_at']);
    if (start == null || end == null) return null;
    return TrackedGame(
      id: r['id'] as String,
      eventId: r['id'] as String,
      startAt: start,
      endAt: end,
      isCancelled: r['is_cancelled'] == true,
      venueName: (r['venue_name'] ?? r['area_name']) as String?,
    );
  }

  Future<List<SportMatch>> _matches(
    List<TrackedGame> games,
    String userId, {
    required bool isOwn,
  }) async {
    if (games.isEmpty) return const [];
    final players = await _players(games, userId);
    final scores = await Future.wait([
      for (final g in games) isOwn ? _score(g) : Future.value(),
    ]);
    return [
      for (final (i, g) in games.indexed)
        SportMatch(
          game: g,
          players: players[g.id] ?? const [],
          score: scores[i],
        ),
    ];
  }

  /// The rosters of [games]; a failure leaves the names out, not the matches.
  Future<Map<String, List<MatchPlayer>>> _players(
    List<TrackedGame> games,
    String userId,
  ) async {
    final result = await guardWithTimeout(
      () => _db
          .from(SupabaseConfig.gameRosterTable)
          .select(
            'game_id, user_id, profiles(display_name, username, avatar_url)',
          )
          .inFilter('game_id', [for (final g in games) g.id])
          .eq('status', 'active')
          .neq('role', 'spectator')
          .order('joined_at'),
    );
    final byGame = <String, List<MatchPlayer>>{};
    for (final r in result.fold((_) => const [], (rows) => rows)) {
      final profile = r['profiles'] as Map?;
      final player = MatchPlayer(
        userId: r['user_id'] as String,
        name:
            (profile?['display_name'] ?? profile?['username'] ?? '') as String,
        avatarUrl: profile?['avatar_url'] as String?,
      );
      final list = byGame.putIfAbsent(r['game_id'] as String, () => []);
      player.userId == userId ? list.insert(0, player) : list.add(player);
    }
    return byGame;
  }

  /// The confirmed score from the viewer's own declared side. Only a
  /// participant may read a result, and only their own side is recorded.
  Future<MatchScore?> _score(TrackedGame game) async {
    final event = game.eventId;
    if (event == null) return null;
    final tally = (await _results.result(event)).fold((_) => null, (t) => t);
    final score = tally?.finalScore;
    final mine = tally?.mine;
    if (score == null || mine == null) return null;
    return mine.side == 'b'
        ? MatchScore(own: score.b, other: score.a)
        : MatchScore(own: score.a, other: score.b);
  }
}
