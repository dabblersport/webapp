import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/core/fp/result.dart';
import 'package:dabbler/core/services/active_profile_id_resolver.dart';
import 'package:dabbler/data/models/social/comment.dart';
import 'package:dabbler/data/repositories/base_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// KAN-1139: what a feed card asks about its post, read for many posts in one
/// request. Every read is exact: the server returns at most
/// [SupabaseConfig.maxRowsPerRead] rows, so a read that can go past it is
/// continued until it is whole.
class PostCardReadsRepository extends BaseRepository {
  PostCardReadsRepository(super.svc);
  SupabaseClient get _db => svc.client;

  /// Ids sent in one filter; more would make the address too long.
  static const int idsPerRequest = 50;

  /// Comments read at a time while looking for each post's latest one.
  static const int _commentRows = 100;

  Future<String> _profileId() async {
    final id = await ActiveProfileIdResolver.instance.resolve(
      userId: svc.authUserId()!,
      client: _db,
    );
    if (id == null) {
      throw Exception('No active profile found for current user');
    }
    return id;
  }

  static List<List<String>> _chunks(List<String> ids) => [
    for (var i = 0; i < ids.length; i += idsPerRequest)
      ids.sublist(
        i,
        i + idsPerRequest > ids.length ? ids.length : i + idsPerRequest,
      ),
  ];

  /// Runs [read] on [ids] a chunk at a time and joins the rows.
  static Future<List<Map<String, dynamic>>> _perChunk(
    List<String> ids,
    Future<List<Map<String, dynamic>>> Function(List<String> ids) read,
  ) async => [
    for (final rows in await Future.wait(_chunks(ids).map(read))) ...rows,
  ];

  /// Every row of [query], in [order], however many there are.
  Future<List<Map<String, dynamic>>> _all(
    PostgrestFilterBuilder<PostgrestList> Function() query, {
    required String order,
  }) async {
    final rows = <Map<String, dynamic>>[];
    while (true) {
      final page = await query()
          .order(order, ascending: true)
          .range(rows.length, rows.length + SupabaseConfig.maxRowsPerRead - 1)
          .count(CountOption.exact);
      rows.addAll(page.data);
      if (page.data.isEmpty || rows.length >= page.count) return rows;
    }
  }

  /// Which of [postIds] the viewer likes. At most one row a post.
  Future<Result<Set<String>, Failure>> likedAmong(List<String> postIds) =>
      guard(() async {
        final pid = await _profileId();
        final rows = await _perChunk(
          postIds,
          (ids) => _db
              .from(SupabaseConfig.likesTable)
              .select('parent_activity_id')
              .eq('profile_id', pid)
              .inFilter('parent_activity_id', ids),
        );
        return {for (final r in rows) r['parent_activity_id'] as String};
      });

  /// Which of [postIds] the viewer reposted. At most one row a post.
  Future<Result<Set<String>, Failure>> repostedAmong(List<String> postIds) =>
      guard(() async {
        final uid = svc.authUserId()!;
        final rows = await _perChunk(
          postIds,
          (ids) => _db
              .from(SupabaseConfig.postRepostsTable)
              .select('parent_activity_id')
              .eq('reposter_user_id', uid)
              .inFilter('parent_activity_id', ids),
        );
        return {for (final r in rows) r['parent_activity_id'] as String};
      });

  /// The viewer's vibes on each of [ids]. At most one row an item.
  Future<Result<Map<String, Set<String>>, Failure>> myReactionsAmong(
    List<String> ids,
  ) => guard(() async {
    final pid = await _profileId();
    final rows = await _perChunk(
      ids,
      (ids) => _db
          .from(SupabaseConfig.reactionsTable)
          .select('parent_activity_id, vibe_id')
          .eq('actor_profile_id', pid)
          .inFilter('parent_activity_id', ids),
    );
    final out = <String, Set<String>>{};
    for (final r in rows) {
      (out[r['parent_activity_id'] as String] ??= {}).add(
        r['vibe_id'] as String,
      );
    }
    return out;
  });

