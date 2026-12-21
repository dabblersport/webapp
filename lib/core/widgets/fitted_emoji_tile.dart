import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

/// KAN-1081 D3: a [DabblerEmojiTile] whose one-line label always fits.
///
/// The tile is a fixed square and ellipsizes its label, so a long name
/// ("ركوب الدراجات") was cut. This measures the label in the tile's own
/// style and, only when it is too wide, scales the tile's text down until it
/// fits. Every number comes from the design system.
class FittedEmojiTile extends StatelessWidget {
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

  /// The text scale at which [label] fits [labelWidth] under [scaler].
  static TextScaler fitScaler(
    String label,
    TextDirection dir,
    TextScaler scaler,
  ) {
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style: DabblerType.footnote.resolveForDirection(dir),
      ),
      textDirection: dir,
      maxLines: 1,
      textScaler: scaler,
    )..layout();
    final width = painter.width;
    painter.dispose();
    if (width <= labelWidth) return scaler;
    final current = scaler.scale(DabblerSpacing.space4) / DabblerSpacing.space4;
    return TextScaler.linear(current * labelWidth / width);
  }

  @override
  Widget build(BuildContext context) {
    final scaler = fitScaler(
      label,
      Directionality.of(context),
      MediaQuery.textScalerOf(context),
    );
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: scaler),
      child: DabblerEmojiTile(
        emoji: emoji,
        label: label,
        selected: selected,
        onTap: onTap,
        semanticLabel: semanticLabel,
      ),
    );
  }
}
