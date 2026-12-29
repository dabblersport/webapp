import 'package:dabbler/utils/logger.dart';
import 'dart:async';
import 'package:dabbler/core/config/supabase_config.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart'
    show DabblerMotion;

import 'package:dabbler/core/cache/cache_providers.dart';
import 'package:dabbler/core/cache/news_item_codec.dart';
import 'package:dabbler/core/cache/offline_cache.dart';
import 'package:dabbler/core/errors/request_timeout.dart';
import 'package:dabbler/data/models/feed/feed_item.dart';
import 'package:dabbler/data/models/social/post.dart';
import 'package:dabbler/data/repositories/post_repository.dart';
import 'package:dabbler/features/home/presentation/providers/home_feed_scopes.dart'
    show forYouSportIdsProvider;
import 'home_feed_cursor.dart';
import 'post_providers.dart';

export 'home_feed_cursor.dart';

// =============================================================================
// FEED STATE
// =============================================================================

/// Home feed state as a sealed union so illegal flag combinations (e.g. an
/// error while loading, or pagination flags without data) are unrepresentable.
///
/// Variants:
///   [FeedLoading] — initial first load, no data yet.
///   [FeedFailure] — initial load failed, no data.
///   [FeedData]    — data present; carries pagination + realtime sub-state.
///
/// Base getters let widgets keep reading `isLoading` / `items` / `hasMore`
/// without pattern-matching, while the notifier can only emit a valid variant.
sealed class FeedState {
  const FeedState();

  List<FeedItem> get items => const [];
  bool get isLoading => false;
  bool get isLoadingMore => false;
  bool get hasMore => false;
  Object? get error => null;
  bool get hasNewPosts => false;

  /// KAN-606: the last next-page load failed; the list ends in a retry row.
  bool get loadMoreFailed => false;
}

final class FeedLoading extends FeedState {
  const FeedLoading();

  @override
  bool get isLoading => true;
  @override
  bool get hasMore => true;
}

final class FeedFailure extends FeedState {
  const FeedFailure(this.error);

  /// The caught error or Failure. The screen picks the words (`errorText`).
  @override
  final Object error;
}

final class FeedData extends FeedState {
  const FeedData({
    required this.items,
    this.hasMore = true,
    this.loadingMore = false,
    this.hasNewPosts = false,
    this.loadMoreFailed = false,
    this.cursor,
  });

  @override
  final List<FeedItem> items;
  @override
  final bool hasMore;

  final bool loadingMore;
  @override
  bool get isLoadingMore => loadingMore;

  /// True when the realtime subscription has prepended new items and the user
  /// hasn't yet acknowledged the indicator.
  @override
  final bool hasNewPosts;

  /// Cursor for next page — the last fetched row's keyset (KAN-966).
  final HomeFeedCursor? cursor;

  @override
  final bool loadMoreFailed;

  FeedData copyWith({
    List<FeedItem>? items,
    bool? hasMore,
    bool? loadingMore,
    bool? hasNewPosts,
    bool? loadMoreFailed,
    Object? cursor = _sentinel,
  }) {
    return FeedData(
      items: items ?? this.items,
      hasMore: hasMore ?? this.hasMore,
      loadingMore: loadingMore ?? this.loadingMore,
      hasNewPosts: hasNewPosts ?? this.hasNewPosts,
      loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
      cursor: cursor == _sentinel ? this.cursor : cursor as HomeFeedCursor?,
    );
  }

  static const Object _sentinel = Object();
}

// =============================================================================
// FEED NOTIFIER
// =============================================================================

typedef _Page = ({List<FeedItem> items, HomeFeedCursor? cursor, int rawCount});

/// Manages the home feed using the `get_home_feed` RPC with cursor pagination.
///
/// On instantiation it:
///   1. Opens a Realtime channel subscribed to INSERT/DELETE/UPDATE on [posts].
///   2. Calls [load] to fetch the initial page via [get_home_feed].
class FeedNotifier extends StateNotifier<FeedState> {
  /// [cache] / [accountId] (KAN-605): the first page is shown from the
  /// on-device cache at once, then [load] refreshes it in the background.
  /// [sportIds] (KAN-962): the For you "My sports" filter, read on every
  /// page; null is "All sports", empty is "follows none" (no call, no rows).
  /// Only the unfiltered feed is cached.
  FeedNotifier(
    this._repo,
    this._db, {
    OfflineCache? cache,
    String? accountId,
    List<String>? Function()? sportIds,
  }) : _cache = cache,
       _accountId = accountId,
       _sportIds = sportIds ?? (() => null),
       super(const FeedLoading()) {
    _subscribeRealtime();
    _hydrate();
    load();
  }

