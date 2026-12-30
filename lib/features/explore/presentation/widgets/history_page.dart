import 'package:dabbler/core/errors/error_text.dart';
import 'package:dabbler/widgets/load_error.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/explore/domain/history_record.dart';
import 'package:dabbler/features/explore/presentation/widgets/history_boxes.dart';
import 'package:dabbler/features/explore/presentation/widgets/history_sport_chips.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_empty_answer.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_tips.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The words of a [HistoryPage].
typedef HistoryCopy = ({
  String title,
  String empty,
  String failed,
  String retry,
});

/// Games history and Classes history (KAN-1119): the header, a dashboard whose
/// boxes are the filters, a chip per sport, and the cards, in one scroll. Every
/// number is the length of the list its box opens, for the chosen sport.
class HistoryPage<T> extends StatefulWidget {
  const HistoryPage({
    super.key,
    required this.copy,
    required this.onBack,
    required this.record,
    required this.boxes,
    required this.sports,
    required this.cardOf,
    required this.dayOf,
    required this.onRetry,
    required this.emptyAction,
    this.filter = HistoryFilter.all,
    this.phoneColumn = false,
  });

  final HistoryCopy copy;
  final VoidCallback onBack;

  /// Everything the viewer has, read up front.
  final AsyncValue<List<HistoryEvent<T>>> record;

  /// The All box, then the small ones.
  final List<HistoryBox> boxes;

  /// The viewer's own sports; the ones with an event here get a chip.
  final List<Sport> sports;

  /// An event's card; [showDay] where no date heading stands over it.
  final Widget Function(HistoryEvent<T> event, {required bool showDay}) cardOf;

  /// A date heading's words.
  final String Function(DateTime day) dayOf;
  final VoidCallback onRetry;

  /// The one button of a history with nothing in it.
  final ListingEmptyAction emptyAction;

  /// The box to open on, from the link.
  final HistoryFilter filter;

  /// See [DabblerPageLayout.phoneColumn].
  final bool phoneColumn;

  @override
  State<HistoryPage<T>> createState() => _HistoryPageState<T>();
}

class _HistoryPageState<T> extends State<HistoryPage<T>> {
  late HistoryFilter _filter = widget.filter;

  /// The active chip's sport; null is every sport.
  String? _sport;

  @override
  void didUpdateWidget(HistoryPage<T> old) {
    super.didUpdateWidget(old);
    if (widget.filter != old.filter) {
      _filter = widget.filter;
      _sport = null;
    }
  }

  void _select(HistoryFilter f) => setState(() => _filter = f);

  /// `padding:0 18px`.
  static const EdgeInsetsDirectional _gutter = EdgeInsetsDirectional.symmetric(
    horizontal: DabblerSpacing.space6,
  );

  /// The column's `gap:12px`.
  static const double _gap = DabblerSpacing.space4;

  /// The gap over a heading, with its `margin-top:4px`.
  static const double _headingGap = _gap + DabblerClassFrame.dayHeadingTop;

  /// `padding-bottom:40px`, on the spacing scale.
  static const double _bottom = DabblerSpacing.space9 + DabblerSpacing.space3;

