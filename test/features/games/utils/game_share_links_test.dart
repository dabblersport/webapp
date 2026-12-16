// KAN-1071: every share-link builder uses the one configured share origin (KAN-597), never `dabbler.app`.
import 'dart:io';

import 'package:dabbler/features/games/utils/game_helpers.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler/utils/helpers/deep_links.dart';
import 'package:dabbler/utils/helpers/share_links.dart';
import 'package:dabbler/utils/helpers/social_helpers/content_sharing_helper.dart';
import 'package:flutter_test/flutter_test.dart';

const _id = '3f1c2a9e-8b7d-4c6e-9a5f-0d1e2b3c4d5e';
const _tok = 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb';

void main() {
  final origin = ShareLinks.origin();

  test('without a WEB_LINK_BASE define the origin is the production host', () {
    expect(RoutePaths.webLinkBase, 'https://app.dabbler.pro');
    expect(origin, 'https://app.dabbler.pro');
    expect(DeepLinks.isAllowedOrigin(origin), isTrue);
  });

  test('game share and join links use the share origin', () {
    expect(GameHelpers.generateGameShareLink(gameId: _id), '$origin/game/$_id');
    expect(GameHelpers.generateJoinGameLink(gameId: _id), '$origin/game/$_id');
    expect(
      GameHelpers.generateJoinGameLink(gameId: _id, linkToken: _tok),
      startsWith('$origin/game/$_id?'),
    );
  });

  test('the calendar event url is the game share link', () {
    final event = GameHelpers.createCalendarEventData(
      title: 't',
      startTime: DateTime(2026, 12, 16, 18),
      duration: const Duration(hours: 1),
      venueName: 'v',
      gameId: _id,
    );
    expect(event['url'], '$origin/game/$_id');
  });

  test('every builder shares one origin', () {
    for (final link in [
      ShareLinks.post(_id),
      ShareLinks.venue(_id),
      ShareLinks.meetup(_id),
      ShareLinks.profile(_id),
      RoutePaths.gameLink(_id),
      ContentSharingHelper.generateDeepLink(type: 'post', id: _id),
    ]) {
      expect(link, startsWith('$origin/'));
    }
  });

  test('no share link in lib/ points at dabbler.app', () {
    final bad = RegExp(r'(?<!com\.)dabbler\.app');
    final hits = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => bad.hasMatch(f.readAsStringSync()))
        .map((f) => f.path)
        .toList();
    expect(hits, isEmpty);
  });
}
