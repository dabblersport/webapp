import 'package:dabbler/core/constants/timing/class_timing.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

import '../../domain/class_draft.dart';
import 'class_create_art.dart';
import 'class_create_copy.dart';
import 'class_create_host.dart';
import 'class_formatters.dart';

/// The first day of the date strip: today, or the chosen date when the
/// month picker went past the week.
DateTime classStripStart(ClassDraft d, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final date = d.date;
  if (date == null) return today;
  final day = DateTime(date.year, date.month, date.day);
  final last = DateTime(today.year, today.month, today.day + 6);
  return day.isBefore(today) || day.isAfter(last) ? day : today;
}

/// Class flow 4 · Schedule: the summary card, the date (a course's start
/// date), start time, duration and, for a course, the weekdays and
/// sessions.
List<Widget> classScheduleStep(BuildContext context, ClassCreateHost h) {
  final l = AppLocalizations.of(context);
  final d = h.draft;
  final course = d.isCourse;
  final locked = h.edit?.scheduleLocked ?? false;
  final start = classStripStart(d, h.now);
  final days = <DateTime>[
    for (var i = 0; i < ClassTiming.stripDays; i++)
      DateTime(start.year, start.month, start.day + i),
  ];
  final date = d.date;
  final chosenDay = date == null
      ? -1
      : days.indexWhere(
          (x) =>
              x.year == date.year && x.month == date.month && x.day == date.day,
        );
  final times = ClassTiming.startChoices;
  final durations = ClassTiming.durationChoices;

  void setDate(int i) => h.update(() {
    d.date = days[i];
    // A course repeats on its start day unless the partner chose days.
    if (course && d.weekdays.isEmpty) d.weekdays.add(days[i].weekday);
  });

  return <Widget>[
    DabblerArtworkHeroCard(
      key: const ValueKey<String>('class-create-when'),
      height: course
          ? DabblerArtworkHeroCard.scheduleCourseHeight
          : DabblerArtworkHeroCard.scheduleClassHeight,
      background: ClassCreateArt.ground(course: course),
      artwork: ClassCreateArt.illustration(course: course),
      placement: DabblerCreationArtwork.schedule(
        course: course,
        direction: Directionality.of(context),
      ),
      title: classCreateWhen(context, d),
      subtitle: classCreateWhenLine(context, d),
    ),
    DabblerCreationSection(
      label: course ? l.class_create_start_date : l.class_create_date,
      trailing: DabblerCreationLink(
        label: classCreateMonth(context, date ?? start),
        // The frame's `calendar` draws the dot grid, Iconsax `calendar-1`
        // here (`calendar` draws a dated page).
        icon: 'calendar-1',
        size: DabblerCreationLinkSize.small,
        onTap: locked ? null : h.pickDate,
      ),
      child: DabblerDateStrip(
        key: const ValueKey<String>('class-create-dates'),
        selectedIndex: chosenDay < 0 ? null : chosenDay,
        onSelected: locked ? null : setDate,
        days: <DabblerDateStripDay>[
          for (final x in days)
            DabblerDateStripDay(
              weekday: classCreateWeekday(l, x.weekday),
              day: '${x.day}',
              semanticLabel: classDay(context, x),
            ),
        ],
      ),
    ),
    DabblerCreationSection(
      label: l.class_create_start_time,
      child: DabblerPillChoices(
        key: const ValueKey<String>('class-create-times'),
        labels: <String>[for (final t in times) classCreateTime(context, t)],
        selectedIndex: d.startMinutes == null
            ? null
            : _indexOrNull(times.indexOf(d.startMinutes!)),
        onSelected: locked
            ? null
            : (i) => h.update(() => d.startMinutes = times[i]),
      ),
    ),
    DabblerCreationSection(
      label: l.class_create_duration,
      child: DabblerPillChoices(
        key: const ValueKey<String>('class-create-durations'),
        labels: <String>[for (final m in durations) l.classes_duration_min(m)],
        selectedIndex: _indexOrNull(durations.indexOf(d.durationMinutes)),
        onSelected: locked
            ? null
            : (i) => h.update(() => d.durationMinutes = durations[i]),
      ),
    ),
    if (course) ...<Widget>[
      DabblerCreationSection(
        label: l.class_create_repeats_on,
        child: DabblerWeekdayCircles(
          key: const ValueKey<String>('class-create-weekdays'),
          labels: <String>[
            for (var i = 1; i <= 7; i++) classCreateWeekday(l, i),
          ],
          semanticLabels: <String>[
            for (var i = 1; i <= 7; i++) classCreateDays(l, i),
          ],
          selected: <int>{for (final w in d.weekdays) w - 1},
          onChanged: locked
              ? null
              : (i, on) => h.update(
                  () => on ? d.weekdays.add(i + 1) : d.weekdays.remove(i + 1),
                ),
        ),
      ),
      DabblerCreationSettingsCard(
        rows: <Widget>[
          DabblerCreationSettingsRow.stepper(
            label: l.class_create_sessions,
            minHeight: DabblerCreationSettingsRow.standaloneMinHeight,
            verticalPadding:
                DabblerCreationSettingsRow.standaloneVerticalPadding,
            stepper: DabblerCountStepper(
              key: const ValueKey<String>('class-create-sessions'),
              value: '${d.sessionCount}',
              decrementLabel: l.class_create_fewer,
              incrementLabel: l.class_create_more,
              onDecrement: locked || d.sessionCount <= 1
                  ? null
                  : () => h.update(() => d.sessionCount--),
              onIncrement: locked || d.sessionCount >= ClassDraft.maxSessions
                  ? null
                  : () => h.update(() => d.sessionCount++),
            ),
          ),
        ],
      ),
    ],
  ];
}

int? _indexOrNull(int i) => i < 0 ? null : i;
