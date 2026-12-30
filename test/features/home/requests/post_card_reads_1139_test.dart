// KAN-1139: the batched card reads stay right after an action, when a post is
// busy, and when a request fails.
import 'package:dabbler/core/constants/timing/home_feed_timing.dart';
import 'package:dabbler/core/data/supabase_remote_data_source.dart';
import 'package:dabbler/data/repositories/post_card_reads_repository.dart';
import 'package:dabbler/features/home/presentation/widgets/home_news_rows.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/social/providers/feed_notifier.dart';
import 'package:dabbler/features/social/providers/post_card_reads.dart';
import 'package:dabbler/features/social/providers/post_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_postgrest.dart';
import 'support.dart';

void main() {
  setUpAll(startOnFakeServer);

  late ProviderContainer c;
  setUp(() => c = freshContainer().container);

  /// What a card built now shows; it is gone again afterwards.
  Future<T> card<T>(AutoDisposeFutureProvider<T> p) async {
    final sub = c.listen(p, (_, _) {});
    try {
      return await c.read(p.future);
    } finally {
      sub.close();
      await turn(1);
    }
  }

  Future<void> loadFeed() async {
    c.listen(feedNotifierProvider, (_, _) {});
    await turn(100);
  }

  PostActionsNotifier actions() => c.read(postActionsProvider.notifier);

  group('an action shows at once, and still after the card is rebuilt', () {
    test('like and unlike', () async {
      await loadFeed();
      final seen = <bool?>[];
      final sub = c.listen(
        hasLikedProvider('post-1'),
        (_, v) => seen.add(v.valueOrNull),
      );
      expect(await c.read(hasLikedProvider('post-1').future), isFalse);
      expect(await actions().likePost('post-1'), isTrue);
      expect(await c.read(hasLikedProvider('post-1').future), isTrue);
      sub.close();
      await turn();
      expect(await card(hasLikedProvider('post-1')), isTrue);
      expect(await actions().unlikePost('post-1'), isTrue);
      expect(await card(hasLikedProvider('post-1')), isFalse);
      // Its page mates were not asked about again.
      server.clearLog();
      expect(await card(hasLikedProvider('post-3')), isTrue);
      expect(server.count('likes'), 0);
    });

    test('vibe', () async {
      await loadFeed();
      expect(await card(myReactionsProvider('post-1')), isEmpty);
      await actions().reactToPost('post-1', 'vibe-2');
      expect(await card(myReactionsProvider('post-1')), {'vibe-2'});
      await actions().removeReaction('post-1', 'vibe-2');
      expect(await card(myReactionsProvider('post-1')), isEmpty);
    });

    test('undo a repost', () async {
      await loadFeed();
      expect(await card(hasRepostedProvider('post-5')), isTrue);
      await actions().undoRepost('post-5');
      expect(await card(hasRepostedProvider('post-5')), isFalse);
    });

    test('my new reply is the one under the post', () async {
      await loadFeed();
      expect(
        (await card(latestCommentProvider('post-4')))?.body,
        contains('friend'),
      );
      await actions().addComment(postId: 'post-4', body: 'Me too');
      expect((await card(latestCommentProvider('post-4')))?.body, 'Me too');
    });

    test('a person just followed: their reply shows', () async {
      await loadFeed();
      server.rpcs['rpc_is_following_user'] = (_) async => false;
      expect(
        (await card(latestCommentProvider('post-4')))?.body,
        contains('friend'),
      );
      const key = (currentProfileId: 'p1', targetProfileId: 'stranger');
      c.listen(isFollowingProvider(key), (_, _) {});
      expect(await c.read(isFollowingProvider(key).future), isFalse);
      server.tables['profile_follows']!.add({
        'id': 'f2',
        'follower_profile_id': 'p1',
        'following_profile_id': 'stranger',
      });
      for (final name in server.rpcs.keys.toList()) {
        if (name.contains('following')) {
          server.rpcs[name] = (_) async => true;
        }
      }
      c.invalidate(isFollowingProvider(key));
      expect(await c.read(isFollowingProvider(key).future), isTrue);
      expect(
        (await card(latestCommentProvider('post-4')))?.body,
        contains('stranger'),
      );
    });

    test('a post that changed elsewhere is read again', () async {
      await loadFeed();
      expect(await card(hasLikedProvider('post-1')), isFalse);
      server.tables['likes']!.add({
        'id': 'other-device',
        'parent_activity_id': 'post-1',
        'profile_id': 'p1',
      });
      await c.read(feedNotifierProvider.notifier).refreshPost('post-1');
      expect(await card(hasLikedProvider('post-1')), isTrue);
    });
  });

  test('without a page (post detail) one post is one plain read', () async {
    expect(await card(hasLikedProvider('post-3')), isTrue);
    final r = server.requests.last;
    expect(r.url.queryParameters['parent_activity_id'], 'eq.post-3');
  });

  test('a failed read shows a card as not liked, and is not kept', () async {
    await loadFeed();
    server.failures['likes'] = 1;
    final both = await Future.wait([
      card(hasLikedProvider('post-0')),
      card(hasLikedProvider('post-3')),
    ]);
    expect(both, [false, false]);
    expect(server.count('likes'), 1);
    expect(await card(hasLikedProvider('post-3')), isTrue);
  });

  test('an answer is used again for a minute, then the page is read once '
      'more', () async {
    var now = DateTime(2027);
    final reads = PostCardReads(
      () => PostCardReadsRepository(c.read(supabaseServiceProvider)),
      () => c.read(postRepositoryProvider),
      newsVibeIds: newsVibeIds,
      now: () => now,
    );
    reads.addShown(
      (await c.read(postRepositoryProvider).getPostsByIds([
        'post-0',
        'post-1',
      ])).requireValue,
    );
    expect(await reads.liked('post-0'), isTrue);
    now = now.add(HomeFeedTiming.cardReadsFresh - const Duration(seconds: 1));
    expect(await reads.liked('post-1'), isFalse);
    expect(server.count('likes'), 1);
    now = now.add(const Duration(seconds: 2));
    expect(await reads.liked('post-1'), isFalse);
    expect(await reads.liked('post-0'), isTrue);
    expect(server.count('likes'), 2);
  });

  group('nothing is cut short', () {
    for (final cap in [1000, 300]) {
      test('news reactions past $cap rows a read', () async {
        server.maxRows = cap;
        server.tables['reactions'] = [
          for (var i = 0; i < 1700; i++)
            {
              'id': 'r${'$i'.padLeft(5, '0')}',
              'parent_activity_id': i < 1500 ? 'news-a' : 'news-b',
              'vibe_id': newsVibeIds[i % 2],
              'actor_profile_id': 'someone-$i',
            },
        ];
        final [a, b] = await Future.wait([
          card(homeNewsReactionCountsProvider('news-a')),
          card(homeNewsReactionCountsProvider('news-b')),
        ]);
        expect(a, {newsVibeIds[0]: 750, newsVibeIds[1]: 750});
        expect(b, {newsVibeIds[0]: 100, newsVibeIds[1]: 100});
      });
    }

    test('a busy post does not hide the reply under a quiet one', () async {
      Row comment(int i, String post, DateTime at) => {
        'id': 'busy-$i',
        'parent_activity_id': post,
        'author_profile_id': 'p1',
        'author_user_id': 'u1',
        'body': 'reply $i',
        'is_deleted': false,
        'is_hidden_admin': false,
        'like_count': 0,
        'created_at': at.toIso8601String(),
      };
      final start = DateTime.utc(2026, 12);
      server.tables['comments'] = [
        comment(0, 'quiet', start),
        for (var i = 1; i <= 250; i++)
          comment(i, 'busy', start.add(Duration(minutes: i))),
      ];
      final [busy, quiet, none] = await Future.wait([
        card(latestCommentProvider('busy')),
        card(latestCommentProvider('quiet')),
        card(latestCommentProvider('none')),
      ]);
      expect(busy?.body, 'reply 250');
      expect(quiet?.body, 'reply 0');
      expect(none, isNull);
    });

    test('more follows than one read or one filter holds', () async {
      server.maxRows = 100;
      server.tables['profile_follows'] = [
        for (var i = 0; i < 230; i++)
          {
            'follower_profile_id': 'p1',
            'following_profile_id': i == 229
                ? 'zz-last'
                : 'f${'$i'.padLeft(4, '0')}',
          },
      ];
      server.tables['comments']!.firstWhere(
        (r) => r['id'] == 'c4-a',
      )['author_profile_id'] = 'zz-last';
      expect(
        (await card(latestCommentProvider('post-4')))?.body,
        contains('friend'),
      );
    });
  });
}