  @override
  Widget build(BuildContext context) => DabblerDrawnType(
    // The frames write one size for both scripts.
    child: DabblerPageLayout(
      type: DabblerPageType.cards,
      phoneColumn: widget.phoneColumn,
      child: DabblerCardGridBuilder(
        builder: (context, columns) => CustomScrollView(
          slivers: <Widget>[
            SliverToBoxAdapter(
              child: _Header(title: widget.copy.title, onBack: widget.onBack),
            ),
            const SliverToBoxAdapter(child: DabblerGap.v(_gap)),
            ...widget.record.when(
              skipError: isConnectionError(widget.record.error),
              skipLoadingOnReload: true,
              loading: () => const <Widget>[
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: DabblerSpinner()),
                ),
              ],
              error: (e, _) => <Widget>[
                SliverPadding(
                  padding: _gutter,
                  sliver: SliverToBoxAdapter(
                    child: LoadError(
                      error: e,
                      title: widget.copy.failed,
                      retryLabel: widget.copy.retry,
                      onRetry: widget.onRetry,
                    ),
                  ),
                ),
              ],
              data: (events) => events.isEmpty
                  ? <Widget>[SliverToBoxAdapter(child: _empty(context))]
                  : _record(context, events, columns),
            ),
            const SliverPadding(padding: EdgeInsets.only(bottom: _bottom)),
          ],
        ),
      ),
    ),
  );

  Widget _empty(BuildContext context) => ListingGetReady.titled(
    title: widget.copy.empty,
    tipsTitle: false,
    tips: listingTipsFor(
      AppLocalizations.of(context),
      null,
      startSomething: false,
    ),
    action: widget.emptyAction,
  );

  List<Widget> _record(
    BuildContext context,
    List<HistoryEvent<T>> record,
    int columns,
  ) {
    final l = AppLocalizations.of(context);
    final ids = historySportsIn(record, widget.sports.map((s) => s.id));
    final sport = ids.contains(_sport) ? _sport : null;
    final events = historyEventsOf(record, sport);
    // What the chips' touch targets already leave under their pills.
    final under = ids.isEmpty ? 0.0 : HistorySportChips.overhang;
    final counts = <HistoryFilter, int>{
      for (final b in widget.boxes)
        b.filter: historyEventsIn(events, b.filter).length,
    };
    // A box this account does not have, or at zero for the sport, opens All.
    final box = widget.boxes.firstWhere(
      (b) => b.filter == _filter && counts[b.filter]! > 0,
      orElse: () => widget.boxes.first,
    );
    final all = box.filter == HistoryFilter.all;
    List<_Row<T>> cards(List<HistoryEvent<T>> list) => <_Row<T>>[
      for (var i = 0; i < list.length; i += columns)
        (heading: null, events: list.skip(i).take(columns).toList()),
    ];
    final rows = all
        ? <_Row<T>>[
            for (final g in historyGroups(events)) ...<_Row<T>>[
              (
                heading: g.day == null
                    ? l.history_upcoming
                    : widget.dayOf(g.day!),
                events: const [],
              ),
              ...cards(g.events),
            ],
          ]
        : cards(historyEventsIn(events, box.filter));
    return <Widget>[
      SliverPadding(
        padding: _gutter,
        sliver: SliverToBoxAdapter(
          child: HistoryBoxes(
            boxes: widget.boxes,
            countOf: (f) => counts[f]!,
            selected: box.filter,
            onSelect: (f) => _select(f == box.filter ? HistoryFilter.all : f),
          ),
        ),
      ),
      // `margin-bottom:6px`, then the gap each row opens with.
      if (ids.isEmpty)
        const SliverToBoxAdapter(child: DabblerGap.v(DabblerSpacing.space2))
      else
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.only(top: _gap - under),
            child: HistorySportChips(
              sports: <Sport>[
                for (final s in widget.sports)
                  if (ids.contains(s.id)) s,
              ],
              selected: sport,
              // The box shown is kept: one that fell back to All stays there.
              onSelect: (id) => setState(() {
                _filter = box.filter;
                _sport = id;
              }),
            ),
          ),
        ),
      if (!all)
        SliverToBoxAdapter(
          child: _FilterTitle(
            title: box.title,
            top: _gap - under,
            clearLabel: l.history_clear_filter,
            onClear: () => _select(HistoryFilter.all),
          ),
        ),
      SliverPadding(
        padding: _gutter,
        sliver: SliverList.builder(
          itemCount: rows.length,
          itemBuilder: (_, i) {
            final e = rows[i].events;
            final first = i == 0;
            final gap = e.isEmpty ? _headingGap : _gap;
            return Padding(
              // The filter's title closes with its own gap.
              padding: !all && first
                  ? EdgeInsets.zero
                  : EdgeInsets.only(top: first ? gap - under : gap),
              child: e.isEmpty
                  ? Semantics(
                      header: true,
                      child: DabblerText(
                        rows[i].heading!,
                        style: DabblerType.displayLabel,
                      ),
                    )
                  : DabblerCardGrid.rows(
                      columns: columns,
                      cards: <Widget>[
                        for (final event in e)
                          KeyedSubtree(
                            key: ValueKey<String>(event.id),
                            child: widget.cardOf(
                              event,
                              showDay: !all || event.upcoming,
                            ),
                          ),
                      ],
                    ).single,
            );
          },
        ),
      ),
    ];
  }
}

/// A heading, or the cards side by side in one row of the list.
typedef _Row<T> = ({String? heading, List<HistoryEvent<T>> events});

/// The round back button and the centred title, `padding:6px 0 12px`. The
/// paddings are inside the row: they are where the button's 45 target reaches
/// past its circle.
class _Header extends StatelessWidget {
  const _Header({required this.title, required this.onBack});

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Row(
    spacing: DabblerSpacing.space4,
    children: <Widget>[
      Padding(
        padding: const EdgeInsetsDirectional.only(
          start: DabblerSpacing.space6,
          top: DabblerSpacing.space2,
          bottom: DabblerSpacing.space4,
        ),
        child: DabblerPageHeaderButton(
          icon: 'arrow-circle-left',
          semanticLabel: AppLocalizations.of(context).auth_back,
          onPressed: onBack,
          mirrorInRtl: true,
        ),
      ),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(
            top: DabblerSpacing.space2,
            bottom: DabblerSpacing.space4,
          ),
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
      ),
      const SizedBox(width: DabblerSizing.resultTile + DabblerSpacing.space6),
    ],
  );
}

/// The selected box's title, and the X that clears it at the far end. As in
/// [_Header], the gaps around the button are inside the row.
class _FilterTitle extends StatelessWidget {
  const _FilterTitle({
    required this.title,
    required this.top,
    required this.clearLabel,
    required this.onClear,
  });

  final String title;

  /// The gap over the button.
  final double top;
  final String clearLabel;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      Expanded(
        child: Padding(
          padding: const EdgeInsetsDirectional.only(
            start: DabblerSpacing.space6,
          ),
          child: Semantics(
            header: true,
            child: DabblerText(title, style: DabblerType.title3),
          ),
        ),
      ),
      Padding(
        padding: EdgeInsetsDirectional.only(
          start: DabblerSpacing.space4,
          end: DabblerSpacing.space6,
          top: top,
          bottom: DabblerSpacing.space4,
        ),
        child: DabblerPageHeaderButton(
          icon: 'close-circle',
          semanticLabel: clearLabel,
          diameter: DabblerPageHeaderButton.borderBoxDiameter,
          onPressed: onClear,
        ),
      ),
    ],
  );
}
