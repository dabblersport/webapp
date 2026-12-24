import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/class_draft.dart';
import '../providers/classes_providers.dart';
import 'class_form_parts.dart';
import 'class_formatters.dart';

/// The copy of a composer validation error.
String classDraftErrorText(AppLocalizations l, ClassDraftError e) =>
    switch (e) {
      ClassDraftError.sport => l.classes_err_sport,
      ClassDraftError.title => l.classes_err_title,
      ClassDraftError.location => l.classes_err_location,
      ClassDraftError.date => l.classes_err_date,
      ClassDraftError.time => l.classes_err_time,
      ClassDraftError.startInPast => l.classes_err_start_in_past,
      ClassDraftError.weekdays => l.classes_err_weekdays,
      ClassDraftError.sessions => l.classes_err_sessions,
      ClassDraftError.capacity => l.classes_err_capacity,
      ClassDraftError.price ||
      ClassDraftError.coursePrice ||
      ClassDraftError.dropInPrice => l.classes_err_price,
    };

/// [child] read-only when [locked]: taps are ignored and the field's caption
/// says why.
Widget composerLock(bool locked, Widget child) =>
    IgnorePointer(ignoring: locked, child: child);

/// The step bodies' column: 12 between blocks (design `gap:12px`).
Widget composerColumn(List<Widget> children) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  spacing: DabblerSpacing.space4,
  children: children,
);

/// A wrap of chips 6 apart.
Widget composerChips(List<Widget> chips) => Wrap(
  spacing: DabblerSpacing.space2,
  runSpacing: DabblerSpacing.space2,
  children: chips,
);

/// A boxed picker field (frames 4B, 4C): the label, a muted 18 glyph and
/// the value, tapped to open a picker.
Widget composerPicker({
  Key? key,
  required String label,
  String? labelHint,
  required String icon,
  required String? value,
  required String placeholder,
  required VoidCallback onPressed,
  String? error,
}) => DabblerTextField(
  key: key,
  variant: DabblerTextFieldVariant.select,
  fieldStyle: DabblerTextFieldStyle.boxed,
  label: label,
  labelHint: labelHint,
  prefixIcon: DabblerIcon(icon),
  value: value,
  placeholder: placeholder,
  errorText: error,
  onPressed: onPressed,
);

