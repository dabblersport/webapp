import 'package:dabbler/core/constants/timing/class_timing.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/class_draft.dart';
import '../../domain/class_models.dart';
import '../providers/classes_providers.dart';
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

/// [child] read-only when [locked]: taps are ignored and [ComposerField]
/// says why.
Widget composerLock(bool locked, Widget child) =>
    IgnorePointer(ignoring: locked, child: child);

/// A labelled block of the form with its error, if any.
class ComposerField extends StatelessWidget {
  const ComposerField({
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
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(bottom: DabblerSpacing.space5),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DabblerSpacing.space2,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: DabblerText(label, style: DabblerType.headline)),
            if (caption != null)
              Flexible(
                child: DabblerText(
                  caption!,
                  style: DabblerType.footnote,
                  tone: DabblerTextTone.tertiary,
                ),
              ),
          ],
        ),
        child,
        if (error != null) DabblerInlineMessage(error!),
      ],
    ),
  );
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
        DabblerSelectableCard(
          title: title,
          subtitle: sub,
          icon: icon,
          selected: draft.type == t,
          onChanged: (_) {
            draft.type = t;
            onChanged();
          },
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DabblerSpacing.space3,
      children: <Widget>[
        DabblerText(l.classes_what_running, style: DabblerType.title2),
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
          'calendar',
        ),
      ],
    );
  }
}

/// Step 2: sport, title, optional level, location, description.
class ClassDetailsStep extends ConsumerWidget {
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

  /// Editing: sport and location are fixed.
  final bool locked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final ar = classesArabic(context);
    final sports = ref.watch(classSportsProvider).valueOrNull ?? const [];
    String? err(ClassDraftError e) =>
        errors.contains(e) ? classDraftErrorText(l, e) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ComposerField(
          label: l.classes_sport,
          caption: locked ? l.classes_locked : null,
          error: err(ClassDraftError.sport),
          child: composerLock(
            locked,
            Wrap(
              spacing: DabblerSpacing.space2,
              runSpacing: DabblerSpacing.space2,
              children: <Widget>[
                for (final s in sports)
                  DabblerChip(
                    label: s.name(ar),
                    emoji: s.emoji,
                    selected: draft.sportId == s.id,
                    onTap: () {
                      draft.sportId = s.id;
                      onChanged();
                    },
                  ),
              ],
            ),
          ),
        ),
        ComposerField(
          label: l.classes_title_label,
          error: err(ClassDraftError.title),
          child: DabblerTextField(
            initialValue: draft.title,
            placeholder: l.classes_title_hint,
            onChanged: (v) {
              draft.title = v;
              onChanged();
            },
          ),
        ),
        ComposerField(
          label: l.classes_level,
          caption: l.classes_optional,
          child: Wrap(
            spacing: DabblerSpacing.space2,
            runSpacing: DabblerSpacing.space2,
            children: <Widget>[
              for (final lv in ClassLevel.values)
                DabblerChip(
                  label: classLevelLabel(l, lv.name)!,
                  selected: draft.level == lv,
                  onTap: () {
                    draft.level = draft.level == lv ? null : lv;
                    onChanged();
                  },
                ),
            ],
          ),
        ),
        ComposerField(
          label: l.classes_location,
          caption: locked ? l.classes_locked : null,
          error: err(ClassDraftError.location),
          child: composerLock(
            locked,
            DabblerListGroup(
              children: <Widget>[
                DabblerListRow(
                  leading: const DabblerIcon('location'),
                  title:
                      classPlaceLabel(l, draft.placeLabel) ??
                      l.classes_location_pick,
                  showChevron: !locked,
                  onTap: onPickPlace,
                ),
                if (!locked)
                  DabblerListRow(
                    key: mapRowKey,
                    leading: const DabblerIcon('map'),
                    title: l.classes_location_map,
                    showChevron: true,
                    onTap: onPickOnMap,
                  ),
              ],
            ),
          ),
        ),
        ComposerField(
          label: l.classes_description,
          caption: l.classes_optional,
          child: DabblerTextField(
            variant: DabblerTextFieldVariant.multiline,
            initialValue: draft.description,
            onChanged: (v) {
              draft.description = v;
              onChanged();
            },
          ),
        ),
      ],
    );
  }
}

/// Step 3: one date and time, or weekdays, start time, duration, start date
/// and the number of sessions with the computed last session.
class ClassScheduleStep extends StatelessWidget {
  const ClassScheduleStep({
    super.key,
    required this.draft,
    this.locked = false,
    required this.errors,
    required this.onChanged,
    required this.onPickDate,
    required this.onPickTime,
  });

  final ClassDraft draft;
  final List<ClassDraftError> errors;
  final VoidCallback onChanged;
  final VoidCallback onPickDate;
  final VoidCallback onPickTime;

