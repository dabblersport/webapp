// The list-and-detail pages (Web layout 4, `WEB-LAYOUT.md` §3 type 5): one
// page holds the section's list and its open item. On a phone it is exactly the
// page the address names; on a medium window the list or the item in a column;
// on a wide one the list beside the item.
//
// Off a phone, opening an item from the list changes the address of this same
// page instead of pushing another over it, so the list keeps its scroll and
// loads nothing again. On a phone an item is a page of its own, as before.

import 'package:dabbler/core/navigation/back_or_tab.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Whether [path] is a conversation or the Messages list.
bool isMessagesPath(String path) =>
    path == '/messaging' ||
    path.startsWith('/messaging/') ||
    (path.startsWith('${RoutePaths.meetups}/') && path.endsWith('/chat'));

/// Whether [path] is Settings or one of the pages its menu holds. The legal
/// texts are reading pages and editing the profile is a form, so both stay
/// pages of their own.
bool isSettingsPath(String path) =>
    path == '/settings' ||
    path.startsWith('/settings/') ||
    path.startsWith('/security/') ||
    const <String>{
      '/profile/sports-preferences',
      '/preferences/games',
      '/help/contact',
      '/help/bug-report',
    }.contains(path);

/// The key of a section's page. Every address of the section that the browser
/// can open directly shares one, so moving between them updates the page; a
/// pushed page keeps the key the router gave it.
LocalKey sectionPageKey(GoRouterState state, String root) =>
    state.pageKey.value.startsWith('/')
    ? ValueKey<String>(root)
    : state.pageKey;

typedef _Entry = ({String location, Object? extra});

/// One section page. See the top of this file.
class ListDetailSection extends StatefulWidget {
  const ListDetailSection({
    super.key,
    required this.root,
    required this.location,
    required this.holds,
    required this.list,
    required this.detail,
    required this.emptyDetail,
    this.extra,
    this.tabOnPhoneBack = false,
  });

  /// The path of the list itself.
  final String root;

  /// The address on show, with its query.
  final String location;

  /// What the page was opened with.
  final Object? extra;

  /// Whether a path belongs to this section.
  final bool Function(String path) holds;

  final Widget list;

  /// The open item, keyed by what it shows; null when only the list is open.
  final Widget? detail;

  /// Says that nothing is open, on a wide window.
  final Widget emptyDetail;

  /// Whether system Back on a phone goes to a tab when this is the only page
  /// (see [BackOrTabScope]).
  final bool tabOnPhoneBack;

  @override
  State<ListDetailSection> createState() => ListDetailSectionState();
}

class ListDetailSectionState extends State<ListDetailSection> {
  /// Where each list was last left, for a list drawn again beside an item that
  /// was opened from it.
  static final Map<String, double> _offsets = <String, double>{};

  /// What an item keeps while another one is open, by the item's own key.
  final Map<Object, Object?> memory = <Object, Object?>{};

  /// Pages that answer Back themselves for now (see [SectionBackGuard]).
  final Set<Object> _blockers = <Object>{};

  /// What was on show before, oldest first; only what was opened in place.
  List<_Entry> _trail = const <_Entry>[];

  /// The trail that goes with an address this page asked for.
  ({String location, List<_Entry> trail})? _asked;

  /// The list is built once it has been on show, so an item opened directly on
  /// a phone never loads it.
  bool _listShown = false;

  bool get _atRoot => widget.detail == null;
  _Entry get _here => (location: widget.location, extra: widget.extra);

  /// Where the list starts.
  double get listOffset {
    final matches = GoRouter.maybeOf(
      context,
    )?.routerDelegate.currentConfiguration.matches;
    final listBelow =
        matches != null &&
        matches.length > 1 &&
        matches
            .take(matches.length - 1)
            .any((m) => m.matchedLocation == widget.root);
    return listBelow ? _offsets[widget.root] ?? 0 : 0;
  }

  @override
  void didUpdateWidget(ListDetailSection old) {
    super.didUpdateWidget(old);
    if (old.location == widget.location) return;
    final asked = _asked;
    _asked = null;
    if (asked != null && asked.location == widget.location) {
      _trail = asked.trail;
    } else if (_atRoot) {
      _trail = const <_Entry>[];
    } else if (_trail.isNotEmpty && _trail.last.location == widget.location) {
      // The browser's own Back.
      _trail = _trail.sublist(0, _trail.length - 1);
    } else if (_trail.isEmpty && old.detail == null) {
      // The browser's Forward.
      _trail = <_Entry>[(location: old.location, extra: old.extra)];
    }
  }

  void _show(_Entry entry, List<_Entry> trail) {
    if (entry.location == widget.location) return;
    _asked = (location: entry.location, trail: trail);
    final router = GoRouter.of(context);
    if (router.routerDelegate.currentConfiguration.matches.last
        is ImperativeRouteMatch) {
      router.replace<void>(entry.location, extra: entry.extra);
    } else {
      router.go(entry.location, extra: entry.extra);
    }
  }

  void _open(String location, Object? extra, {required bool fromList}) {
    final trail = !fromList
        ? <_Entry>[..._trail, _here]
        : _atRoot
        ? <_Entry>[_here]
        : _trail.take(1).where((e) => e.location == widget.root).toList();
    _show((location: location, extra: extra), trail);
  }

  /// One step back: to what this page showed before, to the page under it, to
  /// the list, and home from the list.
  void back() {
    final router = GoRouter.of(context);
    if (_trail.isNotEmpty) {
      _show(_trail.last, _trail.sublist(0, _trail.length - 1));
    } else if (router.canPop()) {
      router.pop();
    } else if (!_atRoot) {
      _show((location: widget.root, extra: null), const <_Entry>[]);
    } else {
      router.go(RoutePaths.home);
    }
  }

