import 'package:dabbler/core/navigation/browser_back.dart';
import 'package:dabbler/core/navigation/list_detail_section.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart'
    show DabblerWindowSize;
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// [router] with the browser's address showing the open conversation, setting
/// or Notifications on a medium or wide window (Web layout 4).
///
/// go_router leaves the address at the page a pushed page stands on. On a phone
/// it stays that way. Off a phone a reload or a copied link has to bring back
/// what is open beside the list. Only the address changes: the browser's Back
/// and Forward restore the pages from the state that goes with it.
RouterConfig<RouteMatchList> withSectionAddress(GoRouter router) {
  final parser = SectionAddressParser(router.routeInformationParser);
  holdBrowserBack(
    router,
    () => parser.restoreRouteInformation(
      router.routerDelegate.currentConfiguration,
    ),
  );
  return RouterConfig<RouteMatchList>(
    routeInformationProvider: router.routeInformationProvider,
    routeInformationParser: parser,
    routerDelegate: router.routerDelegate,
    backButtonDispatcher: router.backButtonDispatcher,
  );
}

/// Puts the page on screen in the browser's history now, before a tab of the
/// navigation replaces it (KAN-1136).
///
/// Flutter tells the browser the address once a frame, after it is drawn. Tabs
/// tapped faster than the frames left only the last one in the history, and the
/// browser's Back skipped the others. An address the browser has already is not
/// told twice.
void recordAddress(GoRouter router) {
  final info = SectionAddressParser(
    router.routeInformationParser,
  ).restoreRouteInformation(router.routerDelegate.currentConfiguration);
  if (info == null) return;
  router.routeInformationProvider.routerReportsNewRouteInformation(info);
}

/// See [withSectionAddress].
class SectionAddressParser extends RouteInformationParser<RouteMatchList> {
  SectionAddressParser(this._inner, {bool Function()? isPhone})
    : _isPhone = isPhone ?? _windowIsPhone;

  final RouteInformationParser<RouteMatchList> _inner;
  final bool Function() _isPhone;

  static bool _windowIsPhone() {
    final view = WidgetsBinding.instance.platformDispatcher.implicitView;
    return view == null ||
        DabblerWindowSize.fromSize(
          view.physicalSize / view.devicePixelRatio,
        ).isPhone;
  }

  @override
  Future<RouteMatchList> parseRouteInformationWithDependencies(
    RouteInformation routeInformation,
    BuildContext context,
  ) => _inner.parseRouteInformationWithDependencies(routeInformation, context);

  @override
  Future<RouteMatchList> parseRouteInformation(RouteInformation info) =>
      _inner.parseRouteInformation(info);

  @override
  RouteInformation? restoreRouteInformation(RouteMatchList configuration) {
    final info = _inner.restoreRouteInformation(configuration);
    if (info == null || _isPhone()) return info;
    final Uri? open = configuration.matches.reversed
        .whereType<ImperativeRouteMatch>()
        .map((m) => m.matches.uri)
        .where(_isSection)
        .firstOrNull;
    return open == null ? info : RouteInformation(uri: open, state: info.state);
  }

  static bool _isSection(Uri uri) =>
      isMessagesPath(uri.path) ||
      isSettingsPath(uri.path) ||
      uri.path == RoutePaths.notifications;
}
