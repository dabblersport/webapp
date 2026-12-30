// Classes and courses (KAN-1086/1087) — the detail, manage, create and My
// classes routes. The list is a shell branch in home_shell_route.dart. The
// backend's notifications route to /classes/<id> and /courses/<id>.

import 'package:dabbler_design_system/dabbler_design_system.dart'
    show DabblerPageLayout, DabblerPageType;
import 'package:dabbler/app/app_router.dart';
import 'package:dabbler/core/navigation/back_or_tab.dart';
import 'package:dabbler/features/classes/presentation/screens/class_composer_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/class_detail_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/class_edit_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/class_history_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/class_manage_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/course_detail_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/my_classes_screen.dart';
import 'package:dabbler/features/classes/presentation/widgets/classes_theme.dart';
import 'package:dabbler/features/explore/domain/history_record.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler/utils/transitions/page_transitions.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

Page<void> _page(GoRouterState state, DabblerPageType pageType, Widget child) =>
    SharedAxisTransitionPage(
      key: state.pageKey,
      pageType: pageType,
      child: ClassesThemed(child: BackOrTabScope(child: child)),
      type: SharedAxisType.horizontal,
    );

// /classes/history — the viewer's classes (KAN-1116); `?filter=` opens it on a
// box (KAN-1119, HistoryFilter's names). Declared before /classes/:classId,
// which would otherwise take "history" for an id.
RouteBase get classHistoryRoute => GoRoute(
  path: RoutePaths.classHistory,
  name: RouteNames.classHistory,
  parentNavigatorKey: rootNavigatorKey,
  pageBuilder: (context, state) => _page(
    state,
    DabblerPageType.cards,
    ClassHistoryScreen(
      filter: HistoryFilter.parse(state.uri.queryParameters['filter']),
    ),
  ),
);

// /classes/:classId — class detail (root-level, no bottom bar). Manage and
// edit are its children so that `context.go` keeps the detail below them and
// the browser URL shows /classes/:classId/manage or /edit (a reload lands
// back on them).
RouteBase get classDetailRoute => GoRoute(
  path: '/classes/:classId',
  name: RouteNames.classDetail,
  parentNavigatorKey: rootNavigatorKey,
  pageBuilder: (context, state) => _page(
    state,
    DabblerPageType.details,
    ClassDetailScreen(classId: state.pathParameters['classId']!),
  ),
  routes: [_classManageRoute, _classEditRoute],
);

// /classes/:classId/manage — the partner's roster, waitlist and cancel.
GoRoute get _classManageRoute => GoRoute(
  path: 'manage',
  name: RouteNames.classManage,
  parentNavigatorKey: rootNavigatorKey,
  pageBuilder: (context, state) => _page(
    state,
    DabblerPageType.details,
    ClassManageScreen(classId: state.pathParameters['classId']!),
  ),
);

// /classes/:classId/edit — the partner edits a published class.
GoRoute get _classEditRoute => GoRoute(
  path: 'edit',
  name: RouteNames.classEdit,
  parentNavigatorKey: rootNavigatorKey,
  pageBuilder: (context, state) => _page(
    state,
    DabblerPageType.form,
    DabblerPageLayout.bare(
      type: DabblerPageType.form,
      child: ClassEditScreen.ofClass(classId: state.pathParameters['classId']!),
    ),
  ),
);

// /courses/:courseId/edit — the partner edits a published course.
GoRoute get _courseEditRoute => GoRoute(
  path: 'edit',
  name: RouteNames.courseEdit,
  parentNavigatorKey: rootNavigatorKey,
  pageBuilder: (context, state) => _page(
    state,
    DabblerPageType.form,
    DabblerPageLayout.bare(
      type: DabblerPageType.form,
      child: ClassEditScreen.ofCourse(
        courseId: state.pathParameters['courseId']!,
      ),
    ),
  ),
);

// /courses/:courseId — course detail.
RouteBase get courseDetailRoute => GoRoute(
  path: '/courses/:courseId',
  name: RouteNames.courseDetail,
  parentNavigatorKey: rootNavigatorKey,
  pageBuilder: (context, state) => _page(
    state,
    DabblerPageType.details,
    CourseDetailScreen(courseId: state.pathParameters['courseId']!),
  ),
  routes: [_courseManageRoute, _courseEditRoute],
);

// /courses/:courseId/manage — per-session rosters and cancel.
GoRoute get _courseManageRoute => GoRoute(
  path: 'manage',
  name: RouteNames.courseManage,
  parentNavigatorKey: rootNavigatorKey,
  pageBuilder: (context, state) => _page(
    state,
    DabblerPageType.details,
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
    pageType: DabblerPageType.form,
    child: DabblerPageLayout.bare(
      type: DabblerPageType.form,
      child: const ClassComposerScreen(),
    ),
    type: SharedAxisType.vertical,
  ),
);

// /my-classes — My classes: kept for old links, nothing in the app opens it
// since the Classes page got its Upcoming row and history (KAN-1116).
RouteBase get myClassesRoute => GoRoute(
  path: RoutePaths.myClasses,
  name: RouteNames.myClasses,
  parentNavigatorKey: rootNavigatorKey,
  pageBuilder: (context, state) =>
      _page(state, DabblerPageType.cards, const MyClassesScreen()),
);
