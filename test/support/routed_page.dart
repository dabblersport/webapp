/// The app's real routes, one page at a time.
library;

import 'package:dabbler/app/app_router.dart';
import 'package:dabbler/data/models/feed/feed_item.dart';
import 'package:dabbler/features/admin/presentation/screens/moderation_queue_screen.dart'
    show isAdminProvider;
import 'package:dabbler/features/auth_onboarding/domain/usecases/register_usecase.dart';
import 'package:dabbler/features/auth_onboarding/presentation/controllers/register_controller.dart';
import 'package:dabbler/features/auth_onboarding/presentation/providers/auth_providers.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../features/messaging/support/fake_backend.dart';
import '../features/web_layout_4/app_support.dart' show initApp, wide;
import 'connectivity_overrides.dart';

/// Call from `setUpAll`.
Future<void> initRoutedPages() async {
  await initApp();
  // The device says no to its location.
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('flutter.baseflow.com/geolocator'),
        (call) async => call.method.startsWith('is') ? false : 0,
      );
}

/// What some pages need to open: the rest of the address, and the `extra`.
/// Add an entry when a new page can't open without one.
const String _id = '11111111-1111-4111-8111-111111111111';
final Map<String, ({String query, Object? extra})> _opensWith = {
  '/otp_verification': (query: '', extra: {'identifier': 'sam@example.com'}),
  '/profile/sport': (
    query: '?profileId=$_id&userId=$_id&sportId=$_id&sportKey=padel',
    extra: null,
  ),
  '/news/:newsId': (
    query: '',
    extra: FeedNewsItem(
      newsId: _id,
      id: _id,
      title: const {'en': 'A new court opens'},
      body: const {'en': 'It opens on Monday.'},
      likeCount: 0,
      commentCount: 0,
      viewCount: 0,
      tags: const [],
      isPinned: false,
      priorityScore: 0,
      createdAt: DateTime(2026),
    ),
  ),
};

/// Whether the page at [path] is handed something by the page before it.
bool opensWithExtra(String path) => _opensWith[path]?.extra != null;

class _NoRegister extends Fake implements RegisterUseCase {}

typedef RoutedPage = ({String path, GoRoute route});

/// Every route of [routes] that draws a page, with its full path.
List<RoutedPage> routedPages(List<RouteBase> routes, [String parent = '']) {
  final found = <RoutedPage>[];
  for (final r in routes) {
    if (r is GoRoute) {
      final path = r.path.startsWith('/') ? r.path : '$parent/${r.path}';
      if (r.pageBuilder != null || r.builder != null) {
        found.add((path: path, route: r));
      }
      found.addAll(routedPages(r.routes, path));
    } else if (r is StatefulShellRoute) {
      for (final b in r.branches) {
        found.addAll(routedPages(b.routes, parent));
      }
    } else {
      found.addAll(routedPages(r.routes, parent));
    }
  }
  return found;
}

/// The route at [path] in the app's own table.
RoutedPage routedPageAt(String path) => routedPages(
  AppRouter.router.configuration.routes,
).singleWhere((r) => r.path == path);

/// An open page: its router, and what the route returned.
class OpenPage {
  late final GoRouter router;
  Page<dynamic>? page;
}

/// Opens the page at [r] alone: no redirects, so a page behind sign-in, a flag
/// or an admin check opens too. With [elsewhere] every other address opens an
/// empty page, for a test that leaves this one. With [withExtra] off the page is
/// not handed its extra, as when its address is opened or reloaded, and the
/// route's own redirect runs.
Future<OpenPage> openRoutedPage(
  WidgetTester tester,
  RoutedPage r, {
  Size size = wide,
  Locale locale = const Locale('en'),
  Brightness brightness = Brightness.light,
  bool signedIn = true,
  bool elsewhere = false,
  bool withExtra = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final needs = _opensWith[r.path];
  final open = OpenPage();
  open.router = GoRouter(
    initialLocation:
        r.path.replaceAll(RegExp(r':\w+'), _id) + (needs?.query ?? ''),
    initialExtra: withExtra ? needs?.extra : null,
    errorBuilder: elsewhere ? (_, __) => const SizedBox() : null,
    routes: [
      GoRoute(
        path: r.path,
        redirect: withExtra ? null : r.route.redirect,
        pageBuilder: (c, s) => open.page = r.route.pageBuilder!(c, s),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        isAuthenticatedProvider.overrideWithValue(signedIn),
        isAdminProvider.overrideWith((ref) async => true),
        registerControllerProvider.overrideWith(
          (ref) => RegisterController(_NoRegister()),
        ),
        onlineConnectivity(),
        fakeMessagingBackend,
      ],
      child: MaterialApp.router(
        routerConfig: open.router,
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
        builder: (_, child) => DabblerToastProvider(child: child!),
      ),
    ),
  );

  return open;
}
