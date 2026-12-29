import 'dart:math' as math;

import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

/// Shrinks the creation page's [title] just enough to show whole on a narrow
/// phone ("Name and description" is wider than the header's text band at 360).
/// Where the title fits, nothing changes.
///
/// The page draws its title on one line and fades what does not fit, with no
/// way in for a size. It is the only text in the title's step
/// ([DabblerType.displayFlowTitle]), so a text scaler that answers for that
/// step alone reaches it and leaves every other text as it is.
class ClassCreateTitleFit extends StatelessWidget {
  const ClassCreateTitleFit({
    super.key,
    required this.title,
    required this.child,
  });

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final media = MediaQuery.of(context);
      final direction = Directionality.of(context);
      final painter = TextPainter(
        text: TextSpan(
          text: title,
          style: DefaultTextStyle.of(context).style.merge(
            DabblerCreationText.resolve(
              DabblerType.displayFlowTitle,
              direction,
              DabblerColors.of(context).textPrimary,
              media.boldText ? DabblerType.bold : null,
            ),
          ),
        ),
        textDirection: direction,
        textScaler: media.textScaler,
        locale: Localizations.maybeLocaleOf(context),
        maxLines: 1,
      )..layout();
      final width = painter.width;
      painter.dispose();
      final room =
          box.maxWidth -
          DabblerCreationFlowPage.gutter * 2 -
          DabblerCreationNavButton.size -
          DabblerCreationFlowPage.headerRowGap;
      // Always in the tree, so a step whose title needs it keeps the page's
      // state (the focused field).
      return MediaQuery(
        data: width <= room
            ? media
            : media.copyWith(
                textScaler: _StepScaler(
                  media.textScaler,
                  DabblerType.displayFlowTitle.fontSize,
                  // A pixel short of the band, for rounding.
                  math.max(0, room - 1) / width,
                ),
              ),
        child: child,
      );
    },
  );
}

/// [base], with text of [step] size drawn [factor] smaller.
@immutable
class _StepScaler extends TextScaler {
  const _StepScaler(this.base, this.step, this.factor);

  final TextScaler base;
  final double step;
  final double factor;

  @override
  double scale(double fontSize) =>
      fontSize == step ? base.scale(fontSize) * factor : base.scale(fontSize);

  @override
  // ignore: deprecated_member_use
  double get textScaleFactor => base.textScaleFactor;

  @override
  bool operator ==(Object other) =>
      other is _StepScaler &&
      other.base == base &&
      other.step == step &&
      other.factor == factor;

  @override
  int get hashCode => Object.hash(base, step, factor);
}
