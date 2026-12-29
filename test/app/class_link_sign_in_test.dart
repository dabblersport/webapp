// A shared class or course link opened signed out is kept through sign-in by
// the REAL router redirect; every other class page is not.
import 'package:dabbler/app/app_router.dart';
import 'package:dabbler/features/auth_onboarding/presentation/providers/auth_providers.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../features/home/home_test_harness.dart';

const _id = '3f1c2a9e-8b7d-4c6e-9a5f-0d1e2b3c4d5e';

final _signedIn = StateProvider<bool>((ref) => false);

class _Auth extends StateNotifier<SimpleAuthState>
    implements SimpleAuthNotifier {
  _Auth() : super(const SimpleAuthState());
  @override
  dynamic noSuchMethod(Invocation i) => null;
}

/// The real router's delegate, drawing only the location: the routing is what
/// is under test.
class _Pages extends RouterDelegate<RouteMatchList> with ChangeNotifier {
  _Pages() {
    _real.addListener(notifyListeners);
  }
  final GoRouterDelegate _real = AppRouter.router.routerDelegate;
  @override
  void dispose() {
    _real.removeListener(notifyListeners);
    super.dispose();
  }

  @override
  RouteMatchList get currentConfiguration => _real.currentConfiguration;
  @override
  Future<void> setNewRoutePath(RouteMatchList configuration) =>
      _real.setNewRoutePath(configuration);
  @override
  Future<bool> popRoute() async => false;
  @override
  Widget build(BuildContext context) => const SizedBox();
}

String get _at => AppRouter.router.routerDelegate.currentConfiguration.uri.path;

void main() {
  setUpAll(() async {
    await initHomeTestSupabase();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dev.fluttercommunity.plus/connectivity_status'),
          (_) async => null,
        );
  });

  setUp(
    () => routerRefreshNotifier
      ..clearPostLoginWelcome(notify: false)
      ..consumePendingDeepLink(),
  );

  Future<ProviderContainer> open(WidgetTester tester, String link) async {
    final c = ProviderContainer(
      overrides: [
        simpleAuthProvider.overrideWith((ref) => _Auth()),
        isAuthenticatedProvider.overrideWith((ref) => ref.watch(_signedIn)),
      ],
    );
    addTearDown(c.dispose);
    final pages = _Pages();
    addTearDown(pages.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: c,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Router(
            routeInformationProvider: AppRouter.router.routeInformationProvider,
            routeInformationParser: AppRouter.router.routeInformationParser,
            routerDelegate: pages,
          ),
        ),
      ),
    );
    // The shared router starts where the last test left it.
    await tester.pumpAndSettle();
    routerRefreshNotifier.consumePendingDeepLink();
    AppRouter.router.go(link);
    await tester.pumpAndSettle();
    return c;
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 20));
  }

  for (final path in ['/classes/$_id', '/courses/$_id']) {
    testWidgets('$path opened signed out opens after sign-in', (tester) async {
      final c = await open(tester, path);
      expect(_at, RoutePaths.landing);
      expect(routerRefreshNotifier.pendingDeepLink, path);

      c.read(_signedIn.notifier).state = true;
      AppRouter.router.go(RoutePaths.home);
      await tester.pumpAndSettle();
      expect(_at, path);
      expect(routerRefreshNotifier.hasPendingDeepLink, isFalse);
      await close(tester);
    });
  }

  for (final path in [
    '/classes/not-a-uuid',
    '/courses/not-a-uuid',
    '/classes/$_id/manage',
    '/classes/$_id/edit',
    '/courses/$_id/manage',
    '/courses/$_id/edit',
    RoutePaths.classHistory,
    RoutePaths.createClass,
    RoutePaths.myClasses,
  ]) {
    testWidgets('$path opened signed out is not kept', (tester) async {
      await open(tester, path);
      expect(_at, RoutePaths.landing);
      expect(routerRefreshNotifier.hasPendingDeepLink, isFalse);
      await close(tester);
    });
  }
}
