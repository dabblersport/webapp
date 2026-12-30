// KAN-1139: one feed call per load, and the reloads that must still happen.
import 'dart:async';

import 'package:dabbler/data/models/feed/feed_item.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/social/providers/feed_notifier.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart'
    show DabblerMotion;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_postgrest.dart';
import 'support.dart';

const _rpc = 'rpc/get_home_feed';

List<String> _ids(ProviderContainer c) => [
  for (final i in c.read(feedNotifierProvider).items)
    if (i is FeedPostItem) i.post.id,
];

/// Holds every feed call until its completer is completed.
List<Completer<void>> _holdFeed() {
  final held = <Completer<void>>[];
  final answer = server.rpcs['get_home_feed']!;
  server.rpcs['get_home_feed'] = (body) async {
    final gate = Completer<void>();
    held.add(gate);
    await gate.future;
    return answer(body);
  };
  return held;
}

void main() {
  setUpAll(startOnFakeServer);

  void setPersona(ProviderContainer c, String? name) =>
      c.read(activeProfileTypeProvider.notifier).state = name;

  test('the persona becoming known does not load the feed again', () async {
    final (:container, account: _) = freshContainer();
    container.listen(feedNotifierProvider, (_, _) {});
    await turn();
    setPersona(container, 'player');
    await turn(100);
    expect(server.count(_rpc), 1);
    expect(_ids(container), hasLength(20));
  });

  test('a real persona switch loads the feed again', () async {
    final (:container, account: _) = freshContainer();
    setPersona(container, 'player');
    container.listen(feedNotifierProvider, (_, _) {});
    await turn(100);
    setPersona(container, 'organiser');
    await turn(100);
    expect(server.count(_rpc), 2);
    expect(_ids(container), hasLength(20));
  });

  test('another account never sees the last one\'s feed, not even from a '
      'call still on its way', () async {
    final (:container, :account) = freshContainer();
    final states = <FeedState>[];
    container.listen(feedNotifierProvider, (_, s) => states.add(s));
    await turn(100);
    expect(_ids(container), hasLength(20));

    final held = _holdFeed();
    unawaited(container.read(feedNotifierProvider.notifier).load());
    await turn();
    states.clear();
    account.become('u2');
    await turn();
    expect(states.first, isA<FeedLoading>());
    expect(container.read(feedNotifierProvider).items, isEmpty);

    // u1's call answers late: nothing of it shows, and nothing follows it.
    server.clearLog();
    held.first.complete();
    await turn();
    expect(container.read(feedNotifierProvider).items, isEmpty);
    expect(server.count('posts'), 0);

    held.last.complete();
    await turn(100);
    expect(_ids(container), hasLength(20));
  });

  test('a forced reload (pull to refresh, after posting) asks again while a '
      'load runs, and its answer wins', () async {
    final (:container, account: _) = freshContainer();
    final held = _holdFeed();
    container.listen(feedNotifierProvider, (_, _) {});
    await turn();
    // The post is made while the first load runs.
    server.tables['posts']!.add(postRow(-1)..['id'] = 'mine');
    final answer = server.rpcs['get_home_feed']!;
    server.rpcs['get_home_feed'] = (body) async => [
      {
        'activity_id': 'mine',
        'activity_type': 'post',
        'item_kind': 'post',
        'cursor_id': 'post--1',
        'feed_at': DateTime.now().toUtc().toIso8601String(),
      },
      ...(await Future.any([
            answer(body),
            Future<Object?>.value(const <Object>[]),
          ]))!
          as List,
    ];
    expect(await container.read(feedNotifierProvider.notifier).load(), isTrue);
    expect(server.count(_rpc), 2);
    expect(_ids(container), ['mine']);
    held.first.complete();
    await turn(100);
    expect(_ids(container), ['mine']);
  });

  group('the retry after a statement timeout', () {
    final afterRetry = DabblerMotion.delayRetryLong.inMilliseconds + 200;

    test('is sent once for a load someone waits for', () async {
      final (:container, account: _) = freshContainer();
      server.failures[_rpc] = 1;
      container.listen(feedNotifierProvider, (_, _) {});
      await turn(afterRetry);
      expect(server.count(_rpc), 2);
      expect(_ids(container), hasLength(20));
    });

    test('is not sent for a load that was replaced', () async {
      final (:container, account: _) = freshContainer();
      server.failures[_rpc] = 1;
      container.listen(feedNotifierProvider, (_, _) {});
      await turn();
      await container.read(feedNotifierProvider.notifier).load();
      await turn(afterRetry);
      expect(server.count(_rpc), 2);
    });

    test('is not sent for a feed that is gone', () async {
      final (:container, account: _) = freshContainer();
      server.failures[_rpc] = 1;
      container.listen(feedNotifierProvider, (_, _) {});
      await turn();
      container.dispose();
      await turn(afterRetry);
      expect(server.count(_rpc), 1);
    });
  });
}