  /// How many times each of [vibeIds] was given to each of [ids].
  Future<Result<Map<String, Map<String, int>>, Failure>> reactionCounts(
    List<String> ids, {
    required List<String> vibeIds,
  }) => guard(() async {
    final rows = await _perChunk(
      ids,
      (ids) => _all(
        () => _db
            .from(SupabaseConfig.reactionsTable)
            .select('parent_activity_id, vibe_id')
            .inFilter('parent_activity_id', ids)
            .inFilter('vibe_id', vibeIds),
        order: 'id',
      ),
    );
    final out = <String, Map<String, int>>{};
    for (final r in rows) {
      final counts = out[r['parent_activity_id'] as String] ??= {};
      final vibe = r['vibe_id'] as String;
      counts[vibe] = (counts[vibe] ?? 0) + 1;
    }
    return out;
  });

  /// The viewer's own latest comment on each of [postIds].
  Future<Result<Map<String, PostComment>, Failure>> ownLatestComments(
    List<String> postIds,
  ) => guard(() async {
    final uid = svc.authUserId()!;
    return _latest(postIds, (q) => q.eq('author_user_id', uid));
  });

  /// The latest comment on each of [postIds] by someone [myProfileId]
  /// follows.
  Future<Result<Map<String, PostComment>, Failure>> followedLatestComments(
    List<String> postIds, {
    required String myProfileId,
  }) => guard(() async {
    if (postIds.isEmpty) return const <String, PostComment>{};
    final follows = await _all(
      () => _db
          .from(SupabaseConfig.profileFollowsTable)
          .select('following_profile_id')
          .eq('follower_profile_id', myProfileId),
      order: 'following_profile_id',
    );
    final followed = {
      for (final r in follows) r['following_profile_id'] as String,
    }.toList();
    final out = <String, PostComment>{};
    for (final found in await Future.wait([
      for (final authors in _chunks(followed))
        _latest(postIds, (q) => q.inFilter('author_profile_id', authors)),
    ])) {
      for (final MapEntry(key: id, value: comment) in found.entries) {
        final other = out[id];
        if (other == null || comment.createdAt.isAfter(other.createdAt)) {
          out[id] = comment;
        }
      }
    }
    return out;
  });

  /// The newest comment on each of [postIds] among those [by] keeps. One busy
  /// post can fill a read, so the posts still without one are asked again.
  Future<Map<String, PostComment>> _latest(
    List<String> postIds,
    PostgrestFilterBuilder<PostgrestList> Function(
      PostgrestFilterBuilder<PostgrestList> query,
    )
    by,
  ) async {
    final out = <String, PostComment>{};
    Future<void> read(List<String> ids) async {
      var left = ids;
      while (left.isNotEmpty) {
        final limit = left.length == 1 ? 1 : _commentRows;
        final rows = await by(
          _db
              .from(SupabaseConfig.commentsTable)
              .select(
                '*, profiles!post_comments_author_profile_id_fkey(display_name, avatar_url)',
              )
              .inFilter('parent_activity_id', left)
              .eq('is_deleted', false)
              .eq('is_hidden_admin', false),
        ).order('created_at', ascending: false).limit(limit);
        for (final r in rows) {
          out.putIfAbsent(r['parent_activity_id'] as String, () => _comment(r));
        }
        if (rows.length < limit) return;
        left = [
          for (final id in left)
            if (!out.containsKey(id)) id,
        ];
      }
    }

    await Future.wait(_chunks(postIds).map(read));
    return out;
  }

  static PostComment _comment(Map<String, dynamic> raw) {
    final row = Map<String, dynamic>.from(raw);
    final profile = row.remove('profiles');
    if (profile is Map) {
      if (profile['display_name'] != null) {
        row['author_display_name'] = profile['display_name'];
      }
      if (profile['avatar_url'] != null) {
        row['author_avatar_url'] = profile['avatar_url'];
      }
    }
    return PostComment.fromJson(row);
  }
}
