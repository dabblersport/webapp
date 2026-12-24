import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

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
  });

  final String icon;
  final String label;
  final VoidCallback? onPressed;
  final bool mirror;

  @override
  Widget build(BuildContext context) => DabblerRoundIconButton(
    icon: icon,
    semanticLabel: label,
    onPressed: onPressed,
    mirrorInRtl: mirror,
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
      ),
      Expanded(
        child: DabblerText(
          title,
          style: large ? DabblerType.headline : DabblerType.subheadline,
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

/// The header of a create step: close, "Step n of 5", the segments and the
/// display title (frames 4A-4E).
class ClassFlowHeader extends StatelessWidget {
  const ClassFlowHeader({
    super.key,
    required this.step,
    required this.count,
    required this.stepLabel,
    required this.title,
    required this.closeLabel,
    required this.onClose,
  });

  /// One-based.
  final int step;
  final int count;
  final String stepLabel;
  final String title;
  final String closeLabel;
  final VoidCallback onClose;

  static const closeKey = ValueKey<String>('class-flow-close');

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(
      start: DabblerSpacing.space6,
      end: DabblerSpacing.space6,
      top: DabblerSpacing.space2,
      bottom: DabblerSpacing.space4,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DabblerSpacing.space4,
      children: <Widget>[
        Row(
          spacing: DabblerSpacing.space2,
          children: <Widget>[
            ClassRoundButton(
              key: closeKey,
              icon: 'close-circle',
              label: closeLabel,
              onPressed: onClose,
            ),
            Expanded(
              child: DabblerText(
                stepLabel,
                style: DabblerType.footnote,
                weight: DabblerTextWeight.semibold,
                tone: DabblerTextTone.tertiary,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(width: DabblerSizing.resultTile),
          ],
        ),
        DabblerStepProgress(count: count, current: step - 1),
        DabblerText(title, style: DabblerType.displayFeature),
      ],
    ),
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

/// A labelled block: the label, the control, then the error, 6 apart.
class ClassField extends StatelessWidget {
  const ClassField({
    super.key,
    required this.label,
    this.caption,
    this.error,
    required this.child,
  });

  final String label;
  final String? caption;
  final String? error;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: DabblerSpacing.space2,
    children: <Widget>[
      ClassFieldLabel(label, caption: caption),
      child,
      if (error != null) DabblerInlineMessage(error!),
    ],
  );
}

/// A card row (`--radius-xl`): a 14/19 semibold label and a trailing
/// control.
class ClassCardRow extends StatelessWidget {
  const ClassCardRow({
    super.key,
    required this.label,
    required this.trailing,
    this.compact = false,
  });

  final String label;
  final Widget trailing;

  /// 10 block padding (the steppers) instead of 14 (the toggle).
  final bool compact;

  @override
  Widget build(BuildContext context) => DabblerSurface(
    radius: DabblerRadius.xl,
    padding: EdgeInsetsDirectional.symmetric(
      horizontal: DabblerSpacing.space5,
      vertical: compact ? DabblerSpacing.space3 : DabblerSpacing.space5,
    ),
    child: Row(
      spacing: DabblerSpacing.space2,
      children: <Widget>[
        Expanded(
          child: DabblerText(
            label,
            style: DabblerType.small,
            weight: DabblerTextWeight.semibold,
          ),
        ),
        trailing,
      ],
    ),
  );
}

/// The number stepper of a card row: minus, the 18/700 value, plus.
class ClassCounter extends StatelessWidget {
  const ClassCounter({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.decreaseLabel,
    required this.increaseLabel,
    this.enabled = true,
  });

  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;
  final String decreaseLabel;
  final String increaseLabel;
  final bool enabled;

  static const minusKey = ValueKey<String>('class-counter-minus');
  static const plusKey = ValueKey<String>('class-counter-plus');

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: DabblerSpacing.space4,
    children: <Widget>[
      ClassRoundButton(
        key: minusKey,
        icon: 'minus',
        label: decreaseLabel,
        onPressed: enabled && value > min ? () => onChanged(value - 1) : null,
      ),
      ConstrainedBox(
        constraints: const BoxConstraints(minWidth: DabblerSpacing.space9),
        child: DabblerText(
          '$value',
          style: DabblerType.figure,
          textAlign: TextAlign.center,
        ),
      ),
      ClassRoundButton(
        key: plusKey,
        icon: 'add',
        label: increaseLabel,
        onPressed: enabled && value < max ? () => onChanged(value + 1) : null,
      ),
    ],
  );
}

/// The tinted note of a step: info (`--tile-info-*`, 4C) or amber
/// (`--tile-amber-*`, 4D).
class ClassNote extends StatelessWidget {
  const ClassNote({
    super.key,
    required this.icon,
    required this.text,
    this.amber = false,
  });

  final String icon;
  final String text;
  final bool amber;

  @override
  Widget build(BuildContext context) {
    final colors = DabblerColors.of(context);
    final tone = amber ? colors.tileAmberTone : colors.tileInfoTone;
    return DabblerSurface(
      fill: tone.surface,
      borderWidth: 0,
      radius: DabblerRadius.md,
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: DabblerSpacing.space4,
        vertical: DabblerSpacing.space3,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: DabblerSpacing.space3,
        children: <Widget>[
          DabblerIcon(icon, size: DabblerSpacing.space5, color: tone.ink),
          Expanded(
            child: ClassInk(
              color: tone.ink,
              child: DabblerText(
                text,
                style: DabblerType.caption1,
                weight: DabblerTextWeight.medium,
                tone: DabblerTextTone.inherit,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A 40pt weekday circle (4C): brand when chosen, else card and hairline.
class ClassDayDot extends StatelessWidget {
  const ClassDayDot({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = DabblerColors.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: DabblerSurface(
          width: DabblerSizing.resultTile,
          height: DabblerSizing.resultTile,
          radius: DabblerRadius.pill,
          fill: selected ? colors.brandPrimary : null,
          borderWidth: selected ? 0 : null,
          center: true,
          child: DabblerText(
            label,
            style: DabblerType.caption1,
            weight: DabblerTextWeight.semibold,
            tone: selected ? DabblerTextTone.onBrand : DabblerTextTone.primary,
            maxLines: 1,
          ),
        ),
      ),
    );
  }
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
      horizontal: DabblerSpacing.space5,
      vertical: DabblerSpacing.space1,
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
          style: DabblerType.small,
          weight: DabblerTextWeight.semibold,
        ),
      ),
      ?trailing,
    ],
  );
}
