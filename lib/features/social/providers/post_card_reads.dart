import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dabbler/core/cache/cache_providers.dart';
import 'package:dabbler/core/constants/timing/home_feed_timing.dart';
import 'package:dabbler/core/data/supabase_remote_data_source.dart';
import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/core/fp/result.dart';
import 'package:dabbler/data/models/social/comment.dart';
import 'package:dabbler/data/models/social/post.dart';
import 'package:dabbler/data/models/social/post_enums.dart';
import 'package:dabbler/data/repositories/post_card_reads_repository.dart';
import 'package:dabbler/data/repositories/post_repository.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';

import 'post_providers.dart' show postRepositoryProvider;

/// Who a feed is for (KAN-1139): the signed-in account and how many times it
/// switched persona. The persona becoming known at start is not a switch, so
/// a feed that is loading then is not thrown away and asked for again.
typedef FeedViewer = ({String? account, int switches});

class FeedViewerNotifier extends Notifier<FeedViewer> {
  int _switches = 0;

  @override
  FeedViewer build() {
    ref.listen(activePersonaProvider, (before, now) {
      if (before == null || now == null || before == now) return;
      state = (account: state.account, switches: ++_switches);
    });
    return (account: ref.watch(cacheAccountIdProvider), switches: _switches);
  }
}

final feedViewerProvider = NotifierProvider<FeedViewerNotifier, FeedViewer>(
  FeedViewerNotifier.new,
);

/// One kind of read, answered a page at a time: the first card to ask brings
/// the answers for its whole page, and cards that ask in the same moment
/// share a request.
class _PageRead<T> {
  /// [pages] shares another read's pages instead of keeping its own.
  _PageRead(
    this._read, {
    required this.none,
    required this.now,
    Map<String, List<String>>? pages,
  }) : pages = pages ?? {};

  final Future<Result<Map<String, T>, Failure>> Function(List<String> ids)
  _read;

  /// The answer for an id the server returned nothing for.
  final T none;
  final DateTime Function() now;

  final Map<String, List<String>> pages;
  final Map<String, ({Future<T> answer, DateTime at})> _held = {};
  final Map<String, Completer<T>> _asked = {};

  /// The ids of [shown] that no page has yet become one.
  void addPage(Iterable<String> shown) {
    final page = {
      for (final id in shown)
        if (!pages.containsKey(id)) id,
    }.toList();
    for (final id in page) {
      pages[id] = page;
    }
  }

  /// Drops the answers for [ids] and the pages they were in, so that the next
  /// [addPage] puts them together.
  void drop(Iterable<String> ids) {
    for (final id in ids) {
      pages.remove(id);
      _held.remove(id);
    }
  }

  bool _isHeld(String id) {
    final held = _held[id];
    return held != null &&
        now().difference(held.at) < HomeFeedTiming.cardReadsFresh;
  }

  Future<T> of(String id) {
    final waiting = _asked[id];
    if (waiting != null) return waiting.future;
    if (_isHeld(id)) return _held[id]!.answer;
    if (_asked.isEmpty) scheduleMicrotask(_send);
    return _hold(id).future;
  }

  Completer<T> _hold(String id) {
    final answer = _asked[id] = Completer<T>();
    // A page mate nobody asked for must not raise when the read fails.
    answer.future.ignore();
    _held[id] = (answer: answer.future, at: now());
    return answer;
  }

  Future<void> _send() async {
    for (final id in _asked.keys.toList()) {
      for (final mate in pages[id] ?? const <String>[]) {
        if (!_asked.containsKey(mate) && !_isHeld(mate)) _hold(mate);
      }
    }
    final sent = Map.of(_asked);
    _asked.clear();
    Result<Map<String, T>, Failure> result;
    try {
      result = await _read(sent.keys.toList());
    } catch (e, st) {
      result = Err(Failure.from(e, st));
    }
    switch (result) {
      case Ok(value: final answers):
        sent.forEach((id, c) => c.complete(answers[id] ?? none));
      case Err(error: final failure):
        // A failed answer is not kept: the next card to ask tries again.
        sent.forEach((id, c) {
          if (identical(_held[id]?.answer, c.future)) _held.remove(id);
          c.completeError(failure);
        });
    }
  }

  void forget(String id) => _held.remove(id);
  void clear() => _held.clear();
}

/// KAN-1139: the reads behind a feed's cards, one request per table for a page
/// instead of one per card. An answer is kept for
/// [HomeFeedTiming.cardReadsFresh], until [forget], or until the viewer
/// changes. Without a page (post detail, a profile's posts) only the cards on
/// screen are asked for.
class PostCardReads {
  PostCardReads(
    this._reads,
    this._posts, {
    required List<String> newsVibeIds,
    DateTime Function() now = DateTime.now,
  }) : _now = now {
    _liked = _PageRead(
      (ids) => _flags(ids, _posts().hasLiked, _reads().likedAmong),
      none: false,
      now: now,
    );
    _reposted = _PageRead(
      (ids) => _flags(ids, _posts().hasReposted, _reads().repostedAmong),
      none: false,
      now: now,
    );
    _reactions = _PageRead(
      (ids) async => ids.length == 1
          ? (await _posts().getMyReactions(
              ids.single,
            )).map((mine) => {ids.single: mine})
          : _reads().myReactionsAmong(ids),
      none: const {},
      now: now,
    );
    _newsCounts = _PageRead(
      (ids) => _reads().reactionCounts(ids, vibeIds: newsVibeIds),
      none: const {},
      now: now,
    );
    _ownComments = _PageRead(
      (ids) => _reads().ownLatestComments(ids),
      none: null,
      now: now,
    );
  }

  final PostCardReadsRepository Function() _reads;
  final PostRepository Function() _posts;
  final DateTime Function() _now;

