import 'package:dabbler/core/system_ui/system_chrome_sync.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The colour a listing header band currently paints, published so the shell
/// can carry it under the status bar (the band bleeds up to the screen top, as
/// the frame's 50px status row does). Null when no tinted listing is showing.
final StateProvider<Color?> listingHeadTintProvider = StateProvider<Color?>(
  (Ref ref) => null,
);

/// A listing: the design system's collapsing header over its pages
/// (`Listings.dc.html` 2026-10-08), wired to the app — the band's colour goes
/// to the shell ([listingHeadTintProvider]) and to the status bar
/// ([SystemChromeSurface]). It is a page of cards (Web layout 1, type 2).
class ListingScaffold extends ConsumerStatefulWidget {
  const ListingScaffold({
    super.key,
    required this.header,
    required this.tabs,
    required this.pages,
    required this.filters,
    required this.clearAllLabel,
    required this.onClearAll,
    this.head = DabblerListingHead.tint,
    this.onFiltersTap,
    this.filtersTapSemanticLabel,
    this.mutedTabs = false,
    this.bandBottom = 0,
    this.openTab,
    this.onTabOpened,
  });

  final Widget header;
  final List<DabblerTabItem> tabs;
  final List<Widget> pages;
  final List<DabblerFilterRailItem> filters;
  final String clearAllLabel;
  final VoidCallback onClearAll;
  final DabblerListingHead head;

  /// Opens the filter sheet from the applied-filter rail (null: not tappable).
  final VoidCallback? onFiltersTap;

  /// The rail's accessible name as a button, localised. Used with
  /// [onFiltersTap].
  final String? filtersTapSemanticLabel;

  /// See [DabblerListingPage.mutedTabs].
  final bool mutedTabs;

  /// See [DabblerListingPage.bandBottom].
  final double bandBottom;

  /// A tab id to jump to (another page asked for it); [onTabOpened] then
  /// clears the request. An unknown id stays on the current tab.
  final String? openTab;
  final VoidCallback? onTabOpened;

  @override
  ConsumerState<ListingScaffold> createState() => _ListingScaffoldState();
}

class _ListingScaffoldState extends ConsumerState<ListingScaffold> {
  Color? _band;
  Color? _published;

  /// Marks the first page: it is always built and kept, so its pager can be
  /// reached from it.
  final GlobalKey _firstPage = GlobalKey();

  void _openRequestedTab() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final String? id = mounted ? widget.openTab : null;
      if (id == null) return;
      final int target = widget.tabs.indexWhere((t) => t.id == id);
      final PageController? pager = _firstPage.currentContext
          ?.findAncestorWidgetOfExactType<PageView>()
          ?.controller;
      if (target >= 0 && pager != null && pager.hasClients) {
        pager.jumpToPage(target);
      }
      widget.onTabOpened?.call();
    });
  }

  /// A shell keeps every branch mounted (indexed stack); only the visible one
  /// — the one whose tickers run — may claim the status bar and the shell's
  /// top fill. Written after the frame, and only ever cleared by its owner.
  void _sync(bool visible) {
    final Color? want = visible ? _band : null;
    if (_published == want) return;
    final Color? previous = _published;
    _published = want;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        final StateController<Color?> c = ref.read(
          listingHeadTintProvider.notifier,
        );
        if (want != null) {
          c.state = want;
        } else if (c.state == previous) {
          c.state = null;
        }
      } on StateError {
        // The scope is already gone (the app or a test is being torn down).
      }
    });
  }

  void _onBand(Color? band) {
    if (!mounted || _band == band) return;
    setState(() => _band = band);
  }

  @override
  void deactivate() {
    _sync(false);
    super.deactivate();
  }

  @override
  Widget build(BuildContext context) {
    final bool visible = TickerMode.valuesOf(context).enabled;
    _sync(visible);
    if (widget.openTab != null) _openRequestedTab();
    return SystemChromeSurface(
      top: visible ? _band : null,
      child: DabblerPageLayout.bare(
        type: DabblerPageType.cards,
        child: DabblerListingPage(
          head: widget.head,
          onBandColor: _onBand,
          header: widget.header,
          tabs: widget.tabs,
          pages: <Widget>[
            for (final (int i, Widget page) in widget.pages.indexed)
              i == 0 ? KeyedSubtree(key: _firstPage, child: page) : page,
          ],
          filters: widget.filters,
          clearAllLabel: widget.clearAllLabel,
          onClearAll: widget.onClearAll,
          onFiltersTap: widget.onFiltersTap,
          filtersTapSemanticLabel: widget.filtersTapSemanticLabel,
          mutedTabs: widget.mutedTabs,
          bandBottom: widget.bandBottom,
        ),
      ),
    );
  }
}
