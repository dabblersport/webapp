/// A small PostgREST in memory (KAN-1139): it answers `eq`, `in`, `order`,
/// `limit`, `offset` and an exact count from [tables], caps every read at
/// [maxRows] as the live server does, and records every request.
library;

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

typedef Row = Map<String, Object?>;

class FakePostgrest {
  final Map<String, List<Row>> tables = {};
  final Map<String, Future<Object?> Function(Map<String, dynamic> body)> rpcs =
      {};

  /// Every read and call, as `table` or `rpc/name`, in order.
  final List<String> log = [];
  final List<http.Request> requests = [];

  /// Answers this table or `rpc/name` with a 57014 while it is above zero.
  final Map<String, int> failures = {};
  int maxRows = 1000;

  int count(String name) => log.where((n) => n == name).length;

  Map<String, int> get counts {
    final out = <String, int>{};
    for (final n in log) {
      out[n] = (out[n] ?? 0) + 1;
    }
    return out;
  }

  void clearLog() {
    log.clear();
    requests.clear();
  }

  http.Response _json(
    http.Request r,
    Object? body, [
    int status = 200,
    Map<String, String> headers = const {},
  ]) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json; charset=utf-8', ...headers},
    request: r,
  );

  Future<http.Response> handle(http.Request r) async {
    final path = r.url.path;
    if (path.endsWith('/auth/v1/user')) {
      return _json(r, {
        'id': 'u1',
        'aud': 'authenticated',
        'email': 'sam@example.com',
        'app_metadata': <String, Object?>{},
        'user_metadata': <String, Object?>{},
        'created_at': '2026-01-01T00:00:00Z',
      });
    }
    if (!path.contains('/rest/v1/')) return _json(r, <Object>[]);
    final name = path.split('/rest/v1/').last;
    log.add(name);
    requests.add(r);
    if ((failures[name] ?? 0) > 0) {
      failures[name] = failures[name]! - 1;
      return _json(r, {
        'message': 'canceling statement due to statement timeout',
        'code': '57014',
        'details': null,
        'hint': null,
      }, 500);
    }
    if (name.startsWith('rpc/')) {
      final rpc = rpcs[name.substring(4)];
      final body = r.body.isEmpty
          ? <String, dynamic>{}
          : Map<String, dynamic>.from(jsonDecode(r.body) as Map);
      return _json(r, rpc == null ? <Object>[] : await rpc(body));
    }
    final rows = tables.putIfAbsent(name, () => []);
    if (r.method == 'POST') {
      final body = jsonDecode(r.body);
      for (final row in body is List ? body : [body]) {
        rows.add({
          'id': 'new-${rows.length}',
          'created_at': DateTime.now().toUtc().toIso8601String(),
          'is_deleted': false,
          'is_hidden_admin': false,
          ...Map<String, Object?>.from(row as Map),
        });
      }
      return http.Response('', 201, request: r);
    }
    final hits = rows.where((row) => _matches(row, r.url)).toList();
    if (r.method == 'DELETE') {
      rows.removeWhere(hits.contains);
      return http.Response('', 204, request: r);
    }
    if (r.method == 'PATCH') {
      final body = Map<String, Object?>.from(jsonDecode(r.body) as Map);
      for (final row in hits) {
        row.addAll(body);
      }
      return http.Response('', 204, request: r);
    }
    final q = r.url.queryParameters;
    final order = q['order'];
    if (order != null) {
      final parts = order.split('.');
      final sign = parts.contains('desc') ? -1 : 1;
      hits.sort(
        (a, b) => sign * '${a[parts.first]}'.compareTo('${b[parts.first]}'),
      );
    }
    final offset = int.parse(q['offset'] ?? '0');
    final limit = int.tryParse(q['limit'] ?? '') ?? maxRows;
    final page = hits
        .skip(offset)
        .take(limit < maxRows ? limit : maxRows)
        .toList();
    if (r.headers['accept']?.contains('vnd.pgrst.object') ?? false) {
      return _json(r, page.isEmpty ? null : page.first);
    }
    final exact = r.headers.entries.any(
      (h) => h.key.toLowerCase() == 'prefer' && h.value.contains('count=exact'),
    );
    return _json(r, page, 200, {
      if (exact)
        'content-range': page.isEmpty
            ? '*/${hits.length}'
            : '$offset-${offset + page.length - 1}/${hits.length}',
    });
  }

  static const _notColumns = {
    'select',
    'order',
    'limit',
    'offset',
    'or',
    'on_conflict',
    'columns',
  };

  static bool _matches(Row row, Uri url) {
    for (final MapEntry(key: column, value: filters)
        in url.queryParametersAll.entries) {
      if (_notColumns.contains(column)) continue;
      for (final f in filters) {
        final has = '${row[column]}';
        if (f.startsWith('eq.')) {
          if (has != f.substring(3)) return false;
        } else if (f.startsWith('in.(')) {
          final ids = f
              .substring(4, f.length - 1)
              .split(',')
              .map((v) => v.replaceAll('"', ''));
          if (!ids.contains(has)) return false;
        }
      }
    }
    return true;
  }
}

