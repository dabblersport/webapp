// KAN-1077 item 8: the router's profile check queries at most once per user.

import 'dart:async';

import 'package:dabbler/app/profile_existence_cache.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('N redirects with a profile -> 1 query', () async {
    final cache = ProfileExistenceCache();
    var queries = 0;
    for (var i = 0; i < 50; i++) {
      expect(await cache.hasProfile('u1', () async => ++queries > 0), isTrue);
    }
    expect(queries, 1);
  });

  test('sign-out resets; a user change asks again', () async {
    final cache = ProfileExistenceCache();
    var queries = 0;
    Future<bool> q() async => ++queries > 0;
    await cache.hasProfile('u1', q);
    cache.reset();
    await cache.hasProfile('u1', q);
    await cache.hasProfile('u2', q);
    await cache.hasProfile('u2', q);
    expect(queries, 3);
  });

  test('no profile: asked again only after the cooldown', () async {
    var now = DateTime(2026, 12, 16, 12);
    final cache = ProfileExistenceCache(
      now: () => now,
      retryAfter: const Duration(seconds: 30),
    );
    var queries = 0;
    Future<bool> none() async {
      queries++;
      return false;
    }

    for (var i = 0; i < 10; i++) {
      expect(await cache.hasProfile('u1', none), isFalse);
    }
    expect(queries, 1);
    now = now.add(const Duration(seconds: 31));
    await cache.hasProfile('u1', none);
    expect(queries, 2);
    cache.markHasProfile('u1');
    expect(await cache.hasProfile('u1', none), isTrue);
    expect(queries, 2);
  });

  test('a failed query is not remembered as an answer', () async {
    final cache = ProfileExistenceCache();
    await expectLater(
      cache.hasProfile('u1', () async => throw Exception('timeout')),
      throwsException,
    );
    expect(await cache.hasProfile('u1', () async => true), isTrue);
  });

  test('KAN-1105: a late "no" does not overwrite a created profile', () async {
    final cache = ProfileExistenceCache();
    final answer = Completer<bool>();
    final pending = cache.hasProfile('u1', () => answer.future);
    cache.markHasProfile('u1');
    answer.complete(false);
    expect(await pending, isTrue);
    expect(await cache.hasProfile('u1', () async => false), isTrue);
  });
}
