/// The app on its real router, signed in, with a fake server that records
/// every request (Web layout 4, KAN-1131).
library;

import 'dart:convert';

import 'package:dabbler/app/app_router.dart';
import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/core/navigation/section_address.dart';
import 'package:dabbler/features/auth_onboarding/presentation/providers/auth_providers.dart';
import 'package:dabbler/features/messaging/data/fake_messaging_repository.dart';
import 'package:dabbler/features/messaging/domain/models/my_conversation.dart';
import 'package:dabbler/features/messaging/presentation/providers/messaging_providers.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/connectivity_overrides.dart';
import '../messaging/support/fake_backend.dart';
import '../profile/settings_test_overrides.dart' show signInFakeUser;

const Size phone = Size(390, 844);
const Size medium = Size(768, 1024);
const Size laptop = Size(1024, 768);
const Size wide = Size(1440, 900);

const Key appShot = Key('app-shot');

/// Every request made, as `METHOD path?query`.
final List<String> requests = <String>[];

/// The server's own answer to a request, for a test that needs rows; null
/// leaves it to [_serve]. Set it back to null when the test is done.
Future<Object?> Function(http.Request r)? answer;

Future<http.Response> _serve(http.Request r) async {
  http.Response json(Object? body) => http.Response(
    jsonEncode(body),
    200,
    headers: {'content-type': 'application/json'},
    request: r,
  );
  final path = r.url.path;
  requests.add(
    '${r.method} $path?${r.url.query}'
    '${path.contains('/rpc/') ? ' ${r.body}' : ''}',
  );
  final own = await answer?.call(r);
  if (own != null) return json(own);
  if (path.endsWith('/auth/v1/user')) {
    return json({
      'id': 'u1',
      'aud': 'authenticated',
      'email': 'sam@example.com',
      'app_metadata': <String, Object?>{},
      'user_metadata': <String, Object?>{},
      'created_at': '2026-01-01T00:00:00Z',
    });
  }
  if (path.endsWith('/rest/v1/${SupabaseConfig.usersTable}')) {
    final row = {
      'id': 'p1',
      'user_id': 'u1',
      'onboard': true,
      'is_active': true,
      'display_name': 'Sam Saved',
      'username': 'sam',
      'persona_type': 'contributor',
      'profile_type': 'personal',
      'created_at': '2026-01-01T00:00:00Z',
      'updated_at': '2026-01-01T00:00:00Z',
    };
    final one = r.headers['accept']?.contains('vnd.pgrst.object') ?? false;
    return json(one ? row : [row]);
  }
  return json(<Object>[]);
}

Future<void> initApp() async {
  SharedPreferences.setMockInitialValues({});
  PackageInfoMock.set();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('dev.fluttercommunity.plus/connectivity_status'),
        (_) async => null,
      );
  // Supabase listens for links as it starts; with no plugin here, that failed
  // the first test when the machine was busy.
  for (final channel in const ['messages', 'events']) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          MethodChannel('com.llfbandit.app_links/$channel'),
          (_) async => null,
        );
  }
  await Supabase.initialize(
    url: 'https://test.supabase.co',
    anonKey: 'test-anon-key',
    httpClient: MockClient(_serve),
    authOptions: const FlutterAuthClientOptions(
      localStorage: EmptyLocalStorage(),
      autoRefreshToken: false,
      // The deep-link plugin is not there in a test, and its error lands in
      // whichever test is running by then.
      detectSessionInUri: false,
    ),
  );
  await signInFakeUser();
}

/// The build's version, asked by Settings.
abstract final class PackageInfoMock {
  static void set() => TestDefaultBinaryMessengerBinding
      .instance
      .defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('dev.fluttercommunity.plus/package_info'),
        (_) async => <String, Object?>{
          'appName': 'Dabbler',
          'packageName': 'app.dabbler.pro',
          'version': '1.8.0',
          'buildNumber': '1',
        },
      );
}

class _Auth extends StateNotifier<SimpleAuthState>
    implements SimpleAuthNotifier {
  _Auth() : super(const SimpleAuthState(isAuthenticated: true));
  @override
  Future<void> refreshAuthState() async {}
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

/// Counts what the chats ask for and what they mark as read.
class ChatRepo extends FakeMessagingRepository {
  ChatRepo() : super(currentUserId: 'u1') {
    for (var i = 0; i < 20; i++) {
      seedGameConversation('d$i', messageCount: 30);
    }
    seedMyConversations(<MyConversation>[
      for (var i = 0; i < 20; i++)
        MyConversation(
          conversationId: 'conv-d$i',
          kind: MyConversationKind.dm,
          state: MyConversationState.send,
          counterpartUserId: 'member-1',
          counterpartName: 'Person $i',
          muted: i == 2,
          lastActivityAt: DateTime.now().subtract(Duration(hours: i)),
        ),
    ]);
  }
}

GoRouter get router => AppRouter.router;
RouterConfig<RouteMatchList> _config = withSectionAddress(router);

/// The address the browser shows.
String get address => _config.routeInformationParser!
    .restoreRouteInformation(router.routerDelegate.currentConfiguration)!
    .uri
    .toString();

int get pages => router.routerDelegate.currentConfiguration.matches.length;

Future<void> settle(WidgetTester tester, [int turns = 10]) async {
  for (var i = 0; i < turns; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 2)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> resize(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  await settle(tester);
}

/// Opens [at] as a direct link, or pushed over [below].
Future<void> openApp(
  WidgetTester tester, {
  required Size size,
  required String at,
  String? below,
  ChatRepo? chats,
  Locale locale = const Locale('en'),
  Brightness brightness = Brightness.light,
  List<Override> overrides = const <Override>[],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  routerRefreshNotifier.clearPostLoginWelcome(notify: false);
  router.go(below ?? at);
  await tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        simpleAuthProvider.overrideWith((ref) => _Auth()),
        isAuthenticatedProvider.overrideWithValue(true),
        onlineConnectivity(),
        fakeMessagingBackend,
        if (chats != null)
          fakeMessagingRepositoryProvider.overrideWithValue(chats),
        ...overrides,
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        routerConfig: _config,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: DabblerDesignSystemTheme.withFonts(
          DabblerDesignSystemTheme.withTokens(
            brightness == Brightness.dark
                ? ThemeData.dark()
                : ThemeData.light(),
          ),
          locale: locale,
        ),
        builder: (context, child) => DabblerToastProvider(
          child: RepaintBoundary(key: appShot, child: child),
        ),
      ),
    ),
  );
  await settle(tester);
  if (below != null) {
    router.push(at);
    await settle(tester);
  }
}

/// Unmounts the app and lets its timers run out. The router is the app's one:
/// it is left on a page that asks for nothing, which the next test starts on.
Future<void> closeApp(WidgetTester tester) async {
  router.go(RoutePaths.aboutTerms);
  await settle(tester);
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(minutes: 1));
}
