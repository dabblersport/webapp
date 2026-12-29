import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/widgets.dart';

/// KAN-1081 D3: a [DabblerEmojiTile] whose one-line label always fits.
///
/// The tile is a fixed square and ellipsizes its label, so a long name
/// ("ركوب الدراجات") was cut. This measures the label in the style the tile
/// really paints with (the ambient [DefaultTextStyle] merged with the tile's
/// footnote) and, only when it is too wide, scales the text down until it fits
/// with a hairline of margin. On web the Arabic font arrives after the first
/// frame, so the tile re-measures whenever [PaintingBinding.systemFonts]
/// reports newly loaded fonts. Every number comes from the design system.
class FittedEmojiTile extends StatefulWidget {
  const FittedEmojiTile({
    super.key,
    required this.emoji,
    required this.label,
    required this.selected,
    this.onTap,
    this.semanticLabel,
  });

  final String emoji;
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final String? semanticLabel;

  /// The width the tile leaves its label: the side, less its hairlines and
  /// the label's inline padding.
  static const double labelWidth =
      DabblerEmojiTile.side -
      2 * DabblerSizing.borderDefault -
      2 * DabblerSpacing.space1;

  /// The width the label is fitted to: [labelWidth] less a safety margin,
  /// so sub-pixel rounding never trips the tile's ellipsis.
  static const double fitWidth = labelWidth - 2 * DabblerSizing.borderDefault;

  /// The text scale at which [label] fits [fitWidth] under [scaler].
  static TextScaler fitScaler(
    String label,
    TextDirection dir,
    TextScaler scaler, {
    TextStyle? ambient,
  }) {
    final TextStyle own = DabblerType.footnote.resolveForDirection(dir);
    final TextStyle style = ambient == null ? own : ambient.merge(own);
    TextPainter painterFor(TextScaler s) => TextPainter(
      text: TextSpan(text: label, style: style),
      textDirection: dir,
      maxLines: 1,
      textScaler: s,
    )..layout();
    final TextPainter painter = painterFor(scaler);
    final double width = painter.width;
    painter.dispose();
    if (width <= fitWidth) return scaler;
    final double current =
        scaler.scale(DabblerSpacing.space4) / DabblerSpacing.space4;
    double factor = current * fitWidth / width;
    // Text does not always scale exactly linearly (hinting, rounding): shrink
    // until it truly fits.
    for (int i = 0; i < DabblerSpacing.space4; i++) {
      final TextPainter check = painterFor(TextScaler.linear(factor));
      final bool fits = check.width <= fitWidth;
      check.dispose();
      if (fits) break;
      factor *= fitWidth / labelWidth;
    }
    return TextScaler.linear(factor);
  }

  @override
  State<FittedEmojiTile> createState() => _FittedEmojiTileState();
}

class _FittedEmojiTileState extends State<FittedEmojiTile> {
  @override
  void initState() {
    super.initState();
    PaintingBinding.instance.systemFonts.addListener(_onFontsChanged);
  }

  @override
  void dispose() {
    PaintingBinding.instance.systemFonts.removeListener(_onFontsChanged);
    super.dispose();
  }

  void _onFontsChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final TextScaler scaler = FittedEmojiTile.fitScaler(
      widget.label,
      Directionality.of(context),
      MediaQuery.textScalerOf(context),
      ambient: DefaultTextStyle.of(context).style,
    );
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: scaler),
      child: DabblerEmojiTile(
        emoji: widget.emoji,
        label: widget.label,
        selected: widget.selected,
        onTap: widget.onTap,
        semanticLabel: widget.semanticLabel,
      ),
    );
  }
}
