// KAN-1137: addresses and links that led to an empty page, to no page, or to
// one with no way out.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/core/navigation/back_or_tab.dart';
import 'package:dabbler/features/activities/data/models/activity_feed_event.dart';
import 'package:dabbler/features/activities/domain/activity_log_merge.dart';
import 'package:dabbler/features/activities/domain/activity_title.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/services/notifications/push_prompt_preference.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/web_layout_4/app_support.dart';

const String _id = '11111111-1111-4111-8111-111111111111';

/// The server answers the story's read with [rows], or throws what it throws.
void _news(FutureOr<List<Object?>> Function() rows) {
  answer = (r) async =>
      r.url.path.endsWith('/${SupabaseConfig.publishedNewsTable}') &&
          r.url.queryParameters['id'] == 'eq.$_id'
      ? await rows()
      : null;
  addTearDown(() => answer = null);
}

Finder get _back =>
    find.bySemanticsLabel(RegExp(r'^(Back|Go back)$')).hitTestable();

ActivityFeedEvent _event(
  String subject,
  String verb, [
  Map<String, dynamic>? payload,
]) => ActivityFeedEvent(
  id: '$subject$verb',
  subjectType: subject,
  subjectId: 's',
  verb: verb,
  timeBucket: 'past',
  happenedAt: DateTime(2026),
  priority: 1,
  payload: payload,
);

