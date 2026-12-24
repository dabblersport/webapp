// KAN-1093 re-QA 4, D1: class and course chats in Messages. Rows of kind
// `class` and `course` parse, render like a meetup row, open the shared chat
// by conversation id, and the thread header links to the class or course.
// An unknown kind is skipped, never fatal. Fake repository only.

import 'package:dabbler/features/messaging/data/fake_messaging_repository.dart';
import 'package:dabbler/features/messaging/domain/models/my_conversation.dart';
import 'package:dabbler/features/messaging/presentation/dm_thread_route.dart';
import 'package:dabbler/features/messaging/presentation/messages_list_route.dart';
import 'package:dabbler/features/messaging/presentation/providers/messages_list_providers.dart';
import 'package:dabbler/features/messaging/presentation/providers/messaging_providers.dart';
import 'package:dabbler/features/messaging/presentation/screens/game_chat_screen.dart';
import 'package:dabbler/features/messaging/presentation/screens/messages_list_screen.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../support/fake_backend.dart';

final _now = DateTime.utc(2026, 12, 24, 12);

List<MyConversation> _rows() => [
  MyConversation(
    conversationId: 'conv-cls',
    kind: MyConversationKind.classChat,
    classId: 'cls-1',
    title: 'Padel Fundamentals',
    sport: 'Padel',
    startAt: DateTime.utc(2026, 12, 28, 18),
    state: MyConversationState.send,
    lastActivityAt: _now.subtract(const Duration(minutes: 5)),
  ),
  MyConversation(
    conversationId: 'conv-crs',
    kind: MyConversationKind.courseChat,
    courseId: 'crs-1',
    title: 'Junior Football Skills',
    sport: 'Football',
    startAt: DateTime.utc(2026, 12, 29, 17),
    state: MyConversationState.readOnly,
    lastActivityAt: _now.subtract(const Duration(hours: 1)),
  ),
  MyConversation(
    conversationId: 'conv-g1',
    gameId: 'g1',
    title: 'Friday football',
    sport: 'Football',
    startAt: DateTime.utc(2026, 12, 26, 19),
    state: MyConversationState.send,
    lastActivityAt: _now.subtract(const Duration(hours: 2)),
  ),
];

FakeMessagingRepository _repo({bool empty = false}) {
  final repo = FakeMessagingRepository(currentUserId: 'me')
    ..seedMyConversations([
      for (final r in _rows())
        // An empty course chat still takes messages.
        empty && r.kind == MyConversationKind.courseChat
            ? MyConversation(
                conversationId: r.conversationId,
                kind: r.kind,
                courseId: r.courseId,
                title: r.title,
                sport: r.sport,
                startAt: r.startAt,
                state: MyConversationState.send,
                lastActivityAt: r.lastActivityAt,
              )
            : r,
    ]);
  // The fake keeps messages by conversation id (`conv-<id>`).
  repo.seedGameConversation('cls', messageCount: empty ? 0 : 2);
  repo.seedGameConversation('crs', messageCount: empty ? 0 : 1);
  repo.seedGameConversation('g1', messageCount: 1);
  return repo;
}

