import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Which part of a profile a widget draws: all of it in one column, or on a
/// wide window the figures beside the person and the rest beside them.
enum ProfilePart {
  /// The one column of a phone and a medium window.
  all,

  /// The person's pane: sports and figures.
  figures,

  /// The content beside it: games, classes, venues.
  content,
}

/// A profile page (Web layout 4, `WEB-LAYOUT.md` §3 type 6): one scrolling
/// column, and on a wide window [person] in a pane of its own beside
/// [content] and [feed]. Going from one to the other keeps the feed, or the
/// person, where the reader had it.
class ProfileLayout extends StatefulWidget {
  const ProfileLayout({
    super.key,
    required this.topBar,
    required this.controller,
    required this.physics,
    required this.bottomPadding,
    required this.onRefresh,
    required this.person,
    required this.content,
    this.feed,
    this.phoneWidth = double.infinity,
  });

  final Widget topBar;

  /// Scrolls the column, or the content beside the person's pane.
  final ScrollController controller;
  final ScrollPhysics physics;
  final double bottomPadding;
  final Future<void> Function() onRefresh;

  final List<Widget> person;
  final List<Widget> content;

  /// The tabs and their list, last on the page.
  final Widget? feed;

  /// See [DabblerPageLayout.phoneWidth].
  final double phoneWidth;

  /// Whether the person stands in a pane of their own.
  static bool isSplit(BuildContext context) =>
      DabblerPageLayout.showsSide(context, DabblerPageType.profile);

  @override
  State<ProfileLayout> createState() => ProfileLayoutState();
}

class ProfileLayoutState extends State<ProfileLayout> {
  final ScrollController _person = ScrollController();
  final GlobalKey _feed = GlobalKey();
  bool? _split;

  /// Brings the tabs into view.
  void showFeed() {
    final feed = _feed.currentContext;
    if (feed == null) return;
    Scrollable.ensureVisible(
      feed,
      duration: DabblerMotion.durationOf(context, DabblerMotion.scrollTo),
      curve: DabblerMotion.standardInOut,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final split = ProfileLayout.isSplit(context);
    if (_split == !split) _keepPlace(split);
    _split = split;
  }

  @override
  void dispose() {
    _person.dispose();
    super.dispose();
  }

  /// Where the feed's top is, from the top of what scrolls it; null while it is
  /// too far away to be built.
  double? _feedTop() {
    final box = _feed.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    final viewport = RenderAbstractViewport.maybeOf(box);
    if (viewport is! RenderBox) return null;
    return box.localToGlobal(Offset.zero, ancestor: viewport as RenderBox).dy;
  }

  void _keepPlace(bool split) {
    final main = widget.controller;
    if (!main.hasClients) return;
    final top = _feedTop();
    final reading =
        main.offset > 0 && top != null && top < main.position.viewportDimension;
    final person = split
        ? main.offset
        : _person.hasClients
        ? _person.offset
        : 0.0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !main.hasClients) return;
      if (reading) {
        _seek(top, 0);
      } else if (split) {
        main.jumpTo(0);
        if (_person.hasClients) {
          _person.jumpTo(person.clamp(0, _person.position.maxScrollExtent));
        }
      } else if (main.offset == 0) {
        main.jumpTo(person.clamp(0, main.position.maxScrollExtent));
      }
    });
  }

  /// Scrolls until the feed's top is at [top] again. The list builds only what
  /// is near and guesses the rest, so it may take a few frames to get there.
  void _seek(double top, int tries) {
    final main = widget.controller;
    if (!mounted || !main.hasClients || tries > 12) return;
    final now = _feedTop();
    final by = now == null ? main.position.viewportDimension : now - top;
    if (by.abs() < 1) return;
    main.jumpTo((main.offset + by).clamp(0, main.position.maxScrollExtent));
    WidgetsBinding.instance
      ..addPostFrameCallback((_) => _seek(top, tries + 1))
      ..scheduleFrame();
  }

  Widget _list(ScrollController controller, List<Widget> children) =>
      DabblerRefresh(
        onRefresh: widget.onRefresh,
        child: ListView(
          controller: controller,
          physics: widget.physics,
          padding: EdgeInsets.only(bottom: widget.bottomPadding),
          children: children,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final split = ProfileLayout.isSplit(context);
    final feed = widget.feed;
    return DabblerPageLayout(
      type: DabblerPageType.profile,
      phoneWidth: widget.phoneWidth,
      topBar: widget.topBar,
      side: split ? _list(_person, widget.person) : null,
      child: _list(widget.controller, <Widget>[
        if (!split) ...widget.person,
        ...widget.content,
        if (feed != null) KeyedSubtree(key: _feed, child: feed),
      ]),
    );
  }
}