  /// Leaves the section, from its list.
  void _leave() {
    final router = GoRouter.of(context);
    router.canPop() ? router.pop() : router.go(RoutePaths.home);
  }

  bool _noteOffset(ScrollNotification n) {
    if (n.depth == 0 && n.metrics.axis == Axis.vertical) {
      _offsets[widget.root] = n.metrics.pixels;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final size = DabblerWindowSize.of(context);
    if (!_listShown && _atRoot) _offsets.remove(widget.root);
    _listShown |= size.isWide || _atRoot;
    final canPop = _canPop(context);
    // A page on a phone that opened nothing in place is the plain page.
    final plain = size.isPhone && _trail.isEmpty;

    Widget pane({required bool isList, required Widget child}) => _PaneScope(
      section: this,
      isList: isList,
      location: widget.location,
      wide: size.isWide,
      plain: plain,
      depth: _trail.length,
      child: child,
    );

    return PopScope(
      canPop: plain
          ? canPop || !widget.tabOnPhoneBack
          : _trail.isEmpty && canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || _blockers.isNotEmpty) return;
        if (!plain) return back();
        if (widget.tabOnPhoneBack && !canPop) backOrTab(context);
      },
      child: DabblerPageLayout.listAndDetail(
        bare: true,
        list: pane(
          isList: true,
          child: _listShown
              ? NotificationListener<ScrollNotification>(
                  onNotification: _noteOffset,
                  child: widget.list,
                )
              : const SizedBox.shrink(),
        ),
        detail: _atRoot ? null : pane(isList: false, child: widget.detail!),
        emptyDetail: widget.emptyDetail,
      ),
    );
  }
}

class _PaneScope extends InheritedWidget {
  const _PaneScope({
    required this.section,
    required this.isList,
    required this.location,
    required this.wide,
    required this.plain,
    required this.depth,
    required super.child,
  });

  final ListDetailSectionState section;
  final bool isList;
  final String location;
  final bool wide;
  final bool plain;
  final int depth;

  static _PaneScope? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PaneScope>();

  static _PaneScope? read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_PaneScope>();

  @override
  bool updateShouldNotify(_PaneScope old) =>
      location != old.location ||
      wide != old.wide ||
      plain != old.plain ||
      depth != old.depth;
}

/// Opens [location] in place when the page around [context] is a section off a
/// phone that holds it, else runs [push], which pushes a page.
void openInSection(
  BuildContext context,
  String location, {
  Object? extra,
  VoidCallback? push,
}) {
  final scope = _PaneScope.read(context);
  if (scope == null ||
      DabblerWindowSize.of(context).isPhone ||
      !scope.section.widget.holds(Uri.parse(location).path)) {
    push != null ? push() : context.push(location, extra: extra);
    return;
  }
  scope.section._open(location, extra, fromList: scope.isList);
}

bool _canPop(BuildContext context) {
  final router = GoRouter.maybeOf(context);
  return router == null || canPopInBuild(router);
}

/// What a header's Back does here, or null when it has none: beside the list
/// there is nothing to go back to. [page] is what it does on a page that was
/// pushed over another.
VoidCallback? sectionBack(BuildContext context, VoidCallback? page) {
  final scope = _PaneScope.of(context);
  // On a phone, a page opened by its address has nothing under it: its Back is
  // the section's own, to the list and from there home.
  if (scope == null || scope.plain && _canPop(context)) {
    return page;
  }
  final section = scope.section;
  if (scope.isList) return section._leave;
  final beside = scope.wide;
  final trail = section._trail;
  if (beside && (trail.isEmpty || trail.last.location == section.widget.root)) {
    return null;
  }
  return section.back;
}

/// Closes the page around [context] when it is done (a form that saved);
/// [page] is how it closes on a page of its own.
void closeSectionItem(BuildContext context, VoidCallback page) {
  final scope = _PaneScope.read(context);
  scope == null || scope.plain ? page() : scope.section.back();
}

/// The address of the open item, for the list to mark its row; null when no
/// item stands beside the list.
String? sectionOpenItem(BuildContext context) {
  final scope = _PaneScope.of(context);
  return scope == null || !scope.wide || scope.section._atRoot
      ? null
      : Uri.parse(scope.location).path;
}

/// Where a section's list starts scrolled to; read once, in `initState`.
double sectionListOffset(BuildContext context) {
  final scope = _PaneScope.read(context);
  return scope != null && scope.isList ? scope.section.listOffset : 0;
}

/// What the items of the section around [context] leave for their next visit,
/// for as long as the section is open; null outside one.
Map<Object, Object?>? sectionMemory(BuildContext context) =>
    _PaneScope.read(context)?.section.memory;

/// Keeps the section's own Back out while [blocking]: the page inside, which
/// has steps of its own, answers it.
class SectionBackGuard extends StatefulWidget {
  const SectionBackGuard({
    super.key,
    required this.blocking,
    required this.child,
  });

  final bool blocking;
  final Widget child;

  @override
  State<SectionBackGuard> createState() => _SectionBackGuardState();
}

class _SectionBackGuardState extends State<SectionBackGuard> {
  Set<Object>? _blockers;

  void _sync() =>
      widget.blocking ? _blockers?.add(this) : _blockers?.remove(this);

  @override
  void initState() {
    super.initState();
    _blockers = _PaneScope.read(context)?.section._blockers;
    _sync();
  }

  @override
  void didUpdateWidget(SectionBackGuard old) {
    super.didUpdateWidget(old);
    _sync();
  }

  @override
  void dispose() {
    _blockers?.remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
