// KAN-1101: `/social-messages` is an old address. It showed "Messages Coming
// Soon"; it now lands on the Messages list.
import 'package:dabbler/app/app_router.dart';
import 'package:dabbler/app/routes/placeholder_screen.dart';
import 'package:dabbler/app/routes/platform_routes.dart';
import 'package:dabbler/features/messaging/presentation/messages_list_route.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('/social-messages redirects to the Messages list', (
    tester,
  ) async {
    final GoRouter router = GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: RoutePaths.socialMessages,
      routes: <RouteBase>[
        socialMessagesRoute,
        GoRoute(
          path: messagesListRoutePath,
          builder: (_, _) => const Text('list'),
        ),
        GoRoute(path: RoutePaths.home, builder: (_, _) => const Text('home')),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('list'), findsOneWidget);
    expect(find.byType(PlaceholderScreen), findsNothing);
  });
}
