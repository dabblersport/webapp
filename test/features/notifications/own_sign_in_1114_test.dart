// KAN-1114: the "New sign-in" alert never shows on the device it is about: not
// in the list, not in a count, not as an empty day header. Other devices keep
// it with its answers, a failed lookup shows it, and paging goes on past a page
// of hidden rows.
import 'dart:async';
import 'dart:convert';

import 'package:dabbler/core/cache/cache_providers.dart';
import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/core/fp/result.dart';
import 'package:dabbler/features/activities/presentation/controllers/activity_log_controller.dart';
import 'package:dabbler/features/activities/presentation/providers/activity_providers.dart';
import 'package:dabbler/features/notifications/data/models/notification_model.dart';
import 'package:dabbler/features/notifications/presentation/controllers/notifications_controller.dart';
import 'package:dabbler/features/notifications/presentation/providers/notifications_providers.dart';
import 'package:dabbler/features/notifications/presentation/providers/own_sign_in_notices.dart';
import 'package:dabbler/features/notifications/presentation/screens/notifications_screen_v2.dart';
import 'package:dabbler/features/notifications/presentation/widgets/notif_empty_state.dart';
import 'package:dabbler/features/notifications/presentation/widgets/notif_row.dart';
import 'package:dabbler/features/notifications/presentation/widgets/notif_section_header.dart';
import 'package:dabbler/features/security/data/security_repository.dart';
import 'package:dabbler/features/security/domain/security_sign_in.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/connectivity_overrides.dart';
import '../../support/render_mode.dart';
import '../home/home_test_harness.dart';
import '../security/security_fakes.dart' show FakeSecurityRepo;
import 'presentation/controllers/notifications_controller_test.dart'
    show FakeRealtime, FakeRepo;

const _failure = Failure(category: FailureCode.network, message: 'offline');
final _now = DateTime.now();

AppNotification _row(
  String id, {
  String kind = 'security.new_signin',
  String? signIn,
  bool read = false,
  int minutes = 1,
}) => AppNotification(
  id: id,
  toUserId: 'u1',
  kindKey: kind,
  title: 'Title $id',
  isRead: read,
  args: {if (signIn != null) 'sign_in_id': signIn},
  createdAt: _now.subtract(Duration(minutes: minutes)),
);

SecuritySignIn _signIn(
  String id, {
  bool current = false,
  String? installation,
  String? notice,
}) => SecuritySignIn(
  id: id,
  deviceLabel: 'Phone',
  signedInAt: _now,
  state: SignInState.newDevice,
  isCurrent: current,
  installationId: installation,
  notificationId: notice,
);

/// This device is `mine`; `other` is another device.
List<SecuritySignIn> get _ledger => [
  _signIn('mine', current: true, installation: 'inst-1', notice: 'n-mine'),
  _signIn('other', installation: 'inst-2', notice: 'n-other'),
];

class _Repo extends FakeRepo {
  final Set<String> unreadIds = {};
  final List<Set<String>> unreadIdCalls = [];

  @override
  Future<Result<Set<String>, Failure>> getUnreadIds(Set<String> ids) async {
    unreadIdCalls.add(ids);
    return Ok(unreadIds.intersection(ids));
  }
}

class _GatedSecurity extends FakeSecurityRepo {
  _GatedSecurity(super.rows);
  Completer<void>? loadGate;

  @override
  Future<Result<List<SecuritySignIn>, Failure>> signIns() async {
    await loadGate?.future;
    return super.signIns();
  }
}

class _Account extends CacheAccountNotifier {
  _Account(super.accountId) : super.fixed();
  void set(String? id) => state = id;
}

