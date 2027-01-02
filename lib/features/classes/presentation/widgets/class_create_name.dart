import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../domain/class_draft.dart';
import 'class_create_art.dart';
import 'class_create_copy.dart';
import 'class_create_host.dart';
import 'class_formatters.dart';

String classDetailLabel(AppLocalizations l, ClassCreateDetail detail) =>
    switch (detail) {
      ClassCreateDetail.ages => l.class_create_min_age,
      ClassCreateDetail.whatToBring => l.class_create_what_to_bring,
      ClassCreateDetail.coachBio => l.class_create_coach_bio,
    };

void _setDetail(ClassDraft d, ClassCreateDetail detail, String v) =>
    switch (detail) {
      ClassCreateDetail.ages => d.minAge = int.tryParse(v),
      ClassCreateDetail.whatToBring => d.whatToBring = v,
      ClassCreateDetail.coachBio => d.coachBio = v,
    };

/// Class flow 6 · Name and description: the suggested name over the
/// artwork, the description, and the optional details.
List<Widget> classNameStep(BuildContext context, ClassCreateHost h) {
  final l = AppLocalizations.of(context);
  final d = h.draft;
  final course = d.isCourse;
  final open = h.openDetails;
  final closed = <ClassCreateDetail>[
    for (final x in ClassCreateDetail.values)
      if (!open.contains(x)) x,
  ];
  return <Widget>[
    if (h.edit == null)
      DabblerSuggestionRow(
        key: const ValueKey<String>('class-create-suggest'),
        label: l.class_create_suggested,
        actionLabel: l.class_create_suggest_another,
        onAction: h.suggestAnother,
      ),
    DabblerNameEntryCard(
      background: ClassCreateArt.ground(course: course),
      artwork: ClassCreateArt.illustration(course: course),
      placement: DabblerCreationArtwork.summary(
        course: course,
        direction: Directionality.of(context),
      ),
      label: l.class_create_name,
      field: DabblerDisplayInput(
        key: const ValueKey<String>('class-create-name'),
        size: DabblerDisplayInputSize.name,
        controller: h.nameField,
        semanticLabel: l.class_create_name,
        inputFormatters: <TextInputFormatter>[
          LengthLimitingTextInputFormatter(ClassDraft.maxTitle),
        ],
        textInputAction: TextInputAction.next,
        onChanged: (v) => h.update(() => d.title = v),
      ),
    ),
    DabblerCreationSection(
      label: l.class_create_description,
      child: DabblerCreationTextArea(
        key: const ValueKey<String>('class-create-description'),
        controller: h.descriptionField,
        semanticLabel: l.class_create_description,
        onChanged: (v) => h.update(() => d.description = v),
      ),
    ),
    for (final x in ClassCreateDetail.values)
      if (open.contains(x))
        DabblerCreationSection(
          label: classDetailLabel(l, x),
          note: l.class_create_optional,
          child: DabblerCreationTextArea(
            key: ValueKey<String>('class-create-detail-${x.name}'),
            controller: h.detailField(x),
            semanticLabel: classDetailLabel(l, x),
            // The field's own text: the age keeps only its digits.
            onChanged: (_) =>
                h.update(() => _setDetail(d, x, h.detailField(x).text)),
          ),
        ),
    if (closed.isNotEmpty)
      DabblerCreationSection(
        label: l.class_create_add_if,
        child: Wrap(
          spacing: DabblerAddChip.spacing,
          runSpacing: DabblerAddChip.spacing,
          children: <Widget>[
            for (final x in closed)
              DabblerAddChip(
                key: ValueKey<String>('class-create-add-${x.name}'),
                label: classDetailLabel(l, x),
                onTap: () => h.openDetail(x),
              ),
          ],
        ),
      ),
  ];
}

/// Class flow 7 · Review: the name and description over the artwork, then
/// every choice with its pencil back to its step.
List<Widget> classReviewStep(BuildContext context, ClassCreateHost h) {
  final l = AppLocalizations.of(context);
  final d = h.draft;
  final course = d.isCourse;
  final scheduleLocked = h.edit?.scheduleLocked ?? false;
  final placeLocked = h.edit != null;
  final level = classLevelLabel(l, d.level?.name);

  DabblerReviewRow row(
    String icon,
    String label,
    String value,
    int step, {
    bool locked = false,
  }) => DabblerReviewRow(
    icon: icon,
    label: label,
    value: value,
    editLabel: l.classes_edit,
    onEdit: locked ? null : () => h.goTo(step),
  );

  return <Widget>[
    DabblerArtworkHeroCard(
      key: const ValueKey<String>('class-create-review-hero'),
      height: DabblerArtworkHeroCard.reviewHeight,
      background: ClassCreateArt.ground(course: course),
      artwork: ClassCreateArt.illustration(course: course),
      placement: DabblerCreationArtwork.summary(
        course: course,
        direction: Directionality.of(context),
      ),
      title: d.title.trim(),
      titleStyle: DabblerType.displayHeroTitle,
      singleLineTitle: true,
      subtitle: d.description.trim().isEmpty ? null : d.description.trim(),
    ),
    DabblerReviewCard(
      key: const ValueKey<String>('class-create-review'),
      rows: <DabblerReviewRow>[
        row(
          'location',
          l.class_create_place,
          classPlaceLabel(l, d.placeLabel) ?? '',
          ClassStep.place,
          locked: placeLocked,
        ),
        if (level != null)
          row('ranking', l.class_create_level, level, ClassStep.place),
        row(
          // The frame's dot-grid calendar (see the Schedule month link).
          'calendar-1',
          l.class_create_schedule,
          classCreateScheduleValue(context, d),
          ClassStep.schedule,
          locked: scheduleLocked,
        ),
        if (course)
          row(
            'repeat',
            l.class_create_sessions,
            classCreateWhenLine(context, d),
            ClassStep.schedule,
            locked: scheduleLocked,
          ),
        row(
          'people',
          l.class_create_players,
          classCreatePlayersValue(l, d),
          ClassStep.price,
        ),
        if (course)
          row(
            'ticket',
            l.class_create_booking,
            classModeLabel(l, d.bookingMode),
            ClassStep.price,
            locked: placeLocked,
          ),
        row(
          'money',
          l.class_create_price,
          classCreatePriceValue(l, d),
          ClassStep.price,
        ),
      ],
    ),
  ];
}
