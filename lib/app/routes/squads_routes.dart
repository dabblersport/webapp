// KAN-1065: Squads routes. Static paths are declared before `/squads/:squadId`
// so `create` and `invites` never resolve as a squad id.

import 'package:dabbler/app/app_router.dart';
import 'package:dabbler/core/config/feature_flags.dart';
import 'package:dabbler/features/squads/presentation/screens/create_squad_screen.dart';
import 'package:dabbler/features/squads/presentation/screens/my_squads_screen.dart';
import 'package:dabbler/features/squads/presentation/screens/squad_detail_screen.dart';
import 'package:dabbler/features/squads/presentation/screens/squad_invite_screen.dart';
import 'package:dabbler/features/squads/presentation/screens/squad_invites_screen.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler/utils/transitions/page_transitions.dart';
import 'package:flutter/widgets.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart'
    show DabblerPageType;
import 'package:go_router/go_router.dart';

String? _gate(BuildContext context, GoRouterState state) =>
    FeatureFlags.enableSquads ? null : RoutePaths.home;

Page<void> _page(GoRouterState state, DabblerPageType pageType, Widget child) =>
    SharedAxisTransitionPage(
      key: state.pageKey,
      pageType: pageType,
      child: child,
      type: SharedAxisType.horizontal,
    );

/// Every Squads route, in declaration order.
List<RouteBase> get squadsRoutes => [
  GoRoute(
    parentNavigatorKey: rootNavigatorKey,
    path: RoutePaths.squads,
    name: RouteNames.squads,
    redirect: _gate,
    pageBuilder: (context, state) =>
        _page(state, DabblerPageType.cards, const MySquadsScreen()),
  ),
  GoRoute(
    parentNavigatorKey: rootNavigatorKey,
    path: RoutePaths.squadCreate,
    name: RouteNames.squadCreate,
    redirect: _gate,
    pageBuilder: (context, state) =>
        _page(state, DabblerPageType.form, const CreateSquadScreen()),
  ),
  GoRoute(
    parentNavigatorKey: rootNavigatorKey,
    path: RoutePaths.squadInvites,
    name: RouteNames.squadInvites,
    redirect: _gate,
    pageBuilder: (context, state) =>
        _page(state, DabblerPageType.cards, const SquadInvitesScreen()),
  ),
  GoRoute(
    parentNavigatorKey: rootNavigatorKey,
    path: '${RoutePaths.squads}/:squadId',
    name: RouteNames.squadDetail,
    redirect: _gate,
    pageBuilder: (context, state) => _page(
      state,
      DabblerPageType.details,
      SquadDetailScreen(squadId: state.pathParameters['squadId'] ?? ''),
    ),
  ),
  GoRoute(
    parentNavigatorKey: rootNavigatorKey,
    path: '${RoutePaths.squads}/:squadId/invite',
    name: RouteNames.squadInvite,
    redirect: _gate,
    pageBuilder: (context, state) => _page(
      state,
      DabblerPageType.details,
      SquadInviteScreen(squadId: state.pathParameters['squadId'] ?? ''),
    ),
  ),
];