  final OfflineCache? _cache;
  final String? _accountId;
  final List<String>? Function() _sportIds;
  static const String _cacheKey = 'feed.foryou';

  bool get _cacheOn =>
      _cache != null && _accountId != null && _sportIds() == null;

  Future<void> _hydrate() async {
    if (!_cacheOn) return;
    final hit = await _cache!.read(_accountId!, _cacheKey);
    // KAN-962: My sports picked meanwhile makes the unfiltered cache stale.
    if (hit == null || !mounted || state is FeedData || _sportIds() != null) {
      return;
    }
    try {
      final map = hit.payload as Map;
      final items = <FeedItem?>[
        for (final e in (map['items'] as List))
          switch ((e as Map)['k']) {
            'n' => FeedNewsItem.fromJson(
              Map<String, dynamic>.from(e['v'] as Map),
            ),
            // KAN-966: an Active card; a shape that no longer parses drops.
            'a' => FeedActiveItem.fromHomeFeedRow(
              Map<String, dynamic>.from(e['v'] as Map),
            ),
            _ => FeedPostItem(
              Post.fromJson(Map<String, dynamic>.from(e['v'] as Map)),
            ),
          },
      ].nonNulls.toList();
      if (items.isEmpty) return;
      state = FeedData(
        items: items,
        hasMore: map['hasMore'] as bool? ?? true,
        cursor: HomeFeedCursor.fromCache(map['cursor']),
      );
    } catch (_) {
      // A cached shape that no longer parses is the same as no cache.
    }
  }

  void _persist(FeedData data, DateTime started) {
    if (!_cacheOn) return;
    _cache!.write(_accountId!, _cacheKey, {
      'items': [
        for (final i in data.items)
          if (i is FeedPostItem)
            {'k': 'p', 'v': i.post.toJson()}
          else if (i is FeedNewsItem)
            {'k': 'n', 'v': i.toCacheJson()}
          else if (i is FeedActiveItem)
            {'k': 'a', 'v': i.toCacheJson()},
      ],
      'hasMore': data.hasMore,
      'cursor': data.cursor?.toJson(),
    }, requestStartedAt: started);
  }

  final PostRepository _repo;
  final SupabaseClient _db;
  RealtimeChannel? _channel;

  static const int _pageSize = 20;
  // KAN-955: first page fills to about a screenful, at most 4 extra pages.
  static const int _firstPageFill = 10;
  static const int _firstPageWalkCap = 4;
  bool _channelReady = false;

  /// Bumped by every [load]; a next page that lands after a reload started
  /// belongs to the old list and is dropped.
  int _generation = 0;

  // ── Realtime ────────────────────────────────────────────────────────────────

