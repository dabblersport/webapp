// Classes and courses (KAN-1086/1087) — the detail, manage, create and My
// classes routes. The list is a shell branch in home_shell_route.dart. The
// backend's notifications route to /classes/<id> and /courses/<id>.

import 'package:dabbler/app/app_router.dart';
import 'package:dabbler/core/navigation/back_or_tab.dart';
import 'package:dabbler/features/classes/presentation/screens/class_composer_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/class_detail_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/class_edit_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/class_manage_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/course_detail_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/my_classes_screen.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler/utils/transitions/page_transitions.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

Page<void> _page(GoRouterState state, Widget child) => SharedAxisTransitionPage(
  key: state.pageKey,
  child: BackOrTabScope(child: child),
  type: SharedAxisType.horizontal,
);

// /classes/:classId — class detail (root-level, no bottom bar)
RouteBase get classDetailRoute => GoRoute(
  path: '/classes/:classId',
  name: RouteNames.classDetail,
  parentNavigatorKey: rootNavigatorKey,
  pageBuilder: (context, state) => _page(
    state,
    ClassDetailScreen(classId: state.pathParameters['classId']!),
  ),
);

// /classes/:classId/manage — the partner's roster, waitlist and cancel.
RouteBase get classManageRoute => GoRoute(
  path: '/classes/:classId/manage',
  name: RouteNames.classManage,
  parentNavigatorKey: rootNavigatorKey,
  pageBuilder: (context, state) => _page(
    state,
    ClassManageScreen(classId: state.pathParameters['classId']!),
  ),
);

// /classes/:classId/edit — the partner edits a published class.
RouteBase get classEditRoute => GoRoute(
  path: '/classes/:classId/edit',
  name: RouteNames.classEdit,
  parentNavigatorKey: rootNavigatorKey,
  pageBuilder: (context, state) => _page(
    state,
    ClassEditScreen.ofClass(classId: state.pathParameters['classId']!),
  ),
);

// /courses/:courseId/edit — the partner edits a published course.
RouteBase get courseEditRoute => GoRoute(
  path: '/courses/:courseId/edit',
  name: RouteNames.courseEdit,
  parentNavigatorKey: rootNavigatorKey,
  pageBuilder: (context, state) => _page(
    state,
    ClassEditScreen.ofCourse(courseId: state.pathParameters['courseId']!),
  ),
);

// /courses/:courseId — course detail.
RouteBase get courseDetailRoute => GoRoute(
  path: '/courses/:courseId',
  name: RouteNames.courseDetail,
  parentNavigatorKey: rootNavigatorKey,
  pageBuilder: (context, state) => _page(
    state,
    CourseDetailScreen(courseId: state.pathParameters['courseId']!),
  ),
);

// /courses/:courseId/manage — per-session rosters and cancel.
RouteBase get courseManageRoute => GoRoute(
  path: '/courses/:courseId/manage',
  name: RouteNames.courseManage,
  parentNavigatorKey: rootNavigatorKey,
  pageBuilder: (context, state) => _page(
    state,
    CourseManageScreen(courseId: state.pathParameters['courseId']!),
  ),
);

// /create-class — the partner's five-step create flow, full screen.
RouteBase get createClassRoute => GoRoute(
  path: RoutePaths.createClass,
  name: RouteNames.createClass,
  parentNavigatorKey: rootNavigatorKey,
  pageBuilder: (context, state) => SharedAxisTransitionPage(
    key: state.pageKey,
    child: const ClassComposerScreen(),
    type: SharedAxisType.vertical,
  ),
);

// /my-classes — Profile › My classes.
RouteBase get myClassesRoute => GoRoute(
  path: RoutePaths.myClasses,
  name: RouteNames.myClasses,
  parentNavigatorKey: rootNavigatorKey,
  pageBuilder: (context, state) => _page(state, const MyClassesScreen()),
);
