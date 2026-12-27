import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

import 'class_frame_metrics.dart';

/// The parts of the partner screens of Classes & Courses (design §4, §5,
/// §6): the step header, the field label and box, the stepper and toggle
/// cards, the tinted notes, the round top bar and the sticky bottom bar.
/// Every value is a design-system token.

/// The 40pt round button of a top bar (`--surface-card`, hairline).
class ClassRoundButton extends StatelessWidget {
  const ClassRoundButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.mirror = false,
    this.borderOutside = false,
  });

  final String icon;
  final String label;
  final VoidCallback? onPressed;
  final bool mirror;

  /// See [DabblerRoundIconButton.borderOutside].
  final bool borderOutside;

  @override
  Widget build(BuildContext context) => DabblerRoundIconButton(
    icon: icon,
    semanticLabel: label,
    onPressed: onPressed,
    mirrorInRtl: mirror,
    borderOutside: borderOutside,
  );
}

/// The top row of a partner screen: the round back button, the centred
/// title and an optional trailing pill (frames 5A, 5C, 5D, 6A).
class ClassTopRow extends StatelessWidget {
  const ClassTopRow({
    super.key,
    required this.title,
    required this.backLabel,
    required this.onBack,
    this.trailing,
    this.large = true,
  });

  final String title;
  final String backLabel;
  final VoidCallback onBack;
  final Widget? trailing;

  /// 17/22 (5D, 6A) or 15/21 (5A, 5C).
  final bool large;

  @override
  Widget build(BuildContext context) => Row(
    spacing: DabblerSpacing.space2,
    children: <Widget>[
      ClassRoundButton(
        icon: 'arrow-circle-left',
        label: backLabel,
        onPressed: onBack,
        mirror: true,
        borderOutside: !large,
      ),
      Expanded(
        child: DabblerText(
          title,
          style: large ? DabblerType.headline : DabblerType.copy,
          weight: DabblerTextWeight.semibold,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      trailing ?? const SizedBox(width: DabblerSizing.resultTile),
    ],
  );
}

/// A small pill: 11/15 semibold on a tinted fill.
class ClassPill extends StatelessWidget {
  const ClassPill({
    super.key,
    required this.label,
    required this.fill,
    required this.ink,
  });

  final String label;
  final Color fill;
  final Color ink;

  @override
  Widget build(BuildContext context) => DabblerSurface(
    fill: fill,
    borderWidth: 0,
    radius: DabblerRadius.pill,
    padding: const EdgeInsetsDirectional.symmetric(
      horizontal: DabblerListingTag.paddingInline,
      vertical: DabblerListingTag.paddingBlock,
    ),
    child: ClassInk(
      color: ink,
      child: DabblerText(
        label,
        style: DabblerType.tag,
        tone: DabblerTextTone.inherit,
        maxLines: 1,
      ),
    ),
  );
}

/// Paints the [DabblerTextTone.inherit] text below it in [color].
class ClassInk extends StatelessWidget {
  const ClassInk({super.key, required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => DefaultTextStyle(
    style: DefaultTextStyle.of(context).style.copyWith(color: color),
    child: child,
  );
}

/// The sticky bottom bar: a hairline over the page ground, 12 on top and the
/// home-indicator inset below (frames 4A-4E, 5A, 5C).
class ClassStickyBar extends StatelessWidget {
  const ClassStickyBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const DabblerDivider(strong: true),
        Padding(
          padding: EdgeInsetsDirectional.only(
            start: DabblerSpacing.space6,
            end: DabblerSpacing.space6,
            top: DabblerSpacing.space4,
            bottom: bottom > DabblerSpacing.space8
                ? bottom
                : DabblerSpacing.space8,
          ),
          child: child,
        ),
      ],
    );
  }
}

/// A field's label (12/17 semibold, `--ink-soft`) and its optional caption
/// (11/15 regular, `--muted`), 6 apart — the boxed field's own label row
/// (`DabblerTextFieldStyle.boxed`) for the fields that are not a text box.
class ClassFieldLabel extends StatelessWidget {
  const ClassFieldLabel(this.label, {super.key, this.caption});

  final String label;
  final String? caption;

  @override
  Widget build(BuildContext context) => Row(
    spacing: DabblerSpacing.space2,
    children: <Widget>[
      Flexible(
        child: DabblerText(
          label,
          style: DabblerType.captionNotif,
          weight: DabblerTextWeight.semibold,
          tone: DabblerTextTone.secondary,
        ),
      ),
      if (caption != null)
        Flexible(
          child: DabblerText(
            caption!,
            style: DabblerType.tag,
            weight: DabblerTextWeight.regular,
            tone: DabblerTextTone.tertiary,
          ),
        ),
    ],
  );
}

/// A list card (`--radius-xl`, 4 14 padding) with a header row and rows
/// split by `--faint` rules (frames 4E, 5A, 5C).
class ClassListCard extends StatelessWidget {
  const ClassListCard({super.key, this.header, required this.rows});

  final Widget? header;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => DabblerSurface(
    radius: DabblerRadius.xl,
    padding: const EdgeInsetsDirectional.symmetric(
      horizontal: ClassFrame.cardInset,
      vertical: ClassFrame.gapTag,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (header != null)
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              vertical: DabblerSpacing.space3,
            ),
            child: header,
          ),
        for (final r in rows) ...<Widget>[r, const DabblerDivider()],
      ],
    ),
  );
}

/// The header of a [ClassListCard]: a 14/19 semibold title and a trailing
/// widget.
class ClassListHeader extends StatelessWidget {
  const ClassListHeader({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    spacing: DabblerSpacing.space2,
    children: <Widget>[
      Expanded(
        child: DabblerText(
          title,
          style: DabblerType.smallTight,
          weight: DabblerTextWeight.semibold,
        ),
      ),
      ?trailing,
    ],
  );
}
