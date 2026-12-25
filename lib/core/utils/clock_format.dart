// KAN-1096: the one place a clock time is turned into text. Every surface
// follows Settings > Time format through `MediaQuery.alwaysUse24HourFormat`,
// which the app root sets from the choice (`applyHourFormat`).
//
// Code without a BuildContext takes `use24h` from its caller; there is no
// global. `test/core/utils/clock_format_guard_test.dart` fails on a new direct
// `DateFormat.jm` / `add_jm` / `'h:mm a'` outside this file.

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show DateFormat;

/// Whether [context]'s clock reads 18:05 rather than 6:05 PM.
bool use24HourClock(BuildContext context) =>
    MediaQuery.maybeAlwaysUse24HourFormatOf(context) ?? false;

/// The locale's clock time: `18:05`, or `6:05 PM` / `6:05 م`, Western digits
/// (`ar`'s symbols carry Arabic-Indic ones once the app's localizations load).
DateFormat clockFormat(String? locale, {required bool use24h}) =>
    (use24h ? DateFormat.Hm(locale) : DateFormat.jm(locale))
      ..useNativeDigits = false;

/// The clock part of a hand-written `DateFormat` pattern.
String clockPattern({required bool use24h}) => use24h ? 'HH:mm' : 'h:mm a';

/// [t]'s clock time in [context]'s locale and time format, Western digits.
String localeClock(BuildContext context, DateTime t) => clockFormat(
  Localizations.localeOf(context).toLanguageTag(),
  use24h: use24HourClock(context),
).format(t);

/// [localeClock] with a plain space before AM/PM, for lines written with one.
String plainClock(BuildContext context, DateTime t) =>
    localeClock(context, t).replaceAll('\u202F', ' ');

/// [t] as a stored `HH:mm`.
String toHm(DateTime t) => DateFormat.Hm('en').format(t);

/// A stored `HH:mm` as a [DateTime] (the date is meaningless).
DateTime parseHm(String hhmm) => DateFormat.Hm().parse(hhmm);

/// [clockFromHm] in [context]'s locale and time format.
String localeClockFromHm(BuildContext context, String hhmm) => clockFromHm(
  hhmm,
  locale: Localizations.localeOf(context).toLanguageTag(),
  use24h: use24HourClock(context),
);

/// A stored `HH:mm` for display (`6:05 PM`, plain space); anything else is
/// returned as it is.
String clockFromHm(String hhmm, {String? locale, required bool use24h}) {
  final t = DateFormat.Hm().tryParse(hhmm);
  return t == null
      ? hhmm
      : (DateFormat(
          clockPattern(use24h: use24h),
          locale,
        )..useNativeDigits = false).format(t);
}

extension ClockDateFormat on DateFormat {
  /// This date followed by the clock time, Western digits.
  DateFormat addClock({required bool use24h}) =>
      (use24h ? add_Hm() : add_jm())..useNativeDigits = false;
}