  /// Editing a course: its schedule is fixed.
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    String? err(ClassDraftError e) =>
        errors.contains(e) ? classDraftErrorText(l, e) : null;
    final m = draft.startMinutes;
    final time = m == null
        ? l.classes_choose
        : classTime(context, DateTime(2024, 1, 1, m ~/ 60, m % 60));
    final date = draft.date == null
        ? l.classes_choose
        : classDay(context, draft.date!);
    final last = draft.isCourse ? draft.lastSession() : null;
    Widget row(String label, String value, VoidCallback onTap, String icon) =>
        DabblerListRow(
          leading: DabblerIcon(icon),
          overline: label,
          title: value,
          showChevron: true,
          onTap: onTap,
        );
    final Widget form = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (draft.isCourse)
          ComposerField(
            label: l.classes_weekdays,
            caption: locked ? l.classes_locked : null,
            error: err(ClassDraftError.weekdays),
            child: Wrap(
              spacing: DabblerSpacing.space2,
              runSpacing: DabblerSpacing.space2,
              children: <Widget>[
                for (var d = 1; d <= 7; d++)
                  DabblerChip(
                    label: classWeekday(context, d),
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
        ComposerField(
          label: draft.isCourse ? l.classes_start_date : l.classes_date,
          error:
              err(ClassDraftError.date) ??
              err(ClassDraftError.time) ??
              err(ClassDraftError.startInPast),
          child: DabblerListGroup(
            children: <Widget>[
              row(
                draft.isCourse ? l.classes_start_date : l.classes_date,
                date,
                onPickDate,
                'calendar-1',
              ),
              row(l.classes_start_time, time, onPickTime, 'clock'),
            ],
          ),
        ),
        ComposerField(
          label: l.classes_duration,
          child: Wrap(
            spacing: DabblerSpacing.space2,
            runSpacing: DabblerSpacing.space2,
            children: <Widget>[
              for (final mins in ClassTiming.durationChoices)
                DabblerChip(
                  label: l.classes_duration_min(mins),
                  selected: draft.durationMinutes == mins,
                  onTap: () {
                    draft.durationMinutes = mins;
                    onChanged();
                  },
                ),
            ],
          ),
        ),
        if (draft.isCourse)
          ComposerField(
            label: l.classes_session_count,
            error: err(ClassDraftError.sessions),
            caption: last == null
                ? null
                : l.classes_last_session(classShortDay(context, last)),
            child: DabblerStepper(
              value: draft.sessionCount,
              min: 1,
              max: 104,
              onChanged: (v) {
                draft.sessionCount = v;
                onChanged();
              },
            ),
          ),
      ],
    );
    return composerLock(locked, form);
  }
}

/// Step 4: capacity, booking mode (course) and prices.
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
    ) => ComposerField(
      label: label,
      error: err(e),
      child: DabblerTextField(
        initialValue: value == null ? '' : classAmount(value),
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onChanged: (v) {
          set(double.tryParse(v.trim()));
          onChanged();
        },
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ComposerField(
          label: l.classes_capacity,
          error: err(ClassDraftError.capacity),
          child: DabblerStepper(
            value: draft.capacity,
            min: 1,
            max: 500,
            onChanged: (v) {
              draft.capacity = v;
              onChanged();
            },
          ),
        ),
        if (draft.isCourse)
          ComposerField(
            label: l.classes_booking_mode,
            caption: modeLocked ? l.classes_locked : null,
            child: composerLock(
              modeLocked,
              Column(
                spacing: DabblerSpacing.space2,
                children: <Widget>[
                  for (final m in CourseBookingMode.values)
                    DabblerSelectableCard(
                      title: classModeLabel(l, m),
                      selected: draft.bookingMode == m,
                      onChanged: (_) {
                        draft.bookingMode = m;
                        onChanged();
                      },
                    ),
                ],
              ),
            ),
          ),
        if (!draft.isCourse && !priceLocked)
          price(
            l.classes_price,
            draft.priceAed,
            (v) => draft.priceAed = v,
            ClassDraftError.price,
          ),
        if (draft.isCourse && draft.bookingMode.allowsCourse)
          price(
            l.classes_course_price,
            draft.coursePriceAed,
            (v) => draft.coursePriceAed = v,
            ClassDraftError.coursePrice,
          ),
        if (draft.isCourse && draft.bookingMode.allowsDropIn)
          price(
            l.classes_dropin_price,
            draft.dropInPriceAed,
            (v) => draft.dropInPriceAed = v,
            ClassDraftError.dropInPrice,
          ),
        DabblerText(
          l.classes_pay_note_partner,
          style: DabblerType.footnote,
          tone: DabblerTextTone.secondary,
        ),
      ],
    );
  }
}