// ── A realistic feed ─────────────────────────────────────────────────────────

String _at(int minutesAgo) => DateTime.now()
    .toUtc()
    .subtract(Duration(minutes: minutesAgo))
    .toIso8601String();

Row postRow(int i, {String? originId, int comments = 0}) => {
  'id': 'post-$i',
  'author_profile_id': 'author-${i % 5}',
  'author_user_id': 'author-user-${i % 5}',
  'author_display_name': 'Author ${i % 5}',
  'kind': 'original',
  'post_type': 'dab',
  'origin_type': originId == null ? 'manual' : 'repost',
  'origin_id': originId,
  'visibility': 'public',
  'body': 'Body $i',
  'sport_id': null,
  'vibe_id': null,
  'like_count': i,
  'comment_count': comments,
  'allow_reposts': true,
  'is_deleted': false,
  'is_hidden_admin': false,
  'created_at': _at(i + 1),
  'updated_at': _at(i + 1),
};

/// 60 posts in pages of 20. On every page post 2 is a repost of `orig-n`;
/// posts divisible by 3 are liked, by 4 vibed, by 5 reposted by the viewer;
/// posts 1, 4, 7… have comments: the viewer's own on odd ones, a followed
/// player's on even ones, and always a later stranger's.
FakePostgrest seededServer() {
  final s = FakePostgrest();
  final posts = <Row>[];
  final comments = <Row>[];
  final likes = <Row>[];
  final reactions = <Row>[];
  final reposts = <Row>[];
  Row comment(String id, String post, String who, int ago) => {
    'id': id,
    'parent_activity_id': post,
    'author_profile_id': who,
    'author_user_id': who == 'p1' ? 'u1' : 'user-of-$who',
    'body': '$who on $post',
    'is_deleted': false,
    'is_hidden_admin': false,
    'like_count': 0,
    'created_at': _at(ago),
    'profiles': {'display_name': who, 'avatar_url': null},
  };
  for (var i = 0; i < 60; i++) {
    final talked = i % 3 == 1;
    final isRepost = i % 20 == 2;
    if (isRepost) posts.add({...postRow(i), 'id': 'orig-$i'});
    posts.add(
      postRow(
        i,
        originId: isRepost ? 'orig-$i' : null,
        comments: talked ? 2 : 0,
      ),
    );
    final id = 'post-$i';
    if (i % 3 == 0) {
      likes.add({
        'id': 'like-$i',
        'parent_activity_id': id,
        'profile_id': 'p1',
      });
    }
    if (i % 4 == 0) {
      reactions.add({
        'id': 'reaction-$i',
        'parent_activity_id': id,
        'actor_profile_id': 'p1',
        'vibe_id': 'vibe-1',
      });
    }
    if (i % 5 == 0) {
      reposts.add({
        'id': 'repost-$i',
        'parent_activity_id': id,
        'reposter_user_id': 'u1',
      });
    }
    if (talked) {
      comments
        ..add(comment('c$i-a', id, i.isOdd ? 'p1' : 'friend', 60))
        ..add(comment('c$i-b', id, 'stranger', 5));
    }
  }
  s.tables.addAll({
    'posts': posts,
    'comments': comments,
    'likes': likes,
    'reactions': reactions,
    'post_reposts': reposts,
    'profile_follows': [
      {
        'id': 'f1',
        'follower_profile_id': 'p1',
        'following_profile_id': 'friend',
      },
    ],
    'profiles': [
      {
        'id': 'p1',
        'user_id': 'u1',
        'onboard': true,
        'is_active': true,
        'display_name': 'Sam Saved',
        'username': 'sam',
        'persona_type': 'player',
        'profile_type': 'personal',
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-01T00:00:00Z',
      },
    ],
  });
  s.rpcs['get_home_feed'] = (body) async {
    // Pages are told apart by the cursor's id.
    final after = body['p_cursor_id'] as String?;
    final start = after == null ? 0 : int.parse(after.split('-').last) + 1;
    return [
      for (var i = start; i < start + 20 && i < 60; i++)
        {
          'activity_id': 'post-$i',
          'activity_type': i % 20 == 2 ? 'repost' : 'post',
          'item_kind': 'post',
          'created_at': posts.firstWhere(
            (p) => p['id'] == 'post-$i',
          )['created_at'],
          'feed_at': posts.firstWhere(
            (p) => p['id'] == 'post-$i',
          )['created_at'],
          'cursor_id': 'post-$i',
        },
    ];
  };
  return s;
}
