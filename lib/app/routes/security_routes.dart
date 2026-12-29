// KAN-1003 (W2-F6): /security/review/:kind — the review of one security
// notice (?id= the ledger row of a new sign-in, ?at= when a password or
// email change happened); /security/sign-ins — the sign-in list. Root-level,
// no shell; registered only while FeatureFlags.securityScreens.

import 'package:dabbler/features/profile/presentation/settings_section.dart';
import 'package:dabbler/app/app_router.dart';
import 'package:dabbler/core/utils/instant.dart';
import 'package:dabbler/features/security/domain/security_sign_in.dart';
import 'package:dabbler/features/security/presentation/security_review_screen.dart';
import 'package:dabbler/features/security/presentation/sign_ins_screen.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:go_router/go_router.dart';

RouteBase get securityReviewRoute => GoRoute(
  path: '/security/review/:kind',
  name: RouteNames.securityReview,
  parentNavigatorKey: rootNavigatorKey,
  pageBuilder: (context, state) => settingsSectionPage(
    state,
    SecurityReviewScreen(
      kind:
          SecurityNoticeKind.parse(state.pathParameters['kind']) ??
          SecurityNoticeKind.newSignIn,
      signInId: state.uri.queryParameters['id'],
      changedAt: parseInstantLocal(state.uri.queryParameters['at']),
    ),
    true,
  ),
);

RouteBase get securitySignInsRoute => GoRoute(
  path: RoutePaths.securitySignIns,
  name: RouteNames.securitySignIns,
  parentNavigatorKey: rootNavigatorKey,
  pageBuilder: (context, state) =>
      settingsSectionPage(state, const SignInsScreen()),
);
