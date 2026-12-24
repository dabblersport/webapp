import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

import '../../domain/class_draft.dart';
import '../../domain/class_models.dart';
import 'class_composer_steps.dart';
import 'class_form_parts.dart';
import 'class_formatters.dart';
import 'class_tags.dart';

/// Step 4: capacity, booking mode (course) and prices (frame 4D).
class ClassCapacityStep extends StatelessWidget {
  const ClassCapacityStep({
    super.key,
    required this.draft,
    required this.errors,
    required this.onChanged,
    this.modeLocked = false,
    this.priceLocked = false,
  });

  /// Editing a course: its booking mode is fixed.
  final bool modeLocked;

  /// Editing a course session: its price is set on the course.
  final bool priceLocked;

  final ClassDraft draft;
  final List<ClassDraftError> errors;
  final VoidCallback onChanged;

  static const waitlistKey = ValueKey<String>('class-waitlist-when-full');

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    String? err(ClassDraftError e) =>
        errors.contains(e) ? classDraftErrorText(l, e) : null;
    Widget price(
      String label,
      double? value,
      ValueChanged<double?> set,
      ClassDraftError e,
    ) => DabblerTextField(
      fieldStyle: DabblerTextFieldStyle.boxed,
      label: label,
      errorText: err(e),
      initialValue: value == null ? '' : classPrice(l, value),
      prefixIcon: const DabblerIcon('money'),
      placeholder: l.classes_price_aed('0'),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      onChanged: (v) {
        set(double.tryParse(v.replaceAll(RegExp(r'[^0-9.]'), '')));
        onChanged();
      },
    );
    final prices = <Widget>[
      if (!draft.isCourse && !priceLocked)
        price(
          l.classes_price_short,
          draft.priceAed,
          (v) => draft.priceAed = v,
          ClassDraftError.price,
        ),
      if (draft.isCourse && draft.bookingMode.allowsCourse)
        price(
          l.classes_course_price_short,
          draft.coursePriceAed,
          (v) => draft.coursePriceAed = v,
          ClassDraftError.coursePrice,
        ),
      if (draft.isCourse && draft.bookingMode.allowsDropIn)
        price(
          l.classes_dropin_price_short,
          draft.dropInPriceAed,
          (v) => draft.dropInPriceAed = v,
          ClassDraftError.dropInPrice,
        ),
    ];
    return composerColumn(<Widget>[
      ClassCardRow(
        compact: true,
        label: l.classes_capacity,
        trailing: ClassCounter(
          value: draft.capacity,
          min: 1,
          max: 500,
          decreaseLabel: l.classes_decrease,
          increaseLabel: l.classes_increase,
          onChanged: (v) {
            draft.capacity = v;
            onChanged();
          },
        ),
      ),
      if (err(ClassDraftError.capacity) != null)
        DabblerInlineMessage(err(ClassDraftError.capacity)!),
      ClassCardRow(
        key: ClassCapacityStep.waitlistKey,
        label: l.classes_waitlist_when_full,
        trailing: DabblerToggle(
          // The 44x26 switch of the frame; the 44 target is hit-test only.
          compactHitArea: true,
          checked: draft.waitlistWhenFull,
          semanticLabel: l.classes_waitlist_when_full,
          onChanged: (v) {
            draft.waitlistWhenFull = v;
            onChanged();
          },
        ),
      ),
      if (draft.isCourse)
        ClassField(
          label: l.classes_booking_mode,
          caption: modeLocked ? l.classes_locked : null,
          child: composerLock(
            modeLocked,
            composerChips(<Widget>[
              for (final m in const <CourseBookingMode>[
                CourseBookingMode.courseOnly,
                CourseBookingMode.dropInOnly,
                CourseBookingMode.both,
              ])
                DabblerChip(
                  label: classModeLabel(l, m),
                  selected: draft.bookingMode == m,
                  onTap: () {
                    draft.bookingMode = m;
                    onChanged();
                  },
                ),
            ]),
          ),
        ),
      if (prices.isNotEmpty)
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DabblerSpacing.space2,
          children: <Widget>[
            ClassFieldLabel(l.classes_prices),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: DabblerSpacing.space3,
              children: <Widget>[for (final p in prices) Expanded(child: p)],
            ),
          ],
        ),
      ClassNote(icon: 'money', text: l.classes_pay_note_partner, amber: true),
    ]);
  }
}