Widget _app(
  FakeMessagingRepository repo,
  Locale locale, {
  String initial = '/',
  List<String>? opened,
}) {
  final router = GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(path: '/', builder: (_, _) => const MessagesListScreen()),
      GoRoute(
        path: dmThreadRoutePath,
        name: dmThreadRouteName,
        builder: (_, s) => GameChatScreen.dm(
          conversationId: s.pathParameters[messagesListDmRouteParam]!,
        ),
      ),
      GoRoute(
        path: '/classes/:id',
        builder: (_, s) {
          opened?.add(RoutePaths.classDetail(s.pathParameters['id']!));
          return const SizedBox(key: ValueKey('class-detail'));
        },
      ),
      GoRoute(
        path: '/courses/:id',
        builder: (_, s) {
          opened?.add(RoutePaths.courseDetail(s.pathParameters['id']!));
          return const SizedBox(key: ValueKey('course-detail'));
        },
      ),
    ],
  );
  addTearDown(router.dispose);
  return ProviderScope(
    overrides: [
      fakeMessagingBackend,
      fakeMessagingRepositoryProvider.overrideWithValue(repo),
      messagingClockProvider.overrideWithValue(() => _now),
      gameChatPollIntervalProvider.overrideWithValue(null),
      messagesListFlagsProvider.overrideWithValue((
        messaging: true,
        gameChat: true,
      )),
    ],
    child: MaterialApp.router(
      debugShowCheckedModeBanner: false,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: DabblerDesignSystemTheme.withTokens(ThemeData.light()),
      routerConfig: router,
    ),
  );
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  group('parseList', () {
    test('class, course and unknown rows', () {
      final list = MyConversation.parseList([
        {
          'conversation_id': 'k1',
          'game_id': 'cls-1',
          'game_title': 'Padel Fundamentals',
          'sport': 'Padel',
          'start_at': '2026-12-28T18:00:00Z',
          'state': 'send',
          'kind': 'class',
          'muted': true,
        },
        {
          'conversation_id': 'k2',
          'game_id': 'crs-1',
          'state': 'read_only',
          'kind': 'course',
        },
        {
          'conversation_id': 'k3',
          'game_id': 'x',
          'state': 'send',
          'kind': 'tournament',
        },
        {'conversation_id': 'c1', 'game_id': 'g1', 'state': 'send'},
      ]).requireValue;
      expect(list.map((c) => c.conversationId), ['k1', 'k2', 'c1']);
      final k1 = list[0];
      expect(k1.kind, MyConversationKind.classChat);
      expect(k1.classId, 'cls-1');
      expect(k1.gameId, isNull);
      expect(k1.isClassOrCourse, isTrue);
      expect(k1.title, 'Padel Fundamentals');
      expect(k1.muted, isTrue);
      expect(k1.toJson()['game_id'], 'cls-1');
      expect(k1.toJson()['kind'], 'class');
      final k2 = list[1];
      expect(k2.kind, MyConversationKind.courseChat);
      expect(k2.courseId, 'crs-1');
      expect(k2.state, MyConversationState.readOnly);
      expect(MyConversation.parse(k2.toJson()).requireValue, k2);
    });

    test('a class row without its id is malformed; a non-list fails', () {
      expect(
        MyConversation.parseList([
          {'conversation_id': 'k1', 'state': 'send', 'kind': 'class'},
        ]).isFailure,
        isTrue,
      );
      expect(MyConversation.parseList({'rows': []}).isFailure, isTrue);
      expect(MyConversation.parseList(null).isFailure, isTrue);
    });
  });

  for (final locale in const [Locale('en'), Locale('ar')]) {
    final ar = locale.languageCode == 'ar';
    group('[${locale.languageCode}]', () {
      testWidgets('the list renders class and course rows beside a game', (
        tester,
      ) async {
        await tester.pumpWidget(_app(_repo(), locale));
        await _settle(tester);
        expect(tester.takeException(), isNull);
        expect(find.byKey(MessagesListScreen.errorKey), findsNothing);
        expect(find.byKey(MessagesListScreen.rowKey('g1')), findsOneWidget);
        for (final id in ['conv-cls', 'conv-crs']) {
          expect(
            find.byKey(MessagesListScreen.classRowKey(id)),
            findsOneWidget,
          );
        }
        final cls = tester.widget<DabblerConversationRow>(
          find.byKey(MessagesListScreen.classRowKey('conv-cls')),
        );
        expect(cls.title, 'Padel Fundamentals');
        expect(cls.sport, DabblerSport.fromKey('padel'));
        expect(cls.kindLabel, startsWith(ar ? 'حصة · ' : 'Class · '));
        final crs = tester.widget<DabblerConversationRow>(
          find.byKey(MessagesListScreen.classRowKey('conv-crs')),
        );
        expect(crs.kindLabel, startsWith(ar ? 'دورة · ' : 'Course · '));
      });

      testWidgets('tapping a class row opens its thread with a header link', (
        tester,
      ) async {
        final opened = <String>[];
        await tester.pumpWidget(_app(_repo(), locale, opened: opened));
        await _settle(tester);
        await tester.tap(
          find.byKey(MessagesListScreen.classRowKey('conv-cls')),
        );
        await _settle(tester);
        expect(find.byType(GameChatScreen), findsOneWidget);
        expect(find.byKey(GameChatScreen.errorKey), findsNothing);
        expect(find.byKey(GameChatScreen.threadKey), findsOneWidget);
        expect(find.byKey(GameChatScreen.composerKey), findsOneWidget);
        expect(find.text('Padel Fundamentals'), findsOneWidget);
        final l10n = AppLocalizations.of(
          tester.element(find.byType(GameChatScreen)),
        );
        await tester.tap(
          find.bySemanticsLabel(l10n.messaging_class_chat_details),
        );
        await _settle(tester);
        expect(opened, [RoutePaths.classDetail('cls-1')]);
      });

      testWidgets(
        'an ended course chat opens read-only, linked to the course',
        (tester) async {
          final opened = <String>[];
          await tester.pumpWidget(
            _app(
              _repo(),
              locale,
              initial: '/messaging/thread/conv-crs',
              opened: opened,
            ),
          );
          await _settle(tester);
          expect(find.byKey(GameChatScreen.errorKey), findsNothing);
          expect(find.byKey(GameChatScreen.closedNoticeKey), findsOneWidget);
          final l10n = AppLocalizations.of(
            tester.element(find.byType(GameChatScreen)),
          );
          expect(find.text(l10n.messaging_class_chat_closed), findsOneWidget);
          await tester.tap(
            find.bySemanticsLabel(l10n.messaging_course_chat_details),
          );
          await _settle(tester);
          expect(opened, [RoutePaths.courseDetail('crs-1')]);
        },
      );

      // QA round 4, A2: the empty class and course chats speak of the
      // class or course, never of "the players in this game".
      for (final (id, isCourse) in [('conv-cls', false), ('conv-crs', true)]) {
        testWidgets('an empty ${isCourse ? 'course' : 'class'} chat greets '
            'its ${isCourse ? 'course' : 'class'}', (tester) async {
          await tester.pumpWidget(
            _app(_repo(empty: true), locale, initial: '/messaging/thread/$id'),
          );
          await _settle(tester);
          expect(find.byKey(GameChatScreen.emptyKey), findsOneWidget);
          final l10n = AppLocalizations.of(
            tester.element(find.byType(GameChatScreen)),
          );
          final text = isCourse
              ? l10n.messaging_course_chat_empty
              : l10n.messaging_class_chat_empty;
          expect(
            text,
            ar
                ? (isCourse
                      ? 'قول أهلاً لكل اللي في الدورة.'
                      : 'قول أهلاً لكل اللي في الحصة.')
                : (isCourse
                      ? 'Say hello to everyone in this course.'
                      : 'Say hello to everyone in this class.'),
          );
          expect(find.text(text), findsOneWidget);
          expect(find.text(l10n.messaging_chat_empty_body), findsNothing);
        });
      }

      testWidgets('a game chat opened by id works beside class chats', (
        tester,
      ) async {
        await tester.pumpWidget(
          _app(_repo(), locale, initial: '/messaging/thread/conv-g1'),
        );
        await _settle(tester);
        expect(find.byKey(GameChatScreen.errorKey), findsNothing);
        expect(find.byKey(GameChatScreen.threadKey), findsOneWidget);
        expect(find.text('Friday football'), findsOneWidget);
      });
    });
  }
}