/// One choice card of step 1 (frame 4A): the 52pt brand tile, the title and
/// line, and the radio; a 2pt brand border when chosen.
class ClassTypeCard extends StatelessWidget {
  const ClassTypeCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = DabblerColors.of(context);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      label: title,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: DabblerSurface(
          radius: DabblerRadius.xl,
          borderColor: selected ? colors.brandPrimary : null,
          borderWidth: selected
              ? DabblerSizing.borderDefault + DabblerSizing.borderDefault
              : null,
          padding: const EdgeInsetsDirectional.all(DabblerSpacing.space5),
          child: Row(
            spacing: DabblerSpacing.space5,
            children: <Widget>[
              DabblerIconTile(
                DabblerIcon(icon, weight: DabblerIconWeight.bold),
                size: DabblerSizing.tileLg + DabblerSpacing.space1,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: DabblerSpacing.space1,
                  children: <Widget>[
                    DabblerText(
                      title,
                      style: DabblerType.body,
                      weight: DabblerTextWeight.semibold,
                    ),
                    DabblerText(
                      subtitle,
                      style: DabblerType.caption1,
                      tone: DabblerTextTone.tertiary,
                    ),
                  ],
                ),
              ),
              ExcludeSemantics(
                child: DabblerRadio(
                  selected: selected,
                  onChanged: (_) => onTap(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Step 1: Single class or Course.
class ClassTypeStep extends StatelessWidget {
  const ClassTypeStep({
    super.key,
    required this.draft,
    required this.onChanged,
  });

  final ClassDraft draft;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Widget card(ClassDraftType t, String title, String sub, String icon) =>
        ClassTypeCard(
          icon: icon,
          title: title,
          subtitle: sub,
          selected: draft.type == t,
          onTap: () {
            draft.type = t;
            onChanged();
          },
        );
    return composerColumn(<Widget>[
      card(
        ClassDraftType.single,
        l.classes_type_single,
        l.classes_type_single_sub,
        'calendar-1',
      ),
      card(
        ClassDraftType.course,
        l.classes_tag_course,
        l.classes_type_course_sub,
        'repeat',
      ),
    ]);
  }
}

/// Step 2: sport, title, optional level, location, description (frame 4B).
class ClassDetailsStep extends ConsumerStatefulWidget {
  const ClassDetailsStep({
    super.key,
    required this.draft,
    this.locked = false,
    required this.errors,
    required this.onChanged,
    required this.onPickPlace,
    required this.onPickOnMap,
  });

  final ClassDraft draft;
  final List<ClassDraftError> errors;
  final VoidCallback onChanged;
  final VoidCallback onPickPlace;

  /// Drops a pin on a map.
  final VoidCallback onPickOnMap;

  static const Key mapRowKey = Key('class-location-map');
  static const Key placeKey = Key('class-location-place');

  /// Editing: sport and location are fixed.
  final bool locked;

  @override
  ConsumerState<ClassDetailsStep> createState() => _ClassDetailsStepState();
}

class _ClassDetailsStepState extends ConsumerState<ClassDetailsStep> {
  /// Venue or a dropped pin; a draft without a place starts on Venue.
  bool _pin = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final draft = widget.draft;
    final locked = widget.locked;
    final ar = classesArabic(context);
    final sports = ref.watch(classSportsProvider).valueOrNull ?? const [];
    String? err(ClassDraftError e) =>
        widget.errors.contains(e) ? classDraftErrorText(l, e) : null;
    final place = classPlaceLabel(l, draft.placeLabel);
    return composerColumn(<Widget>[
      ClassField(
        label: l.classes_sport,
        caption: locked ? l.classes_locked : null,
        error: err(ClassDraftError.sport),
        child: composerLock(
          locked,
          composerChips(<Widget>[
            for (final s in sports)
              DabblerChip(
                label: s.name(ar),
                selected: draft.sportId == s.id,
                onTap: () {
                  draft.sportId = s.id;
                  draft.sport = s;
                  widget.onChanged();
                },
              ),
          ]),
        ),
      ),
      DabblerTextField(
        fieldStyle: DabblerTextFieldStyle.boxed,
        label: l.classes_title_label,
        errorText: err(ClassDraftError.title),
        initialValue: draft.title,
        placeholder: l.classes_title_hint,
        onChanged: (v) {
          draft.title = v;
          widget.onChanged();
        },
      ),
      ClassField(
        label: l.classes_level,
        caption: l.classes_optional,
        child: composerChips(<Widget>[
          for (final lv in ClassLevel.values)
            DabblerChip(
              label: classLevelLabel(l, lv.name)!,
              selected: draft.level == lv,
              onTap: () {
                draft.level = draft.level == lv ? null : lv;
                widget.onChanged();
              },
            ),
        ]),
      ),
      ClassField(
        label: l.classes_location,
        caption: locked ? l.classes_locked : null,
        child: composerLock(
          locked,
          composerChips(<Widget>[
            DabblerChip(
              label: l.classes_loc_venue,
              selected: !_pin,
              onTap: () => setState(() => _pin = false),
            ),
            DabblerChip(
              key: ClassDetailsStep.mapRowKey,
              label: l.classes_loc_pin,
              selected: _pin,
              onTap: () {
                setState(() => _pin = true);
                widget.onPickOnMap();
              },
            ),
          ]),
        ),
      ),
      composerLock(
        locked,
        composerPicker(
          key: ClassDetailsStep.placeKey,
          label: _pin ? l.classes_loc_pin : l.classes_loc_venue,
          icon: 'location',
          value: place,
          placeholder: l.classes_location_pick,
          error: err(ClassDraftError.location),
          onPressed: _pin ? widget.onPickOnMap : widget.onPickPlace,
        ),
      ),
      DabblerTextField(
        variant: DabblerTextFieldVariant.multiline,
        fieldStyle: DabblerTextFieldStyle.boxed,
        rows: 4,
        label: l.classes_description,
        labelHint: l.classes_optional,
        initialValue: draft.description,
        onChanged: (v) {
          draft.description = v;
          widget.onChanged();
        },
      ),
    ]);
  }
}

/// The weekday letters of the locale, Monday first.
List<String> classWeekdayLetters(AppLocalizations l) =>
    l.classes_weekday_letters.split(',');

/// The info line of a course schedule: `Mon & Wed · 6:00 PM · 60 min · 8
/// sessions from 5 Jan`, or null while incomplete.
String? classScheduleSummary(BuildContext context, ClassDraft d) {
  final l = AppLocalizations.of(context);
  final start = d.startAt;
  if (start == null || d.weekdays.isEmpty) return null;
  return l.classes_schedule_line(
    classWeekdays(context, d.weekdays.toList()),
    classTime(context, start),
    d.durationMinutes,
    l.classes_sessions_count(d.sessionCount),
    classShortDay(context, d.date!),
  );
}

/// Step 3: one date and time, or weekdays, start time, duration, start date
/// and the number of sessions with the computed last session (frame 4C).
class ClassScheduleStep extends StatelessWidget {
  const ClassScheduleStep({
    super.key,
    required this.draft,
    this.locked = false,
    required this.errors,
    required this.onChanged,
    required this.onPickDate,
    required this.onPickTime,
    required this.onPickDuration,
  });

  final ClassDraft draft;
  final List<ClassDraftError> errors;
  final VoidCallback onChanged;
  final VoidCallback onPickDate;
  final VoidCallback onPickTime;
  final VoidCallback onPickDuration;

  /// Editing a course: its schedule is fixed.
  final bool locked;

  static ValueKey<String> dayKey(int isoDay) =>
      ValueKey<String>('class-weekday-$isoDay');
  static const dateKey = ValueKey<String>('class-date');
  static const timeKey = ValueKey<String>('class-time');

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    String? err(ClassDraftError e) =>
        errors.contains(e) ? classDraftErrorText(l, e) : null;
    final m = draft.startMinutes;
    final time = m == null
        ? null
        : classTime(context, DateTime(2024, 1, 1, m ~/ 60, m % 60));
    final date = draft.date == null ? null : classDay(context, draft.date!);
    final letters = classWeekdayLetters(l);
    final last = draft.isCourse ? draft.lastSession() : null;
    final summary = draft.isCourse
        ? classScheduleSummary(context, draft)
        : null;
    final dateError =
        err(ClassDraftError.date) ??
        err(ClassDraftError.time) ??
        err(ClassDraftError.startInPast);
    final Widget dateField = composerPicker(
      key: dateKey,
      label: draft.isCourse ? l.classes_start_date : l.classes_date,
      // iconsax_flutter draws the design's `calendar` (the dotted grid) as
      // `calendar-1`.
      icon: 'calendar-1',
      value: date,
      placeholder: l.classes_choose,
      error: dateError,
      onPressed: onPickDate,
    );
    final form = composerColumn(<Widget>[
      if (draft.isCourse)
        ClassField(
          label: l.classes_weekdays,
          caption: locked ? l.classes_locked : null,
          error: err(ClassDraftError.weekdays),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              for (var d = 1; d <= 7; d++)
                ClassDayDot(
                  key: dayKey(d),
                  label: letters[d - 1],
                  selected: draft.weekdays.contains(d),
                  onTap: () {
                    final day = d;
                    draft.weekdays.contains(day)
                        ? draft.weekdays.remove(day)
                        : draft.weekdays.add(day);
                    onChanged();
                  },
                ),
            ],
          ),
        ),
      if (!draft.isCourse) dateField,
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: DabblerSpacing.space3,
        children: <Widget>[
          Expanded(
            child: composerPicker(
              key: timeKey,
              label: l.classes_start_time,
              icon: 'clock',
              value: time,
              placeholder: l.classes_choose,
              onPressed: onPickTime,
            ),
          ),
          Expanded(
            child: composerPicker(
              label: l.classes_duration,
              // The design's `timer` stopwatch is iconsax_flutter's `timer-1`.
              icon: 'timer-1',
              value: l.classes_duration_min(draft.durationMinutes),
              placeholder: l.classes_choose,
              onPressed: onPickDuration,
            ),
          ),
        ],
      ),
      if (draft.isCourse) ...<Widget>[
        dateField,
        ClassCardRow(
          compact: true,
          label: l.classes_session_count,
          trailing: ClassCounter(
            value: draft.sessionCount,
            min: 1,
            max: 104,
            decreaseLabel: l.classes_decrease,
            increaseLabel: l.classes_increase,
            onChanged: (v) {
              draft.sessionCount = v;
              onChanged();
            },
          ),
        ),
        if (err(ClassDraftError.sessions) != null)
          DabblerInlineMessage(err(ClassDraftError.sessions)!),
        if (summary != null) ClassNote(icon: 'info-circle', text: summary),
        if (last != null)
          DabblerText(
            l.classes_last_session(classShortDay(context, last)),
            style: DabblerType.caption1,
            tone: DabblerTextTone.tertiary,
          ),
      ],
    ]);
    return composerLock(locked, form);
  }
}