  late final _PageRead<bool> _liked;
  late final _PageRead<bool> _reposted;
  late final _PageRead<Set<String>> _reactions;
  late final _PageRead<Map<String, int>> _newsCounts;
  late final _PageRead<PostComment?> _ownComments;

  /// By the viewer's profile, whose follows they are.
  final Map<String, _PageRead<PostComment?>> _followedComments = {};
  final Map<String, bool> _follows = {};

  /// What reads its answer again after a [refresh], by post or news story.
  final Map<String, Set<void Function()>> _shownBy = {};

  static Future<Result<Map<String, bool>, Failure>> _flags(
    List<String> ids,
    Future<Result<bool, Failure>> Function(String id) one,
    Future<Result<Set<String>, Failure>> Function(List<String> ids) many,
  ) async => ids.length == 1
      ? (await one(ids.single)).map((v) => {ids.single: v})
      : (await many(ids)).map((yes) => {for (final id in yes) id: true});

  /// The posts and news stories a feed shows now; the ones not seen before are
  /// its new page. A repost's card shows the original, so that is the post it
  /// reads about.
  void addShown(Iterable<Post> posts, {Iterable<String> newsIds = const []}) {
    final shown = _originals(posts);
    final ids = [for (final p in shown) p.id];
    _liked.addPage(ids);
    _reposted.addPage(ids);
    _reactions.addPage([...ids, ...newsIds]);
    _newsCounts.addPage(newsIds);
    _ownComments.addPage([
      for (final p in shown)
        if (p.commentCount > 0) p.id,
    ]);
  }

  static List<Post> _originals(Iterable<Post> posts) => [
    for (final p in posts)
      if (p.originType != OriginType.repost)
        p
      else if (p.originalPost != null)
        p.originalPost!,
  ];

  /// A feed was asked for again and answered: nothing kept about its posts and
  /// news stories, before and after, is used any more, and the cards on screen
  /// read it again. [addShown] with the new list comes next, in the same turn.
  void refresh(Iterable<Post> posts, {Iterable<String> newsIds = const []}) {
    final ids = {for (final p in _originals(posts)) p.id, ...newsIds};
    for (final read in [
      _liked,
      _reposted,
      _reactions,
      _newsCounts,
      _ownComments,
      ..._followedComments.values,
    ]) {
      read.drop(ids);
    }
    for (final id in ids) {
      _shownBy[id]?.toList().forEach((again) => again());
    }
  }

  /// Runs the card's provider [ref] again when the feed with [id] is refreshed.
  void follow(Ref ref, String id) {
    final again = ref.invalidateSelf;
    (_shownBy[id] ??= {}).add(again);
    ref.onDispose(() {
      final all = _shownBy[id]?..remove(again);
      if (all != null && all.isEmpty) _shownBy.remove(id);
    });
  }

  Future<bool> liked(String postId) => _liked.of(postId);
  Future<bool> reposted(String postId) => _reposted.of(postId);
  Future<Set<String>> myReactions(String id) => _reactions.of(id);
  Future<Map<String, int>> newsCounts(String newsId) => _newsCounts.of(newsId);
  Future<PostComment?> ownComment(String postId) => _ownComments.of(postId);

  Future<PostComment?> followedComment(String myProfileId, String postId) {
    final read = _followedComments.putIfAbsent(
      myProfileId,
      () => _PageRead<PostComment?>(
        (ids) => _followed(myProfileId, ids),
        none: null,
        now: _now,
        pages: _ownComments.pages,
      ),
    );
    return read.of(postId);
  }

  /// The viewer's own reply is shown first, so only the posts without one are
  /// asked for.
  Future<Result<Map<String, PostComment?>, Failure>> _followed(
    String myProfileId,
    List<String> ids,
  ) async {
    final own = await Future.wait([
      for (final id in ids)
        _ownComments.of(id).then<PostComment?>((c) => c, onError: (_) => null),
    ]);
    return _reads().followedLatestComments([
      for (final (i, id) in ids.indexed)
        if (own[i] == null) id,
    ], myProfileId: myProfileId);
  }

  /// [id] changed (a like, a vibe, a repost, a comment): the next card to ask
  /// about it gets the server's answer. Does not refresh cards on screen.
  void forget(String id) {
    _liked.forget(id);
    _reposted.forget(id);
    _reactions.forget(id);
    _newsCounts.forget(id);
    _ownComments.forget(id);
    for (final read in _followedComments.values) {
      read.forget(id);
    }
  }

  /// Whether the viewer follows [profileId], as a follow button just read it.
  /// When it changed, the replies of followed people are read again.
  void noteFollowing(String profileId, bool following) {
    final before = _follows[profileId];
    _follows[profileId] = following;
    if (before == null || before == following) return;
    for (final read in _followedComments.values) {
      read.clear();
    }
  }
}

/// The six vibes a news story takes, in the picker's order.
const List<String> newsVibeIds = <String>[
  'bbcccbeb-e506-4906-8a58-018659d0a43d',
  '477472a9-7535-42b6-b08d-d6054eee9856',
  '350a7cca-b044-4b22-8c96-add0dd39c059',
  '177211d5-73a4-4835-a7f2-48fd238c778d',
  'f4a9f402-2dbd-40a9-8a6c-61cbea065145',
  '4af43b42-a0f3-4008-812b-0b40548e32f6',
];

final postCardReadsProvider = Provider<PostCardReads>((ref) {
  ref.watch(feedViewerProvider);
  return PostCardReads(
    () => PostCardReadsRepository(ref.read(supabaseServiceProvider)),
    () => ref.read(postRepositoryProvider),
    newsVibeIds: newsVibeIds,
  );
});
