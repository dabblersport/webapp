import 'package:dabbler/features/classes/data/class_failures.dart';
import 'package:dabbler/core/utils/clock_format.dart';
import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/core/feedback/page_toast.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../domain/class_draft.dart';
import '../../domain/class_models.dart';

/// True when the viewer reads Arabic.
bool classesArabic(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'ar';

/// The language alone: a region such as `ar-EG` would switch intl to
/// Arabic-Indic digits, and the app shows Western digits in Arabic, as games
/// and meetups do.
String classesLocale(BuildContext context) =>
    Localizations.localeOf(context).languageCode;

/// Arabic-Indic and Eastern Arabic-Indic digits as Western digits, Monday
/// spelled as the design writes it (intl's `الاثنين` is the frames'
/// `الإثنين`, 1A, 2A, 3A, 7A), and intl's narrow no-break space (U+202F,
/// "6:00\u202FPM") as the plain space the frames write ("6:00 PM").
String classWesternDigits(String s) => _digits(
  s,
).replaceAll('الاثنين', 'الإثنين').replaceAll(kNarrowNoBreakSpace, ' ');

/// U+202F, which intl 0.19+ puts between a time and its AM/PM marker.
const String kNarrowNoBreakSpace = '\u202F';

String _digits(String s) {
  final b = StringBuffer();
  for (final c in s.runes) {
    if (c >= 0x0660 && c <= 0x0669) {
      b.writeCharCode(0x30 + c - 0x0660);
    } else if (c >= 0x06F0 && c <= 0x06F9) {
      b.writeCharCode(0x30 + c - 0x06F0);
    } else {
      b.writeCharCode(c);
    }
  }
  return b.toString();
}

String _fmt(DateFormat f, DateTime at) => classWesternDigits(f.format(at));

/// `6:00 PM` / `6:00 م`. [at] is a class-zone wall time (see `ClassZone`).
String classTime(BuildContext context, DateTime at) => _fmt(
  clockFormat(classesLocale(context), use24h: use24HourClock(context)),
  at,
);

/// `Mon 5 Jan`.
String classDay(BuildContext context, DateTime at) =>
    _fmt(DateFormat('EEE d MMM', classesLocale(context)), at);

/// `5 Jan`.
String classShortDay(BuildContext context, DateTime at) =>
    _fmt(DateFormat('d MMM', classesLocale(context)), at);

/// The group heading of a day in the list: Today · Mon 5 Jan, Tomorrow ·
/// ..., or the day.
String classDayHeading(BuildContext context, DateTime at, DateTime now) {
  final l = AppLocalizations.of(context);
  final day = classDay(context, at);
  final diff = DateTime(
    at.year,
    at.month,
    at.day,
  ).difference(DateTime(now.year, now.month, now.day)).inDays;
  if (diff == 0) return l.classes_today(day);
  if (diff == 1) return l.classes_tomorrow(day);
  return day;
}

/// A price without trailing zeros: 60, 62.5.
String classAmount(double v) =>
    v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

/// `AED 60` / `60 د.إ`; a price of 0 reads "Free" / "مجاني".
String classPrice(AppLocalizations l, double v) =>
    v == 0 ? l.listing_free : l.listing_price_aed(classAmount(v));

String? classLevelLabel(AppLocalizations l, String? level) =>
    switch (ClassLevel.parse(level)) {
      ClassLevel.beginner => l.classes_level_beginner,
      ClassLevel.intermediate => l.classes_level_intermediate,
      ClassLevel.advanced => l.classes_level_advanced,
      null => null,
    };

String classModeLabel(AppLocalizations l, CourseBookingMode m) => switch (m) {
  CourseBookingMode.courseOnly => l.classes_course_only,
  CourseBookingMode.dropInOnly => l.classes_dropin_only,
  CourseBookingMode.both => l.classes_course_or_dropin,
};

/// Short weekday names of ISO days (1 = Monday), in the viewer's language.
String classWeekday(BuildContext context, int isoDay) {
  // 2024-01-01 is a Monday.
  final d = DateTime(2024, 1, isoDay);
  return classWesternDigits(DateFormat.E(classesLocale(context)).format(d));
}

/// `Mon & Wed`, joined with the locale's list separator.
String classWeekdays(BuildContext context, List<int> days) {
  final sorted = [...days]..sort();
  final names = [for (final d in sorted) classWeekday(context, d)];
  return names.join(classesArabic(context) ? ' و' : ' & ');
}

/// The copy for a failure a class RPC raised; [course] when it was the whole
/// course.
String classErrorText(
  AppLocalizations l,
  Failure f, {
  bool course = false,
}) => switch (f.code ?? f.message) {
  ClassFailures.minAgeCode => switch (f.details?[ClassFailures.minAgeCode]) {
    final int age when course => l.classes_err_course_min_age(age),
    final int age => l.classes_err_min_age(age),
    _ => l.classes_err_under_min_age,
  },
  'not_authenticated' => l.classes_err_not_authenticated,
  'profile_not_owned' => l.classes_err_profile_not_owned,
  'not_partner' => l.classes_err_not_partner,
  'not_player' => l.classes_err_not_player,
  'not_owner' => l.classes_err_not_owner,
  'sport_not_active' => l.classes_err_sport_not_active,
  'invalid_level' => l.classes_err_invalid_level,
  'location_venue_space_or_pin' => l.classes_err_location_venue_space_or_pin,
  'venue_space_not_found' => l.classes_err_venue_space_not_found,
  'start_in_past' => l.classes_err_start_in_past,
  'price_is_on_course' => l.classes_err_price_is_on_course,
  'reason_too_long' => l.classes_err_reason_too_long,
  'capacity_below_booked' => l.classes_err_capacity_below_booked,
  'cancelled' => l.classes_err_cancelled,
  'started' => l.classes_err_started,
  'own_class' => l.classes_err_own_class,
  'course_only' => l.classes_err_course_only,
  'drop_in_only' => l.classes_err_drop_in_only,
  'no_future_sessions' => l.classes_err_no_future_sessions,
  'too_late_to_leave' => l.classes_err_too_late_to_leave,
  'not_booked' => l.classes_err_not_booked,
  'not_on_waitlist' => l.classes_err_not_on_waitlist,
  'not_found' => l.classes_err_not_found,
  'class_full' => l.classes_err_class_full,
  'frozen' => l.classes_err_frozen,
  'banned' => l.classes_err_banned,
  'blocked' => l.classes_err_blocked,
  _ => l.classes_err_generic,
};

/// Where a Classes toast sits: on the page margin (`left:18px;right:18px`,
/// design 7D) and, on a screen with a pinned action bar, [above] that bar
/// (the widget under [above]'s key) by [DabblerSpacing.space4] rather than
/// over it.
({double gutter, double? bottom}) classToastPlacement(
  BuildContext context, {
  GlobalKey? above,
}) {
  final at = above?.currentContext;
  // On a wide window the bar stands in the card beside the content.
  final carded =
      at?.getInheritedWidgetOfExactType<DabblerActionCardScope>() != null;
  final bar = carded ? null : at?.findRenderObject();
  double? bottom;
  if (bar is RenderBox && bar.attached && bar.hasSize) {
    final top = bar.localToGlobal(Offset.zero).dy;
    final screen = MediaQuery.sizeOf(context).height;
    if (top < screen) bottom = screen - top + DabblerSpacing.space4;
  }
  return (gutter: DabblerSpacing.space6, bottom: bottom);
}

/// Shows a toast placed [above] a pinned bar only once that bar has its
/// final height: after [fresh] (the screen's refreshed data, read again after
/// an action) lands and the frame that rebuilds the bar with it is laid out.
/// Measured earlier, a booked bar with its status line shrinks under the
/// toast and leaves it floating (KAN-1093 QA round 4, A1).
Future<void> classToastAfterRefresh(
  Future<Object?> fresh,
  bool Function() mounted,
  VoidCallback show,
) async {
  try {
    await fresh;
  } catch (_) {}
  final binding = SchedulerBinding.instance;
  binding.addPostFrameCallback((_) {
    if (mounted()) show();
  });
  binding.scheduleFrame();
}

DabblerToastSpec _classSpec(
  BuildContext context,
  String message,
  DabblerToastTone tone, {
  GlobalKey? above,
  DabblerToastAction? action,
}) {
  final at = classToastPlacement(context, above: above);
  return DabblerToastSpec(
    message: message,
    tone: tone,
    action: action,
    gutter: at.gutter,
    bottom: at.bottom,
    // 7D writes one size for both scripts.
    drawnSize: true,
  );
}

/// Shows [message] as a toast; an error toast unless [error] is false.
/// [above] is the key of the screen's pinned action bar, if it has one.
void classToast(
  BuildContext context,
  String message, {
  bool error = true,
  GlobalKey? above,
}) => DabblerToastProvider.maybeOf(context)?.show(
  _classSpec(
    context,
    message,
    error ? DabblerToastTone.error : DabblerToastTone.success,
    above: above,
  ),
);

/// 7D: "You left {class}" with Undo, a neutral toast.
void classLeftToast(
  BuildContext context,
  String message, {
  VoidCallback? onUndo,
  GlobalKey? above,
}) => showPageToast(
  context,
  _classSpec(
    context,
    message,
    DabblerToastTone.neutral,
    above: above,
    action: onUndo == null
        ? null
        : DabblerToastAction(
            label: AppLocalizations.of(context).classes_undo,
            onPressed: onUndo,
          ),
  ),
);

/// A 7D toast in [tone].
void classToneToast(
  BuildContext context,
  String message,
  DabblerToastTone tone, {
  GlobalKey? above,
}) => DabblerToastProvider.maybeOf(
  context,
)?.show(_classSpec(context, message, tone, above: above));

/// The stored label of a pin dropped on the map with no place name, in either
/// language (the composer saved it in the creator's language).
const Set<String> _pinnedLabels = <String>{
  'Selected location',
  'الموقع المحدد',
};

/// [label] for display: a map pin with no place name reads in the viewer's
/// language; any other label is shown as stored.
String? classPlaceLabel(AppLocalizations l, String? label) {
  if (label == null) return null;
  return _pinnedLabels.contains(label.trim())
      ? l.location_point_selected
      : label;
}
