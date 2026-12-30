// KAN-1139: what opening Home asks the server for, counted per table.
import 'package:dabbler/features/social/providers/feed_notifier.dart';
import 'package:dabbler/features/social/providers/post_providers.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../web_layout_4/app_support.dart'
    show closeApp, openApp, phone, settle;
import 'support.dart';

const _tables = ['likes', 'reactions', 'post_reposts', 'profile_follows'];

void main() {
  setUpAll(startOnFakeServer);

  testWidgets('a Home load asks once for the feed and once per table for its '
      'cards; a next page asks once more', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    await openApp(tester, size: phone, at: RoutePaths.home);
    await settle(tester, 30);
    final feed = find.byType(CustomScrollView).first;
    final c = ProviderScope.containerOf(tester.element(feed));
    expect(c.read(feedNotifierProvider).items, hasLength(20));
    expect(server.count('rpc/get_home_feed'), 1);

    // Read to the end of the first page.
    for (var i = 0; i < 40 && server.count('rpc/get_home_feed') < 2; i++) {
      await tester.drag(feed, const Offset(0, -300));
      await settle(tester, 2);
    }
    await settle(tester, 4);
    expect(c.read(feedNotifierProvider).items, hasLength(40));

    // And on through the second.
    for (var i = 0; i < 10; i++) {
      await tester.drag(feed, const Offset(0, -300));
      await settle(tester, 2);
    }
    final pages = server.count('rpc/get_home_feed');
    expect(pages, lessThanOrEqualTo(3));
    for (final table in _tables) {
      expect(server.count(table), lessThanOrEqualTo(pages), reason: table);
    }
    // The viewer's own replies, then the followed people's.
    expect(server.count('comments'), lessThanOrEqualTo(pages * 2));

    await closeApp(tester);
    debugDefaultTargetPlatformOverride = null;
  });

  test('every card reads the same answers as one at a time', () async {
    final (:container, account: _) = freshContainer();
    container.listen(feedNotifierProvider, (_, _) {});
    await turn(100);
    Future<T> read<T>(AutoDisposeFutureProvider<T> p) {
      container.listen(p, (_, _) {});
      return container.read(p.future);
    }

    server.clearLog();
    await Future.wait([
      for (var i = 0; i < 20; i++)
        if (i != 2) ...[
          read(
            hasLikedProvider('post-$i'),
          ).then((v) => expect(v, i % 3 == 0, reason: 'liked $i')),
          read(
            hasRepostedProvider('post-$i'),
          ).then((v) => expect(v, i % 5 == 0, reason: 'reposted $i')),
          read(myReactionsProvider('post-$i')).then(
            (v) => expect(v, {if (i % 4 == 0) 'vibe-1'}, reason: 'vibes $i'),
          ),
          if (i % 3 == 1)
            read(latestCommentProvider('post-$i')).then(
              (v) => expect(
                v?.body,
                '${i.isOdd ? 'p1' : 'friend'} on post-$i',
                reason: 'reply $i',
              ),
            ),
        ],
    ]);
    for (final table in _tables) {
      expect(server.count(table), 1, reason: table);
    }
    expect(server.count('comments'), 2);
  });
}
