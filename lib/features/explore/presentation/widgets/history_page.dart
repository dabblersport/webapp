import 'package:dabbler/features/explore/providers/history_list.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A history screen (Classes history, KAN-1116; Games history, KAN-1117): the
/// round back button and the centred title, the two tabs when it has any, then
/// [child].
class HistoryPage extends StatelessWidget {
  const HistoryPage({
    super.key,
    required this.title,
    required this.backLabel,
    required this.onBack,
    this.tabs = const <DabblerTabItem>[],
    this.tab,
    this.onTab,
    required this.child,
  });

  final String title;
  final String backLabel;
  final VoidCallback onBack;

  /// Empty for a viewer with a single list.
  final List<DabblerTabItem> tabs;
  final String? tab;
  final ValueChanged<String>? onTab;
  final Widget child;

  /// What the back button's touch target adds around its drawn disc, less the
  /// frame's 1px border (`40px` plus the line).
  static const double _discSlack =
      (DabblerSizing.touchTargetMin - DabblerRoundIconButton.regularSide) / 2 -
      DabblerSizing.borderDefault;

  @override
  Widget build(BuildContext context) => DabblerPage(
    body: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // `padding:0 18px`, and `6px 0 12px` around the top row.
        Padding(
          padding: const EdgeInsetsDirectional.only(
            start: DabblerSpacing.space6 - _discSlack,
            end: DabblerSpacing.space6,
            top: DabblerSpacing.space2 - _discSlack,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DabblerSpacing.space4 - _discSlack,
            children: <Widget>[
              Row(
                spacing: DabblerSpacing.space4 - _discSlack,
                children: <Widget>[
                  DabblerRoundIconButton(
                    icon: 'arrow-circle-left',
                    semanticLabel: backLabel,
                    onPressed: onBack,
                    mirrorInRtl: true,
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: DabblerText(
                        title,
                        style: DabblerType.headline,
                        weight: DabblerTextWeight.semibold,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: DabblerSizing.resultTile),
                ],
              ),
              if (tabs.isEmpty)
                const SizedBox.shrink()
              else
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: _discSlack),
                  child: DabblerTabs(
                    variant: DabblerTabsVariant.listing,
                    value: tab ?? tabs.first.id,
                    fullWidth: true,
                    mutedInactive: true,
                    onChanged: (v) => onTab?.call(v),
                    items: tabs,
                  ),
                ),
            ],
          ),
        ),
        Expanded(child: child),
      ],
    ),
  );
}

/// The words of a [HistoryBody].
typedef HistoryCopy = ({
  String empty,
  String failed,
  String moreFailed,
  String retry,
});

/// One tab's list: loading, failed, empty, or the rows [rowsOf] draws, 12
/// apart, reading the next page as its end comes into view.
class HistoryBody<T> extends StatelessWidget {
  const HistoryBody({
    super.key,
    required this.list,
    required this.rowsOf,
    required this.copy,
    required this.onRetry,
    required this.onMore,
    this.plainEmptyWell = false,
  });

  final AsyncValue<HistoryList<T>> list;
  final List<Widget> Function(List<T> items) rowsOf;
  final HistoryCopy copy;

  /// Reads the first page again.
  final VoidCallback onRetry;

  /// Reads the next page.
  final VoidCallback onMore;

  /// The empty card's glyph well without its hairline (Classes, frame 6D).
  final bool plainEmptyWell;

  /// The empty card's `margin-top:50px`.
  static const double emptyTop =
      DabblerSpacing.space11 + 2 * DabblerSizing.borderDefault;

  /// `padding:18px 18px 40px`.
  static const EdgeInsetsDirectional padding = EdgeInsetsDirectional.only(
    start: DabblerSpacing.space6,
    end: DabblerSpacing.space6,
    top: DabblerSpacing.space6,
    bottom: DabblerSpacing.space9 + DabblerSpacing.space3,
  );

  @override
  Widget build(BuildContext context) => list.when(
    skipLoadingOnReload: true,
    loading: () => const Center(child: DabblerSpinner()),
    error: (_, __) => ListView(
      padding: padding,
      children: <Widget>[
        DabblerEmptyState.error(
          title: copy.failed,
          retryLabel: copy.retry,
          onRetry: onRetry,
        ),
      ],
    ),
    data: (data) {
      if (data.items.isEmpty) {
        return ListView(
          padding: padding,
          children: <Widget>[
            Padding(
              padding: const EdgeInsetsDirectional.only(top: emptyTop),
              child: DabblerEmptyState(
                size: DabblerEmptyStateSize.listing,
                plainWell: plainEmptyWell,
                icon: 'clock',
                title: copy.empty,
              ),
            ),
          ],
        );
      }
      final rows = <Widget>[
        ...rowsOf(data.items),
        if (data.hasMore)
          _More(
            loading: data.loadingMore,
            failed: data.moreFailed,
            copy: copy,
            onMore: onMore,
          ),
      ];
      return ListView.separated(
        padding: padding,
        itemCount: rows.length,
        separatorBuilder: (_, __) => const DabblerGap.v(DabblerSpacing.space4),
        itemBuilder: (_, i) => rows[i],
      );
    },
  );
}

/// The end of a list with more to read: asks for it when it is built, and
/// offers to try again when that read failed.
class _More extends StatefulWidget {
  const _More({
    required this.loading,
    required this.failed,
    required this.copy,
    required this.onMore,
  });

  final bool loading;
  final bool failed;
  final HistoryCopy copy;
  final VoidCallback onMore;

  @override
  State<_More> createState() => _MoreState();
}

class _MoreState extends State<_More> {
  void _ask() {
    if (widget.loading || widget.failed) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onMore();
    });
  }

  @override
  void initState() {
    super.initState();
    _ask();
  }

  @override
  void didUpdateWidget(_More old) {
    super.didUpdateWidget(old);
    _ask();
  }

  @override
  Widget build(BuildContext context) => widget.failed
      ? DabblerEmptyState.error(
          size: DabblerEmptyStateSize.inline,
          title: widget.copy.moreFailed,
          retryLabel: widget.copy.retry,
          onRetry: widget.onMore,
        )
      : const Center(child: DabblerSpinner());
}