  void _subscribeRealtime() {
    _channel = _db
        .channel('home_feed_rt:${DateTime.now().microsecondsSinceEpoch}')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'posts',
          callback: _onNewPost,
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.delete,
          schema: 'public',
          table: 'posts',
          callback: _onPostDeleted,
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'posts',
          callback: _onPostUpdated,
        )
        .onBroadcast(
          event: 'post_updated',
          callback: (payload) {
            final postId = payload['post_id'] as String?;
            debugPrint('[FeedRT] broadcast received: post_id=$postId');
            if (postId != null && mounted) refreshPost(postId);
          },
        )
        .subscribe((status, error) {
          _channelReady = (status == RealtimeSubscribeStatus.subscribed);
          debugPrint('[FeedRT] status: $status | error: $error');
        });
  }

  /// Removes all posts by [authorUserId] from the currently-loaded feed
  /// without a network round trip — used right after blocking a user so
  /// their content disappears instantly instead of waiting on a full
  /// [load] refetch.
  void removePostsByAuthor(String authorUserId) {
    final data = state;
    if (data is! FeedData) return;
    state = data.copyWith(
      items: data.items.where((item) {
        if (item is FeedPostItem) return item.post.authorUserId != authorUserId;
        return true;
      }).toList(),
    );
  }

  void _onPostDeleted(PostgresChangePayload payload) {
    final postId = payload.oldRecord['id'] as String?;
    if (postId == null || !mounted) return;
    removePost(postId);
  }

  /// Drops [postId] from the loaded feed at once, e.g. after its author
  /// deletes it (KAN-1084).
  void removePost(String postId) {
    final data = state;
    if (data is! FeedData) return;
    state = data.copyWith(
      items: data.items.where((item) {
        if (item is FeedPostItem) return item.post.id != postId;
        return true;
      }).toList(),
    );
  }

  Future<void> _onNewPost(PostgresChangePayload payload) async {
    final postId = payload.newRecord['id'] as String?;
    if (postId == null || !mounted) return;

    final alreadyExists = state.items.any(
      (item) => item is FeedPostItem && item.post.id == postId,
    );
    if (alreadyExists) return;

    final result = await _repo.getPostsByIds([postId]);
    if (!mounted) return;

    // KAN-955: 'For you' shows every recent post; no followed-sports filter.
    // KAN-962: with My sports, only new posts in those sports arrive (a
    // repost by its original's sport, as get_home_feed's p_sport_ids).
    result.fold((_) => null, (posts) {
      if (posts.isEmpty) return;
      final sports = _sportIds();
      final p = posts.first;
      if (sports != null &&
          !sports.contains(p.sportId) &&
          !sports.contains(p.originalPost?.sportId)) {
        return;
      }
      final data = state;
      if (data is! FeedData) return;
      state = data.copyWith(
        items: [FeedPostItem(posts.first), ...data.items],
        hasNewPosts: true,
      );
    });
  }

  void _onPostUpdated(PostgresChangePayload payload) {
    final postId = payload.newRecord['id'] as String?;
    if (postId == null || !mounted) return;
    refreshPost(postId);
  }

  Future<void> broadcastPostUpdate(String postId) async {
    unawaited(refreshPost(postId));
    if (!_channelReady) {
      debugPrint('[FeedRT] broadcast skipped — channel not ready yet');
      return;
    }
    final result = await _channel?.sendBroadcastMessage(
      event: 'post_updated',
      payload: {'post_id': postId},
    );
    debugPrint('[FeedRT] broadcast sent: post_id=$postId result=$result');
  }

  Future<void> refreshPost(String postId) async {
    final idx = state.items.indexWhere(
      (item) => item is FeedPostItem && item.post.id == postId,
    );
    if (idx == -1) return;

    final result = await _repo.getPostsByIds([postId]);
    if (!mounted) return;

    result.fold((_) => null, (posts) {
      if (posts.isEmpty) return;
      final data = state;
      if (data is! FeedData) return;
      final newList = List<FeedItem>.from(data.items);
      newList[idx] = FeedPostItem(posts.first);
      state = data.copyWith(items: newList);
    });
  }

  // ── Pagination ──────────────────────────────────────────────────────────────

  /// Loads the first page. KAN-606: a reload over a feed that has items keeps
  /// them on screen while it runs and when it fails; only a feed with nothing
  /// to show goes through [FeedLoading] and [FeedFailure]. Returns whether the
  /// load succeeded, so a pull-to-refresh can say a failed refresh kept the
  /// items.
  Future<bool> load() async {
    if (!mounted) return false;
    final generation = ++_generation;
    if (state.items.isEmpty) state = const FeedLoading();

    final started = DateTime.now();
    try {
      final page = await _fetchPage(cursor: null).timeout(kRequestTimeout);
      if (!mounted || generation != _generation) return false;
      final first = await _fillFirstPage(page, generation);
      if (!mounted || generation != _generation) return false;
      final data = FeedData(
        items: first.items,
        hasMore: first.hasMore,
        cursor: first.cursor,
        hasNewPosts: false,
      );
      state = data;
      _persist(data, started);
      return true;
    } catch (e, st) {
      Logger.error('For You feed failed to load', e, st);
      if (!mounted || generation != _generation) return false;
      final current = state;
      if (current is FeedData && current.items.isNotEmpty) {
        // The items stay; a running next page was dropped by the generation.
        state = current.copyWith(loadingMore: false);
      } else {
        state = FeedFailure(e);
      }
      return false;
    }
  }

  /// KAN-959 / KAN-962: the sport filter changed. The rows on screen belong to the old
  /// filter, so the feed goes back to loading and reloads from page 1.
  Future<bool> refilter() {
    if (!mounted) return Future<bool>.value(false);
    state = const FeedLoading();
    return load();
  }

  Future<void> loadMore() async {
    final data = state;
    if (data is! FeedData || data.loadingMore || !data.hasMore || !mounted) {
      return;
    }

    final generation = _generation;
    state = data.copyWith(loadingMore: true, loadMoreFailed: false);

    try {
      // A raw page can merge down to zero NEW visible items (unsupported
      // activity types, unfetchable posts, duplicates) while more pages still
      // exist. Keep walking the cursor until something new arrives, the feed
      // is truly exhausted, or a safety cap is hit.
      var cursor = data.cursor;
      for (var attempt = 0; attempt < 5; attempt++) {
        final page = await _fetchPage(cursor: cursor);
        if (!mounted || generation != _generation) return;
        final current = state;
        if (current is! FeedData) return;

        final rawHasMore = page.rawCount >= _pageSize;
        final existingIds = _itemIds(current.items);
        final deduped = page.items
            .where((i) => !existingIds.contains(_itemId(i)))
            .toList();

        if (deduped.isEmpty && rawHasMore) {
          cursor = page.cursor; // full page, nothing new visible — continue
          continue;
        }

        state = current.copyWith(
          items: [...current.items, ...deduped],
          loadingMore: false,
          hasMore: rawHasMore,
          cursor: page.cursor,
        );
        return;
      }

      // Safety cap reached — stop the spinner but leave hasMore so a later
      // scroll can resume from the advanced cursor.
      final current = state;
      if (current is FeedData) {
        state = current.copyWith(loadingMore: false, cursor: cursor);
      }
    } catch (e) {
      if (!mounted || generation != _generation) return;
      final current = state;
      // A load-more failure keeps existing data; the list ends in a retry row
      // (KAN-606) and [loadMore] is the retry.
      if (current is FeedData) {
        state = current.copyWith(loadingMore: false, loadMoreFailed: true);
      }
    }
  }

  /// KAN-955: a full raw page can merge down to too few items to scroll, so
  /// [loadMore] would never fire. Walk the cursor as [loadMore] does; a failed
  /// extra page keeps what was read and the next scroll resumes.
  Future<({List<FeedItem> items, HomeFeedCursor? cursor, bool hasMore})>
  _fillFirstPage(_Page page, int generation) async {
    final items = [...page.items];
    var cursor = page.cursor;
    var hasMore = page.rawCount >= _pageSize;
    for (
      var walk = 0;
      walk < _firstPageWalkCap && hasMore && items.length < _firstPageFill;
      walk++
    ) {
      final _Page next;
      try {
        next = await _fetchPage(cursor: cursor).timeout(kRequestTimeout);
      } catch (_) {
        break;
      }
      if (!mounted || generation != _generation) break;
      final seen = _itemIds(items);
      items.addAll(next.items.where((i) => !seen.contains(_itemId(i))));
      cursor = next.cursor;
      hasMore = next.rawCount >= _pageSize;
    }
    return (items: items, cursor: cursor, hasMore: hasMore);
  }

  void clearNewPostsBadge() {
    final data = state;
    if (data is FeedData && data.hasNewPosts) {
      state = data.copyWith(hasNewPosts: false);
    }
  }

  // ── Private helpers ──────────────────────────────────────────────────────────

  /// KAN-1075 D18: on a cold start the app fires a burst of requests and the
  /// database can briefly stall, so a feed call occasionally hits the 8 s
  /// statement timeout (Postgres 57014, HTTP 500). Retry such a failure once.
  Future<dynamic> _rpcWithRetry(Map<String, dynamic> params) async {
    try {
      return await _db.rpc(SupabaseConfig.getHomeFeedFn, params: params);
    } on PostgrestException catch (e) {
      if (e.code != '57014') rethrow;
      // KAN-1077: one retry only, after a short pause so a stalled database
      // is not hit again at once.
      await Future<void>.delayed(DabblerMotion.delayRetryLong);
      return _db.rpc(SupabaseConfig.getHomeFeedFn, params: params);
    }
  }

  /// [rawCount] is the number of rows the RPC returned BEFORE client-side
  /// merging drops unsupported activity types or unfetchable posts. Pagination
  /// (`hasMore`) must be judged on rawCount — a full raw page can merge down to
  /// fewer visible items without meaning the feed is exhausted.
  Future<_Page> _fetchPage({required HomeFeedCursor? cursor}) async {
    final sports = _sportIds();
    // KAN-962: My sports with no followed sport has no rows; no call.
    if (sports != null && sports.isEmpty) {
      return (items: const <FeedItem>[], cursor: cursor, rawCount: 0);
    }
    final response = await _rpcWithRetry({
      'p_limit': _pageSize,
      // KAN-966: the 3-part keyset (feed_at, cursor_id, item_kind).
      ...?cursor?.params,
      if (cursor == null) 'p_cursor': null,
      // KAN-962: only sent with My sports; absent = every sport.
      if (sports != null) 'p_sport_ids': sports,
    });

    final rows = (response as List<dynamic>)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    if (rows.isEmpty) {
      return (items: const <FeedItem>[], cursor: cursor, rawCount: 0);
    }

    // Advance cursor from the last row (a post or a card, KAN-966).
    final newCursor = HomeFeedCursor.fromRow(rows.last);

    // Partition activity IDs by type.
    final postIds = <String>[];
    final newsIds = <String>[];

    for (final row in rows) {
      final activityId = row['activity_id'] as String?;
      if (activityId == null || row['item_kind'] == 'active') continue;
      switch (row['activity_type'] as String?) {
        case 'post':
        case 'repost':
          postIds.add(activityId);
        case 'news':
          newsIds.add(activityId);
      }
    }

    // Batch-fetch posts (enriched with sport/vibes).
    final postsById = <String, FeedPostItem>{};
    if (postIds.isNotEmpty) {
      final result = await _repo.getPostsByIds(postIds);
      // KAN-955: 'For you' is unfiltered — every recent post shows.
      result.fold((_) => null, (posts) {
        for (final p in posts) {
          postsById[p.id] = FeedPostItem(p);
        }
      });
    }

    // Batch-fetch news from published_news.
    final newsById = <String, FeedNewsItem>{};
    if (newsIds.isNotEmpty) {
      try {
        final newsRows = await _db
            .from(SupabaseConfig.publishedNewsTable)
            .select()
            .inFilter('id', newsIds);
        for (final row in newsRows as List<dynamic>) {
          final normalized = _normalizeNewsRow(
            Map<String, dynamic>.from(row as Map),
          );
          try {
            final item = FeedNewsItem.fromJson(normalized);
            newsById[item.newsId] = item;
          } catch (_) {}
        }
      } catch (_) {}
    }

    // Merge in RPC order (the server ranks and spaces the cards; KAN-966 never
    // re-sorts); skip unsupported activity types.
    final result = <FeedItem>[];
    for (final row in rows) {
      if (row['item_kind'] == 'active') {
        final card = FeedActiveItem.fromHomeFeedRow(row);
        if (card != null) result.add(card);
        continue;
      }
      final activityId = row['activity_id'] as String?;
      if (activityId == null) continue;
      switch (row['activity_type'] as String?) {
        case 'post':
        case 'repost':
          final item = postsById[activityId];
          if (item != null) result.add(item);
        case 'news':
          final item = newsById[activityId];
          if (item != null) result.add(item);
      }
    }

    return (items: result, cursor: newCursor ?? cursor, rawCount: rows.length);
  }

  static Map<String, dynamic> _normalizeNewsRow(Map<String, dynamic> row) => {
    ...row,
    if (!row.containsKey('news_id')) 'news_id': row['id'],
    if (!row.containsKey('news_title')) 'news_title': row['title'],
    if (!row.containsKey('news_body')) 'news_body': row['body'],
    if (!row.containsKey('news_cover_image_url'))
      'news_cover_image_url': row['cover_image_url'],
    if (!row.containsKey('news_source_label'))
      'news_source_label': row['source_label'],
    if (!row.containsKey('news_source_url'))
      'news_source_url': row['source_url'],
    if (!row.containsKey('news_feed_label'))
      'news_feed_label': row['feed_label'],
  };

  static Set<String> _itemIds(List<FeedItem> items) =>
      items.map(_itemId).whereType<String>().toSet();

  static String? _itemId(FeedItem item) {
    if (item is FeedPostItem) return item.post.id;
    if (item is FeedNewsItem) return item.newsId;
    if (item is FeedActiveItem) return 'active:${item.item.id}';
    return null;
  }

  @override
  void dispose() {
    if (_channel != null) {
      _db.removeChannel(_channel!);
      _channel = null;
    }
    super.dispose();
  }
}

// =============================================================================
// PROVIDER
// =============================================================================

/// Global real-time aware home-feed provider.
///
/// NOT autoDispose — subscription and cache persist across tab switches.
final feedNotifierProvider = StateNotifierProvider<FeedNotifier, FeedState>((
  ref,
) {
  final repo = ref.watch(postRepositoryProvider);
  final db = Supabase.instance.client;
  final notifier = FeedNotifier(
    repo,
    db,
    cache: ref.watch(offlineCacheProvider),
    accountId: ref.watch(cacheAccountIdProvider),
    sportIds: () => ref.read(forYouSportIdsProvider),
  );
  ref.listen<List<String>?>(forYouSportIdsProvider, (prev, next) {
    final same = prev == null
        ? next == null
        : next != null && listEquals(prev, next);
    if (!same) notifier.refilter();
  });
  return notifier;
});
