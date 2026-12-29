// KAN-1113: the sport profile tracker's figures, worked out from the games a
// profile took part in. Nothing here is stored: every number comes from rows
// the viewer may already read, and an unknown stays null, never zero.

import 'package:flutter/foundation.dart';

/// One past game the profile was on the roster of.
@immutable
class TrackedGame {
  const TrackedGame({
    required this.id,
    required this.eventId,
    required this.startAt,
    required this.endAt,
    this.isCancelled = false,
    this.venueName,
  });

  final String id;

  /// The game's event, which results are kept under.
  final String? eventId;
  final DateTime startAt;
  final DateTime endAt;
  final bool isCancelled;
  final String? venueName;

  /// Scheduled length; 0 for a row whose end is not after its start.
  int get minutes {
    final m = endAt.difference(startAt).inMinutes;
    return m > 0 ? m : 0;
  }
}

/// A player of a recent match, as they named themselves.
@immutable
class MatchPlayer {
  const MatchPlayer({required this.userId, required this.name, this.avatarUrl});

  final String userId;
  final String name;
  final String? avatarUrl;

  /// "Moataz" of "Moataz Mustapha".
  String get firstName => name.trim().split(RegExp(r'\s+')).first;
}

/// A confirmed score read from the profile's own side.
@immutable
class MatchScore {
  const MatchScore({required this.own, required this.other});

  final int own;
  final int other;
}

@immutable
class SportMatch {
  const SportMatch({required this.game, this.players = const [], this.score});

  final TrackedGame game;

  /// Everyone on the roster, the profile first.
  final List<MatchPlayer> players;

  /// Null when no result is confirmed, or the viewer may not read it.
  final MatchScore? score;

  /// The roster has no team column, so the sides are known only one against
  /// one.
  bool get sidesKnown => players.length == 2;
}

@immutable
class SportTracker {
  const SportTracker({
    required this.past,
    required this.completed,
    required this.minutes,
    this.recent = const [],
  });

  /// Counts [games], all of them already over.
  factory SportTracker.fromGames(
    List<TrackedGame> games, {
    List<SportMatch> recent = const [],
  }) {
    final done = finished(games);
    return SportTracker(
      past: games.length,
      completed: done.length,
      minutes: done.fold(0, (sum, g) => sum + g.minutes),
      recent: recent,
    );
  }

  /// The games that were played, i.e. not cancelled.
  static List<TrackedGame> finished(List<TrackedGame> games) => [
    for (final g in games)
      if (!g.isCancelled) g,
  ];

  /// Past games, cancelled ones included.
  final int past;
  final int completed;
  final int minutes;

  /// Newest first.
  final List<SportMatch> recent;

  /// The share of past games that went ahead, 0–1.
  double get completion => past == 0 ? 0 : completed / past;
}