void main() {
  setUpAll(() async {
    await initApp();
    // Home would ask Firebase, which a test has not, and offer notifications.
    SharedPreferences.setMockInitialValues({
      PushPromptPreference.preferenceKey: 'never',
    });
  });

  // The first open warms the app up.
  testWidgets('warm up', (t) async {
    await openApp(t, size: phone, at: RoutePaths.aboutTerms);
    await closeApp(t);
  });

  // Semantics are off while these open: the router is left on another page by
  // the test before, and the framework's own Cupertino transition from it trips
  // a debug check on semantics.
  group('a news story by its address', () {
    testWidgets('loads by its id, and Back leaves it', (t) async {
      _news(
        () => [
          {
            'id': _id,
            'title': {'en': 'A new court opens'},
            'body': {'en': 'It opens on Monday.'},
            'created_at': '2026-12-01T00:00:00Z',
          },
        ],
      );
      await openApp(t, size: phone, at: '/news/$_id');
      final handle = t.ensureSemantics();
      await t.pump();
      expect(find.text('It opens on Monday.'), findsOneWidget);
      await t.tap(_back.first);
      await settle(t);
      expect(address, RoutePaths.home);
      handle.dispose();
      await closeApp(t);
    }, semanticsEnabled: false);

    testWidgets('says so when there is none, for a bad id too', (t) async {
      _news(() => []);
      for (final id in [_id, 'nope']) {
        await openApp(t, size: phone, at: '/news/$id');
        expect(find.byKey(const ValueKey('news-not-found')), findsOneWidget);
        await closeApp(t);
      }
    }, semanticsEnabled: false);

    testWidgets('offers a retry when the connection fails', (t) async {
      var up = false;
      _news(() => up ? [] : throw const SocketException('Failed host lookup'));
      await openApp(t, size: phone, at: '/news/$_id');
      final l = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l.news_load_failed), findsOneWidget);
      expect(find.text(l.error_connection), findsOneWidget);
      up = true;
      await t.tap(find.text(l.feed_retry));
      await settle(t);
      expect(find.byKey(const ValueKey('news-not-found')), findsOneWidget);
      await closeApp(t);
    }, semanticsEnabled: false);
  });

  testWidgets('"Find Sports Games" on Activities opens Play', (t) async {
    await openApp(t, size: phone, at: RoutePaths.activities);
    await t.tap(find.text('Find Sports Games'));
    await settle(t);
    expect(address, RoutePaths.play);
    await closeApp(t);
  });

  testWidgets('My squads by its address has a way out', (t) async {
    final handle = t.ensureSemantics();
    await openApp(t, size: phone, at: RoutePaths.squads);
    await t.tap(_back.first);
    await settle(t);
    expect(address, RoutePaths.home);
    handle.dispose();
    await closeApp(t);
  });

  testWidgets('a page leaving for a tab can ask if it has a page under it', (
    t,
  ) async {
    final r = GoRouter(
      initialLocation: '/chats',
      routes: [
        GoRoute(path: '/chats', builder: (_, __) => const SizedBox()),
        GoRoute(path: '/over', builder: (_, __) => const SizedBox()),
        StatefulShellRoute.indexedStack(
          builder: (_, __, shell) => shell,
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(path: '/tab', builder: (_, __) => const SizedBox()),
              ],
            ),
          ],
        ),
      ],
    );
    addTearDown(r.dispose);
    await t.pumpWidget(
      WidgetsApp.router(routerConfig: r, color: const Color(0xFFFFFFFF)),
    );
    final seen = <bool>[];
    void ask() => seen.add(canPopInBuild(r));
    r.routerDelegate.addListener(ask);
    r.go('/tab');
    await t.pumpAndSettle();
    expect(seen, [false]);
    r.push('/over');
    await t.pumpAndSettle();
    expect(canPopInBuild(r), isTrue);
    r.routerDelegate.removeListener(ask);
  });

  testWidgets('Settings by its address shows the profile\'s own portrait', (
    t,
  ) async {
    requests.clear();
    await openApp(t, size: phone, at: '/settings');
    final avatar = t.widget<DabblerAvatar>(
      find
          .descendant(
            of: find.byType(DabblerInputRow),
            matching: find.byType(DabblerAvatar),
          )
          .first,
    );
    expect(avatar.seed, 'Sam Saved');
    await closeApp(t);
  });

  group('activity titles', () {
    final ar = lookupAppLocalizations(const Locale('ar'));
    final en = lookupAppLocalizations(const Locale('en'));

    test('every type the log makes has Arabic words', () {
      for (final (subject, verb) in [
        ('game', 'created'),
        ('game', 'joined'),
        ('game', 'left'),
        ('post', 'posted'),
        ('post', 'reposted'),
        ('post', 'commented'),
        ('social', 'liked'),
        ('social', 'followed'),
        ('social', 'created_meetup'),
        ('social', 'joined_meetup'),
        ('social', 'active'),
        ('reward', 'earned'),
        ('payment', 'payment_succeeded'),
      ]) {
        expect(
          activityTitle(ar, _event(subject, verb)),
          isNot(matches('[A-Za-z]')),
          reason: '$subject $verb',
        );
      }
    });

    test('a stored title, and a type with no words, stay as stored', () {
      expect(
        activityTitle(ar, _event('game', 'joined', {'title': 'Padel'})),
        'Padel',
      );
      expect(
        activityTitle(en, _event('security', 'new_device')),
        'New device security',
      );
    });

    test('search finds a row by the title it shows', () {
      final events = [_event('game', 'joined'), _event('reward', 'earned')];
      expect(
        searchActivityLog(events, ar.activity_title_game_joined).single.verb,
        'joined',
      );
      expect(searchActivityLog(events, 'joined game').single.verb, 'joined');
    });

    testWidgets('the log shows them in Arabic', (t) async {
      answer = (r) async =>
          r.url.path.endsWith(SupabaseConfig.rpcGetActivityFeed)
          ? jsonDecode(
              '[{"id":"a1","subject_type":"game","subject_id":"g1",'
              '"verb":"joined","time_bucket":"past",'
              '"happened_at":"${DateTime.now().toIso8601String()}",'
              '"priority":1}]',
            )
          : null;
      addTearDown(() => answer = null);
      await openApp(
        t,
        size: wide,
        at: RoutePaths.notifications,
        locale: const Locale('ar'),
      );
      expect(find.text(ar.activity_title_game_joined), findsOneWidget);
      expect(find.text('Joined game'), findsNothing);
      await closeApp(t);
    });
  });
}
