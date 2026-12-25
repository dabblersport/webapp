import 'package:dabbler/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../domain/class_draft.dart';
import '../../domain/class_models.dart';
import 'class_formatters.dart';

/// The copy of the creation flow (Creation design, class flow 2-7), built
/// from the draft. Every string comes from the ARB; this only fills them.

/// The sport in the viewer's language ("Padel", "بادل").
String classCreateSport(BuildContext context, ClassSport? sport) =>
    sport?.name(classesArabic(context)) ?? '';

/// The small label over each title from the Place step on: "Padel class",
/// "دورة بادل".
String classCreateLabel(BuildContext context, ClassDraft d) {
  final l = AppLocalizations.of(context);
  final sport = classCreateSport(context, d.sport);
  return d.isCourse
      ? l.class_create_label_course(sport)
      : l.class_create_label_class(sport);
}

/// The date strip and weekday circles' short day: "Mon", "إث".
String classCreateWeekday(AppLocalizations l, int isoDay) => switch (isoDay) {
  1 => l.class_create_wd_1,
  2 => l.class_create_wd_2,
  3 => l.class_create_wd_3,
  4 => l.class_create_wd_4,
  5 => l.class_create_wd_5,
  6 => l.class_create_wd_6,
  _ => l.class_create_wd_7,
};

/// The description's days: "Mondays", "الإثنين".
String classCreateDays(AppLocalizations l, int isoDay) => switch (isoDay) {
  1 => l.class_create_days_1,
  2 => l.class_create_days_2,
  3 => l.class_create_days_3,
  4 => l.class_create_days_4,
  5 => l.class_create_days_5,
  6 => l.class_create_days_6,
  _ => l.class_create_days_7,
};

/// "Mon, Wed and Fri", "الإثنين والأربعاء والجمعة".
String classCreateList(AppLocalizations l, List<String> items) {
  if (items.isEmpty) return '';
  if (items.length == 1) return items.single;
  final rest = items.sublist(0, items.length - 1).join(l.class_create_list_sep);
  return l.class_create_list_last(rest, items.last);
}

List<int> _sorted(Set<int> days) => days.toList()..sort();

/// The course's days as the summary writes them: "Mon and Wed" in English,
/// "الإثنين والأربعاء" in Arabic.
String classCreateCourseDays(BuildContext context, ClassDraft d) {
  final l = AppLocalizations.of(context);
  final ar = classesArabic(context);
  return classCreateList(l, [
    for (final day in _sorted(d.weekdays))
      ar ? classCreateDays(l, day) : classCreateWeekday(l, day),
  ]);
}

/// A minute of the day as `6:00 PM` / `6:00 م`.
String classCreateTime(BuildContext context, int minutes) =>
    classTime(context, DateTime(2024, 1, 1, minutes ~/ 60, minutes % 60));

/// "5 to 28 Jan", "من 5 إلى 28 يناير": the first and last course session.
String? classCreateRange(BuildContext context, ClassDraft d) {
  final first = d.firstSession();
  final last = d.lastSession();
  if (first == null || last == null) return null;
  final sameMonth = first.year == last.year && first.month == last.month;
  return AppLocalizations.of(context).class_create_range(
    sameMonth ? '${first.day}' : classShortDay(context, first),
    classShortDay(context, last),
  );
}

/// The Schedule card's title: "Mon 5 Jan, 6:00 PM" or "Mon and Wed, 6:00
/// PM".
String classCreateWhen(BuildContext context, ClassDraft d) {
  final l = AppLocalizations.of(context);
  final m = d.startMinutes;
  final time = m == null ? '' : classCreateTime(context, m);
  if (d.isCourse) {
    return l.class_create_pair(classCreateCourseDays(context, d), time);
  }
  final date = d.date;
  return date == null
      ? time
      : l.class_create_pair(classDay(context, date), time);
}

/// The Schedule card's line: "One session, 60 min" or "8 sessions, 5 to 28
/// Jan".
String classCreateWhenLine(BuildContext context, ClassDraft d) {
  final l = AppLocalizations.of(context);
  if (!d.isCourse) return l.class_create_one_session(d.durationMinutes);
  final count = l.class_create_sessions_count(d.sessionCount);
  final range = classCreateRange(context, d);
  return range == null ? count : l.class_create_pair(count, range);
}

/// The review's Schedule value: "Mon 5 Jan, 6:00 PM, 60 min".
String classCreateScheduleValue(BuildContext context, ClassDraft d) =>
    AppLocalizations.of(context).class_create_pair(
      classCreateWhen(context, d),
      AppLocalizations.of(context).classes_duration_min(d.durationMinutes),
    );

/// The review's Players value: "Up to 12, waitlist on".
String classCreatePlayersValue(AppLocalizations l, ClassDraft d) =>
    d.waitlistWhenFull
    ? l.class_create_up_to_waitlist(d.capacity)
    : l.class_create_up_to(d.capacity);