/// The class card of the review (frame 4E), as the Classes list draws it:
/// sport tile, kind and level tags, title, time, coach and place, capacity
/// and the headline price.
class ClassReviewCard extends StatelessWidget {
  const ClassReviewCard({
    super.key,
    required this.draft,
    this.sport,
    this.hostName,
  });

  final ClassDraft draft;

  /// The draft's sport; the card draws its artwork as the list does.
  final ClassSport? sport;
  final String? hostName;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final start = draft.startAt;
    final double? price = draft.isCourse
        ? (draft.bookingMode.allowsCourse
              ? draft.coursePriceAed
              : draft.dropInPriceAed)
        : draft.priceAed;
    return DabblerSurface(
      radius: DabblerRadius.xl,
      padding: const EdgeInsetsDirectional.all(DabblerSpacing.space5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DabblerSpacing.space4,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: DabblerSpacing.space4,
            children: <Widget>[
              if (sport != null) ClassSportTile(sport: sport!),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: DabblerSpacing.space2,
                  children: <Widget>[
                    Wrap(
                      spacing: DabblerSpacing.space2,
                      runSpacing: DabblerSpacing.space2,
                      children: <Widget>[
                        classKindTag(l, isCourse: draft.isCourse),
                        ?classLevelTag(l, draft.level?.name),
                      ],
                    ),
                    DabblerText(
                      draft.title.trim(),
                      style: DabblerType.body,
                      weight: DabblerTextWeight.semibold,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (start != null)
                DabblerText(
                  classTime(context, start),
                  style: DabblerType.figure,
                ),
            ],
          ),
          ClassHostPlaceLine(
            partnerName: hostName,
            placeLabel: classPlaceLabel(l, draft.placeLabel),
          ),
          Row(
            spacing: DabblerSpacing.space2,
            children: <Widget>[
              Expanded(
                child: DabblerText(
                  l.classes_players_count(draft.capacity),
                  style: DabblerType.caption1,
                  weight: DabblerTextWeight.semibold,
                  tone: DabblerTextTone.success,
                ),
              ),
              if (price != null)
                DabblerText(
                  classPrice(l, price),
                  style: DabblerType.headline,
                  weight: DabblerTextWeight.bold,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// One row of the review list: the muted label, the value and Edit.
class ClassReviewRow extends StatelessWidget {
  const ClassReviewRow({
    super.key,
    required this.label,
    required this.value,
    this.editLabel,
    this.onEdit,
  });

  final String label;
  final String value;
  final String? editLabel;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) => Padding(
    // `padding:10px 0` and the 110 label column of frame 4E, on the scale.
    padding: const EdgeInsetsDirectional.symmetric(
      vertical: DabblerSpacing.space3 + DabblerSizing.borderDefault,
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: DabblerSpacing.space2,
      children: <Widget>[
        SizedBox(
          width:
              DabblerSpacing.space11 +
              DabblerSpacing.space11 +
              DabblerSpacing.space4,
          child: DabblerText(
            label,
            style: DabblerType.caption1,
            weight: DabblerTextWeight.medium,
            tone: DabblerTextTone.tertiary,
          ),
        ),
        Expanded(
          child: DabblerText(
            value,
            style: DabblerType.footnote,
            weight: DabblerTextWeight.semibold,
          ),
        ),
        if (onEdit != null)
          Semantics(
            button: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onEdit,
              child: DabblerText(
                editLabel ?? '',
                style: DabblerType.caption1,
                weight: DabblerTextWeight.semibold,
                tone: DabblerTextTone.brand,
              ),
            ),
          ),
      ],
    ),
  );
}