class _Activity extends StateNotifier<ActivityLogState>
    implements ActivityLogController {
  _Activity() : super(ActivityLogState(activities: const [], loaded: true));
  @override
  Future<void> load() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

String _session(String userId) {
  String b64(Map<String, dynamic> m) =>
      base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
  final exp =
      DateTime.now().add(const Duration(days: 30)).millisecondsSinceEpoch ~/
      1000;
  return jsonEncode({
    'access_token':
        '${b64({'alg': 'HS256', 'typ': 'JWT'})}.${b64({'sub': userId, 'exp': exp})}.sig',
    'token_type': 'bearer',
    'expires_in': 2592000,
    'expires_at': exp,
    'refresh_token': 'r',
    'user': {
      'id': userId,
      'aud': 'authenticated',
      'app_metadata': <String, dynamic>{},
      'user_metadata': <String, dynamic>{},
      'created_at': '2024-01-01T00:00:00Z',
    },
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _Repo repo;
  late FakeRealtime realtime;
  late _GatedSecurity security;
  late _Account account;

  setUp(() {
    repo = _Repo();
    realtime = FakeRealtime();
    security = _GatedSecurity(_ledger);
    account = _Account('u1');
  });

  List<Override> overrides() => [
    cacheAccountIdProvider.overrideWith((ref) => account),
    notificationsRepositoryProvider.overrideWithValue(repo),
    notificationRealtimeServiceProvider.overrideWith((ref, _) => realtime),
    securityRepositoryProvider.overrideWithValue(security),
    installationIdProvider.overrideWith((ref) async => 'inst-1'),
  ];

  Future<ProviderContainer> build() async {
    final c = ProviderContainer(overrides: overrides());
    addTearDown(c.dispose);
    c.listen(unreadNotificationCountProvider, (_, _) {});
    await pumpEventQueue();
    return c;
  }

  List<String> ids(ProviderContainer c) => [
    for (final n in c.read(visibleNotificationsProvider('u1')).notifications)
      n.id,
  ];
  int unread(ProviderContainer c) => c.read(unreadNotificationCountProvider);

  test('hidden here and out of the count; the other device\'s row and other '
      'kinds stay', () async {
    repo.pages[null] = Ok([
      _row('n-mine', signIn: 'mine'),
      _row('n-other', signIn: 'other', minutes: 2),
      _row('pw', kind: 'security.password_changed', signIn: 'mine', minutes: 3),
      _row('game', kind: 'game.updated', minutes: 4),
    ]);
    repo.count = const Ok(4);
    final c = await build();
    expect(ids(c), ['n-other', 'pw', 'game']);
    expect(unread(c), 3);
    expect(c.read(hiddenUnreadCountProvider), 1);
  });

  test('a read own row is hidden and not subtracted', () async {
    repo.pages[null] = Ok([
      _row('n-mine', signIn: 'mine', read: true),
      _row('game', kind: 'game.updated', minutes: 4),
    ]);
    repo.count = const Ok(1);
    final c = await build();
    expect(ids(c), ['game']);
    expect(unread(c), 1);
  });

  test('the count never goes below zero', () {
    final s = visibleNotifications(
      NotificationsState(notifications: [_row('n-mine', signIn: 'mine')]),
      own: OwnSignIns.of(_ledger, null),
    );
    expect(s.unreadCount, 0);
  });

  test('an earlier session of this installation is this device too', () {
    final own = OwnSignIns.of([
      _signIn('now', current: true),
      _signIn('before', installation: 'inst-1'),
      _signIn('elsewhere', installation: 'inst-2'),
      _signIn('unbound'),
    ], 'inst-1')!;
    expect(own.signInIds, {'now', 'before'});
    // No installation id: only the current session.
    expect(OwnSignIns.of(_ledger, null)!.signInIds, {'mine'});
    // The current session is not in the ledger: unknown, so nothing is hidden.
    expect(OwnSignIns.of([_signIn('other')], 'inst-1'), isNull);
  });

  test(
    'until the lookup answers only new-sign-in rows are held back',
    () async {
      security.loadGate = Completer<void>();
      repo.pages[null] = Ok([
        _row('n-mine', signIn: 'mine'),
        _row('n-other', signIn: 'other', minutes: 2),
        _row('game', kind: 'game.updated', minutes: 3),
      ]);
      repo.count = const Ok(3);
      final c = await build();
      expect(ids(c), ['game']);
      expect(unread(c), 1);
      security.loadGate!.complete();
      await pumpEventQueue();
      expect(ids(c), ['n-other', 'game']);
      expect(unread(c), 2);
    },
  );

  test('a failed lookup shows the row; the next inbox load asks again and '
      'does not hold it back meanwhile', () async {
    security.loadFail = _failure;
    repo.pages[null] = Ok([_row('n-mine', signIn: 'mine')]);
    repo.count = const Ok(1);
    final c = await build();
    // The page may land after the first failure, which asks once more.
    expect(ids(c), ['n-mine']);
    expect(unread(c), 1);

    final gate = security.loadGate = Completer<void>();
    security.loadFail = null;
    await c.read(notificationsControllerProvider('u1').notifier).refresh();
    await pumpEventQueue();
    expect(ids(c), ['n-mine']);
    gate.complete();
    await pumpEventQueue();
    expect(ids(c), isEmpty);
    expect(unread(c), 0);
  });

  test(
    'an unread own row on a page not loaded yet leaves the count, once',
    () async {
      final first = [
        for (var i = 0; i < 20; i++)
          _row('g$i', kind: 'game.updated', minutes: i + 1),
      ];
      repo.pages[null] = Ok(first);
      repo.pages[first.last.createdAt] = Ok([
        _row('n-mine', signIn: 'mine', minutes: 50),
      ]);
      repo.count = const Ok(21);
      repo.unreadIds.add('n-mine');
      final c = await build();
      expect(repo.unreadIdCalls.last, {'n-mine'});
      expect(unread(c), 20);
      await c.read(notificationsControllerProvider('u1').notifier).loadMore();
      await pumpEventQueue();
      expect(ids(c), hasLength(20));
      expect(unread(c), 20);
    },
  );

  test('Realtime inserts and Mark all read', () async {
    repo.pages[null] = Ok([_row('game', kind: 'game.updated', minutes: 9)]);
    repo.count = const Ok(1);
    final c = await build();
    // Nothing here can be a sign-in alert: the ledger is not read.
    expect(security.calls, isEmpty);

    repo.count = const Ok(2);
    realtime.onInsert!(_row('n-mine', signIn: 'mine'));
    await pumpEventQueue();
    expect(ids(c), ['game']);
    expect(unread(c), 1);

    repo.count = const Ok(3);
    realtime.onInsert!(_row('n-other', signIn: 'other'));
    await pumpEventQueue();
    expect(ids(c), containsAll(['n-other', 'game']));
    expect(unread(c), 2);

    repo.count = const Ok(0);
    await c.read(notificationsControllerProvider('u1').notifier).markAllRead();
    await pumpEventQueue();
    expect(repo.markAllCalls, 1);
    expect(unread(c), 0);
  });

  test('a new sign-in on the same account is looked up again, and its row is '
      'held back until then', () async {
    repo.pages[null] = Ok([_row('n-new', signIn: 'new')]);
    repo.count = const Ok(1);
    final c = await build();
    expect(ids(c), ['n-new']);
    account.set(null);
    await pumpEventQueue();
    security.rows = [_signIn('new', current: true)];
    security.loadGate = Completer<void>();
    account.set('u1');
    await pumpEventQueue();
    expect(ids(c), isEmpty);
    security.loadGate!.complete();
    await pumpEventQueue();
    expect(ids(c), isEmpty);
    expect(unread(c), 0);
  });

  group('the Center', () {
    setUpAll(() async {
      await initHomeTestSupabase();
      await Supabase.instance.client.auth.recoverSession(_session('u1'));
    });

    Future<AppLocalizations> pump(WidgetTester tester) async {
      tester.view.physicalSize = const Size(393, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...overrides(),
            activityLogControllerProvider.overrideWith((ref) => _Activity()),
            onlineConnectivity(),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: DabblerDesignSystemTheme.withTokens(renderThemeBase()),
            builder: (_, child) => DabblerToastProvider(child: child!),
            home: const NotificationsScreenV2(),
          ),
        ),
      );
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      return lookupAppLocalizations(const Locale('en'));
    }

    testWidgets('the own row alone gives the normal empty state', (
      tester,
    ) async {
      repo.pages[null] = Ok([_row('n-mine', signIn: 'mine')]);
      repo.count = const Ok(1);
      final l = await pump(tester);
      expect(find.byType(NotifEmptyState), findsOneWidget);
      expect(find.byType(NotificationRow), findsNothing);
      expect(find.byType(NotifSectionHeader), findsNothing);
      // Nothing unread here: Mark all read is off.
      await tester.tap(find.text(l.notif_mark_all_read));
      await tester.pump();
      expect(repo.markAllCalls, 0);
    });

    testWidgets('no header is left for a day that held only the own row; the '
        'other device\'s row keeps its answers', (tester) async {
      repo.pages[null] = Ok([
        _row('n-mine', signIn: 'mine', minutes: 0),
        _row('n-other', signIn: 'other', minutes: 60 * 24 * 3),
      ]);
      repo.count = const Ok(2);
      final l = await pump(tester);
      expect(find.byType(NotifSectionHeader), findsOneWidget);
      expect(find.text(l.notif_section_today), findsNothing);
      expect(find.byType(NotificationRow), findsOneWidget);
      final labels = tester
          .widget<DabblerNotificationCard>(find.byType(DabblerNotificationCard))
          .actions
          .map((a) => a.label);
      expect(labels, [l.notif_action_this_was_me, l.notif_action_not_me]);
    });

    testWidgets('a first page of hidden rows only: the next page loads', (
      tester,
    ) async {
      final hidden = [
        for (var i = 0; i < 20; i++)
          _row('own$i', signIn: 'mine', minutes: i + 1),
      ];
      repo.pages[null] = Ok(hidden);
      repo.pages[hidden.last.createdAt] = Ok([
        _row('game', kind: 'game.updated', minutes: 60),
      ]);
      repo.count = const Ok(21);
      await pump(tester);
      expect(repo.pageCalls, [null, hidden.last.createdAt]);
      expect(find.byType(NotificationRow), findsOneWidget);
    });
  });
}