/// The review's Price value: "AED 60 per player" or "AED 400 course, AED 50
/// session"; "Free" when every price it offers is 0.
String classCreatePriceValue(AppLocalizations l, ClassDraft d) {
  if (!d.isCourse) {
    final p = d.priceAed;
    if (p == null) return '';
    return p == 0
        ? classPrice(l, p)
        : l.class_create_price_player_value(classAmount(p));
  }
  final c = d.coursePriceAed;
  final s = d.dropInPriceAed;
  final mode = d.bookingMode;
  if ((!mode.allowsCourse || c == 0) && (!mode.allowsDropIn || s == 0)) {
    return classPrice(l, 0);
  }
  final course = c == null
      ? null
      : l.class_create_price_course_value(classAmount(c));
  final session = s == null
      ? null
      : l.class_create_price_session_value(classAmount(s));
  return switch (mode) {
    CourseBookingMode.courseOnly => course ?? '',
    CourseBookingMode.dropInOnly => session ?? '',
    CourseBookingMode.both =>
      course == null || session == null
          ? (course ?? session ?? '')
          : l.class_create_pair(course, session),
  };
}

/// "for beginners", "للمبتدئين"; null without a level.
String? classCreateLevelPhrase(AppLocalizations l, ClassLevel? level) =>
    switch (level) {
      ClassLevel.beginner => l.class_create_lvl_beginner,
      ClassLevel.intermediate => l.class_create_lvl_intermediate,
      ClassLevel.advanced => l.class_create_lvl_advanced,
      null => null,
    };

/// The names "Suggest another" walks through, the first one shown first:
/// "Padel class for beginners", "Padel class at Padel Pro JLT", "Padel
/// class with Coach Karim".
List<String> classCreateNameSuggestions(
  BuildContext context,
  ClassDraft d, {
  String? hostName,
}) {
  final l = AppLocalizations.of(context);
  final sport = classCreateSport(context, d.sport);
  final level = classCreateLevelPhrase(l, d.level);
  final place = classPlaceLabel(l, d.placeLabel);
  final host = hostName?.trim();
  final out = <String>[
    if (level != null)
      d.isCourse
          ? l.class_create_name_level_course(sport, level)
          : l.class_create_name_level_class(sport, level),
    if (level == null)
      d.isCourse
          ? l.class_create_label_course(sport)
          : l.class_create_label_class(sport),
    if (place != null && place.isNotEmpty)
      d.isCourse
          ? l.class_create_name_at_course(sport, place)
          : l.class_create_name_at_class(sport, place),
    if (host != null && host.isNotEmpty)
      d.isCourse
          ? l.class_create_name_with_course(sport, host)
          : l.class_create_name_with_class(sport, host),
  ];
  return [
    for (final n in out)
      n.length > ClassDraft.maxTitle ? n.substring(0, ClassDraft.maxTitle) : n,
  ];
}

/// The suggested description (class flow 6).
String classCreateDescription(BuildContext context, ClassDraft d) {
  final l = AppLocalizations.of(context);
  final ar = classesArabic(context);
  final name = classCreateSport(context, d.sport);
  // English sets the sport mid-sentence in lower case ("a padel class").
  final sport = ar ? name : name.toLowerCase();
  final phrase = classCreateLevelPhrase(l, d.level);
  final level = phrase == null ? '' : ' $phrase';
  final place = classPlaceLabel(l, d.placeLabel) ?? '';
  final m = d.startMinutes;
  final time = m == null ? '' : classCreateTime(context, m);
  final players = l.classes_players_count(d.capacity);
  if (!d.isCourse) {
    final date = d.date;
    return l.class_create_desc_class(
      d.durationMinutes,
      sport,
      level,
      place,
      date == null ? '' : classDay(context, date),
      time,
      players,
    );
  }
  return l.class_create_desc_course(
    l.class_create_desc_sessions(d.sessionCount, sport),
    level,
    place,
    classCreateList(l, [
      for (final day in _sorted(d.weekdays)) classCreateDays(l, day),
    ]),
    time,
    classCreateRange(context, d) ?? '',
    players,
  );
}

/// "January", "يناير": the month link over the date strip.
String classCreateMonth(BuildContext context, DateTime d) =>
    classWesternDigits(DateFormat('MMMM', classesLocale(context)).format(d));

/// Each step's title (Creation design).
String classCreateStepTitle(AppLocalizations l, int step) => switch (step) {
  ClassStep.sport => l.class_create_choose_sport,
  ClassStep.type => l.class_create_choose_type,
  ClassStep.place => l.class_create_place_level,
  ClassStep.schedule => l.class_create_schedule,
  ClassStep.price => l.class_create_spots_price,
  ClassStep.name => l.class_create_name_desc,
  _ => l.class_create_review,
};

/// The line over Continue: "Next: type" .. "Next: review"; none on Review.
String? classCreateStepHint(AppLocalizations l, int step) => switch (step) {
  ClassStep.sport => l.class_create_next_type,
  ClassStep.type => l.class_create_next_place,
  ClassStep.place => l.class_create_next_schedule,
  ClassStep.schedule => l.class_create_next_price,
  ClassStep.price => l.class_create_next_name,
  ClassStep.name => l.class_create_next_review,
  _ => null,
};

/// Why Continue is disabled, in place of the next-step line.
String classCreateErrorText(AppLocalizations l, ClassDraftError e) =>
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
      ClassDraftError.dropInPrice => l.class_create_enter_price_continue,
    };
