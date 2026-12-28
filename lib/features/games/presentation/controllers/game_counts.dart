/// How a user stands on a game's roster. Only [joined] and [confirmed] count
/// as taking part; a user who left, was removed or sits on the waitlist does
/// not.
enum GameParticipation { joined, confirmed, left, removed, waitlisted }

extension GameParticipationX on GameParticipation {
  bool get takesPart =>
      this == GameParticipation.joined || this == GameParticipation.confirmed;

  /// The roster's stored status: `active` is a joined seat.
  static GameParticipation? fromRoster(String? status) => switch (status) {
    'active' || 'joined' => GameParticipation.joined,
    'confirmed' => GameParticipation.confirmed,
    'left' => GameParticipation.left,
    'removed' => GameParticipation.removed,
    'waitlisted' || 'waitlist' => GameParticipation.waitlisted,
    _ => null,
  };
}

/// One game as the counts see it.
class GameCountRow {
  const GameCountRow({
    required this.id,
    required this.startAt,
    required this.isCancelled,
    this.isOrganiser = false,
    this.participation,
    this.title,
    this.sportId,
    this.venueName,
    this.capacity,
    this.rosterCount,
    this.seriesFrequency,
    this.endAt,
  });

  final String id;

  /// KAN-1100: the venue (or area) name the profile game cards print.
  final String? venueName;

  /// KAN-1100: the game's places, for the `filled` figure; null is unknown.
  final int? capacity;

  /// KAN-1100: active players on the roster.
  final int? rosterCount;

  /// KAN-1100: `weekly` or `biweekly` for a series game, null for a one-off.
  final String? seriesFrequency;

  /// Places left, or null when the capacity or roster is unknown.
  int? get spotsLeft => capacity == null || rosterCount == null
      ? null
      : (capacity! - rosterCount!).clamp(0, capacity!);

  /// KAN-1074 D16a: the sport, so a row with no title can name its sport.
  final String? sportId;

  /// The game's title, for rows that list it.
  final String? title;
  final DateTime startAt;

  /// KAN-1119: when it ends, so a game being played is not listed as ended;
  /// null is unknown.
  final DateTime? endAt;

  /// Over at [now]; the start stands for an unknown end.
  bool endedAt(DateTime now) => (endAt ?? startAt).isBefore(now);
  final bool isCancelled;

  /// The user created the game.
  final bool isOrganiser;

  /// The user's roster standing; null when they hold no seat.
  final GameParticipation? participation;
}

/// The three Contributor profile figures. Each is a count of distinct game
/// ids; meetups are not games and are not counted.
class GameCounts {
  const GameCounts({
    required this.played,
    required this.organised,
    required this.upcoming,
    this.upcomingGames = const <GameCountRow>[],
    this.organisedGames = const <GameCountRow>[],
  });

  final int played;
  final int organised;
  final int upcoming;

  /// The upcoming games, soonest first.
  final List<GameCountRow> upcomingGames;

  /// The organised games, soonest first.
  final List<GameCountRow> organisedGames;
}

/// Played: distinct games the user took part in (joined or confirmed), not
/// cancelled, already started. Organised: distinct games the user created,
/// not cancelled, past and future. Upcoming: distinct games joined or
/// organised, not cancelled, not yet started, soonest first.
GameCounts computeGameCounts(Iterable<GameCountRow> rows, {DateTime? now}) {
  final DateTime at = now ?? DateTime.now();
  final Map<String, GameCountRow> byId = <String, GameCountRow>{};
  for (final GameCountRow r in rows) {
    if (r.isCancelled) continue;
    final GameCountRow? seen = byId[r.id];
    byId[r.id] = seen == null
        ? r
        : GameCountRow(
            id: r.id,
            title: seen.title ?? r.title,
            sportId: seen.sportId ?? r.sportId,
            venueName: seen.venueName ?? r.venueName,
            capacity: seen.capacity ?? r.capacity,
            rosterCount: seen.rosterCount ?? r.rosterCount,
            seriesFrequency: seen.seriesFrequency ?? r.seriesFrequency,
            startAt: seen.startAt,
            endAt: seen.endAt ?? r.endAt,
            isCancelled: false,
            isOrganiser: seen.isOrganiser || r.isOrganiser,
            participation: (seen.participation?.takesPart ?? false)
                ? seen.participation
                : r.participation ?? seen.participation,
          );
  }
  int played = 0;
  final List<GameCountRow> organised = <GameCountRow>[];
  final List<GameCountRow> upcoming = <GameCountRow>[];
  for (final GameCountRow r in byId.values) {
    final bool takesPart = r.participation?.takesPart ?? false;
    final bool future = r.startAt.isAfter(at);
    if (takesPart && !future) played++;
    if (r.isOrganiser) organised.add(r);
    if ((takesPart || r.isOrganiser) && future) upcoming.add(r);
  }
  int byStart(GameCountRow a, GameCountRow b) => a.startAt.compareTo(b.startAt);
  organised.sort(byStart);
  upcoming.sort(byStart);
  return GameCounts(
    played: played,
    organised: organised.length,
    upcoming: upcoming.length,
    upcomingGames: upcoming,
    organisedGames: organised,
  );
}

/// KAN-1101: how close an unfilled game must be to ask for its organiser's
/// attention. `Profiles.dc.html` states no number: it lists the game two days
/// away that is two short and leaves out the one four days away that is one
/// short.
const Duration needsPlayersWindow = Duration(days: 3);

/// The organised games of [rows] that start within [needsPlayersWindow] of
/// [now] and still have places, soonest first. A game whose capacity or
/// headcount is unknown is never listed.
List<GameCountRow> gamesNeedingPlayers(
  Iterable<GameCountRow> rows, {
  required DateTime now,
}) =>
    rows
        .where(
          (GameCountRow r) =>
              r.isOrganiser &&
              !r.isCancelled &&
              r.startAt.isAfter(now) &&
              r.startAt.difference(now) < needsPlayersWindow &&
              (r.spotsLeft ?? 0) > 0,
        )
        .toList()
      ..sort(
        (GameCountRow a, GameCountRow b) => a.startAt.compareTo(b.startAt),
      );

/// The rows an owner's profile list shows before View all (KAN-1119).
const int profileShortList = 3;

/// [rows] as the profile lists them: the ones not over yet, soonest first,
/// then the ended ones, most recent first.
List<GameCountRow> organisedOrder(List<GameCountRow> rows, DateTime now) {
  int byStart(GameCountRow a, GameCountRow b) => a.startAt.compareTo(b.startAt);
  return <GameCountRow>[
    ...rows.where((GameCountRow r) => !r.endedAt(now)).toList()..sort(byStart),
    ...(rows.where((GameCountRow r) => r.endedAt(now)).toList()..sort(byStart))
        .reversed,
  ];
}
