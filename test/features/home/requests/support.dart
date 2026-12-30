import 'package:dabbler/core/cache/cache_providers.dart';
import 'package:dabbler/core/services/active_profile_id_resolver.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../profile/settings_test_overrides.dart' show signInFakeUser;
import '../../web_layout_4/app_support.dart' show PackageInfoMock;
import 'fake_postgrest.dart';

/// The server the app talks to; a test may replace it.
FakePostgrest server = seededServer();

/// Starts Supabase, signed in as `u1`, on [server] (nothing is really called:
/// the address is a closed local port).
Future<void> startOnFakeServer() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});
  PackageInfoMock.set();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  for (final channel in const [
    'dev.fluttercommunity.plus/connectivity_status',
    'com.llfbandit.app_links/messages',
    'com.llfbandit.app_links/events',
  ]) {
    messenger.setMockMethodCallHandler(
      MethodChannel(channel),
      (_) async => null,
    );
  }
  await Supabase.initialize(
    url: 'http://127.0.0.1:9',
    anonKey: 'test-anon-key',
    httpClient: MockClient((r) => server.handle(r)),
    authOptions: const FlutterAuthClientOptions(
      localStorage: EmptyLocalStorage(),
      autoRefreshToken: false,
      detectSessionInUri: false,
    ),
  );
  await signInFakeUser();
}

/// The signed-in account, changed by a test.
class TestAccount extends CacheAccountNotifier {
  TestAccount(super.id) : super.fixed();
  void become(String? id) => state = id;
}

/// A fresh server and a container of the app's own providers.
({ProviderContainer container, TestAccount account}) freshContainer() {
  server = seededServer();
  ActiveProfileIdResolver.instance.clear();
  final account = TestAccount('u1');
  final container = ProviderContainer(
    overrides: [cacheAccountIdProvider.overrideWith((ref) => account)],
  );
  addTearDown(container.dispose);
  return (container: container, account: account);
}

Future<void> turn([int ms = 30]) =>
    Future<void>.delayed(Duration(milliseconds: ms));
