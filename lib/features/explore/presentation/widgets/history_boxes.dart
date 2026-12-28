import 'package:dabbler/features/explore/domain/history_record.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show NumberFormat;

/// One box of a history's dashboard, and the filter it is.
class HistoryBox {
  const HistoryBox({
    required this.filter,
    required this.label,
    required this.tone,
    this.accent,
    this.title = '',
  });

  final HistoryFilter filter;

  /// The box's words.
  final String label;

  /// The list's title while the box is selected; unused on the All box.
  final String title;
  final DabblerStatTileTone tone;

  /// Re-tints a brand box to a section's colour.
  final DabblerSportAccent? accent;
}

/// The dashboard over a history (`histTiles`, `Listings.dc.html` and
/// `Classes & Courses.dc.html`, KAN-1119): the first box is big, two stand
/// beside it and the rest share the row below. A box at zero is not drawn and
/// the grid closes up; a single small box is as tall as the big one.
class HistoryBoxes extends StatelessWidget {
  const HistoryBoxes({
    super.key,
    required this.boxes,
    required this.countOf,
    required this.selected,
    required this.onSelect,
  });

  /// The All box, then the small ones in the frame's order.
  final List<HistoryBox> boxes;
  final int Function(HistoryFilter filter) countOf;
  final HistoryFilter selected;
  final ValueChanged<HistoryFilter> onSelect;

  /// The box of [filter].
  static ValueKey<HistoryFilter> keyOf(HistoryFilter filter) =>
      ValueKey<HistoryFilter>(filter);

  static const AssetImage _art = AssetImage(
    'assets/images/profile/profile_hero_art.webp',
  );

  /// The small box at [index] of [count]: its columns and rows.
  static ({int span, int rows}) _placeOf(int index, int count) => count == 1
      ? (span: _side, rows: 2)
      : index < 2
      ? (span: _side, rows: 1)
      : (span: DabblerStatGrid.columns ~/ (count - 2), rows: 1);

  static const int _side = DabblerStatGrid.columns ~/ 3;

  @override
  Widget build(BuildContext context) {
    final small = <HistoryBox>[
      for (final b in boxes.skip(1))
        if (countOf(b.filter) > 0) b,
    ];
    return DabblerStatGrid(
      children: <DabblerStatTile>[
        _tile(
          boxes.first,
          big: true,
          span: DabblerStatGrid.columns - (small.isEmpty ? 0 : _side),
          rows: 2,
        ),
        for (final (i, b) in small.indexed)
          _tile(
            b,
            span: _placeOf(i, small.length).span,
            rows: _placeOf(i, small.length).rows,
          ),
      ],
    );
  }

  DabblerStatTile _tile(
    HistoryBox box, {
    bool big = false,
    required int span,
    required int rows,
  }) => DabblerStatTile(
    key: keyOf(box.filter),
    size: big ? DabblerStatTileSize.hero : DabblerStatTileSize.small,
    span: span,
    rows: rows,
    tone: box.tone,
    accent: box.accent,
    value: NumberFormat('#,##0', 'en').format(countOf(box.filter)),
    label: box.label,
    metrics: DabblerFeedMetrics.drawn,
    fitValue: true,
    art: big ? _art : null,
    selected: box.filter == selected,
    onTap: () => onSelect(box.filter),
  );
}
