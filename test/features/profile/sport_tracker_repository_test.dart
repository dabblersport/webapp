// KAN-1113: the sport profile tracker counts only finished, joined games, and
// never turns a failure into a zero.
import 'dart:convert';

import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/core/fp/result.dart';
import 'package:dabbler/features/post_activity/data/post_activity_repository.dart';
import 'package:dabbler/features/profile/data/repositories/sport_tracker_repository.dart';
import 'package:dabbler/features/profile/domain/models/sport_tracker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../helpers/supabase_test_client.dart';

class _NoResults implements PostActivityRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('a visitor must not ask for a result');
}

Map<String, dynamic> _card(String id, int day, {bool cancelled = false}) => {
  'id': id,
  'start_at': '2026-09-${day}T18:00:00Z',
  'end_at': '2026-09-${day}T19:30:00Z',
  'is_cancelled': cancelled,
  'venue_name': null,
  'area_name': 'Zamalek',
};

void main() {
  late List<http.Request> seen;
  setUp(() => seen = []);

  SportTrackerRepository repo(
    List<Map<String, dynamic>> cards, {
    bool fail = false,
  }) => SportTrackerRepository(
    buildTestSupabaseClient((r) async {
      seen.add(r);
      if (r.method == 'PATCH') return emptyOkResponse(request: r);
      if (r.url.path == '/rest/v1/v_game_card') {
        return fail
            ? postgrestErrorResponse(message: 'boom', request: r)
            : jsonListResponse(cards, request: r);
      }
      final q = r.url.queryParameters;
      if (q['select'] == 'game_id') {
        return jsonListResponse([
          for (final id in ['a', 'b', 'c']) {'game_id': id},
        ], request: r);
      }
      return jsonListResponse([
        for (final (u, n) in [('u2', 'Rami Haddad'), ('u1', 'Aisha Khan')])
          {
            'game_id': 'a',
            'user_id': u,
            'profiles': {'display_name': n, 'username': u, 'avatar_url': null},
          },
      ], request: r);
    }),
    _NoResults(),
  );

  Future<Result<SportTracker, Failure>> load(SportTrackerRepository r) =>
      r.load(userId: 'u1', sportId: 's1');

  test('counts finished games; a cancelled one lowers the share', () async {
    final t = (await load(
      repo([
        _card('a', 14),
        _card('b', 12, cancelled: true),
        _card('c', 10),
        _card('not-on-roster', 9),
      ]),
    )).requireValue;

    expect(t.past, 3);
    expect(t.completed, 2);
    expect(t.minutes, 180);
    expect(t.completion, closeTo(2 / 3, 0.001));
    expect(t.recent.map((m) => m.game.id), ['a', 'c']);
    expect(t.recent.first.game.venueName, 'Zamalek');
    // The profile comes first, whatever the roster order.
    expect(t.recent.first.players.map((p) => p.firstName), ['Aisha', 'Rami']);
    expect(t.recent.first.sidesKnown, isTrue);
    expect(t.recent.first.score, isNull);

    final q = seen
        .firstWhere((r) => r.url.path == '/rest/v1/v_game_card')
        .url
        .queryParameters;
    // Only columns the live view has; an unknown one fails the whole read.
    expect(
      q['select']!.replaceAll(' ', ''),
      'id,start_at,end_at,is_cancelled,venue_name,area_name',
    );
    expect(q['sport_id'], 'eq.s1');
    expect(q['end_at'], startsWith('lt.'));
    expect(q['id'], contains('a'));
    expect(seen.where((r) => r.url.path == '/rest/v1/games'), isEmpty);
  });

  test('a failed read is an error, not an empty tracker', () async {
    expect((await load(repo(const [], fail: true))).isFailure, isTrue);
  });

  test('no past games counts nothing and divides by nothing', () async {
    final t = (await load(repo(const []))).requireValue;
    expect(t.past, 0);
    expect(t.completion, 0);
  });

  test('preferences write only the rows that exist', () async {
    final r = await repo(const []).savePreferences(
      profileId: 'p1',
      sportKey: 'Padel',
      skillLevel: 2,
      position: null,
    );
    expect(r.isSuccess, isTrue);
    expect(seen.single.url.path, '/rest/v1/sport_profiles');
    expect(seen.single.url.queryParameters['sport'], 'eq.padel');
    expect(jsonDecode(seen.single.body), {'skill_level': 2});
  });
}
