// KAN-1093 QA: `DabblerCalendar` draws Latin month and weekday names unless
// it is given the locale's own. These read them from intl's bundled date
// symbols, so they need no async initialisation.

import 'package:dabbler/core/utils/clock_format.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart'
    show DabblerType;
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart' show dateTimeSymbolMap;
import 'package:intl/date_symbols.dart';
import 'package:intl/intl.dart' show DateFormat;

/// The month and weekday labels `DabblerCalendar` takes for [context]'s
/// locale. English keeps the calendar's own labels (both null).
({List<String>? months, Map<int, String>? weekdays}) calendarLabelsOf(
  BuildContext context,
) => calendarLabelsFor(Localizations.localeOf(context).languageCode);

/// [calendarLabelsOf] for a language code.
({List<String>? months, Map<int, String>? weekdays}) calendarLabelsFor(
  String languageCode,
) {
  if (languageCode == 'en') return (months: null, weekdays: null);
  final symbols = dateTimeSymbolMap()[languageCode];
  if (symbols is! DateSymbols) return (months: null, weekdays: null);
  // intl lists weekdays Sunday first; DateTime.weekday is 1 = Monday, 7 = Sunday.
  final narrow = symbols.STANDALONENARROWWEEKDAYS;
  return (
    months: <String>['', ...symbols.STANDALONEMONTHS],
    weekdays: <int, String>{
      for (var d = DateTime.monday; d <= DateTime.sunday; d++)
        d: narrow[d % DateTime.daysPerWeek],
    },
  );
}

/// KAN-1094: the calendar's screen-reader month arrows and its Cancel /
/// Confirm, in the viewer's language (the design system defaults to English).
({String previous, String next, String cancel, String confirm})
calendarActionLabelsOf(BuildContext context) {
  final l = AppLocalizations.of(context);
  return (
    previous: l.calendar_previous_month,
    next: l.calendar_next_month,
    cancel: l.composer_cancel,
    confirm: l.composer_confirm,
  );
}

/// KAN-1094: `DabblerPageDots`' "Page n of m", localised, Western digits.
String pageDotLabelOf(BuildContext context, int index, int count) =>
    AppLocalizations.of(
      context,
    ).page_dots_label(toWestern('${index + 1}'), toWestern('$count'));

/// KAN-1094: a composer time chip in the viewer's locale ("6:00 ص" in Arabic,
/// "06:00" in 24-hour format),
/// Western digits, as the game cards and check-in show times.
String localeTimeChip(BuildContext context, TimeOfDay time) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  final at = DateTime(2000, 1, 1, time.hour, time.minute);
  return plainTimeSpaces(
    toWestern(clockFormat(locale, use24h: use24HourClock(context)).format(at)),
  );
}

/// intl's narrow no-break space (U+202F) before AM/PM as the plain space the
/// designs write: "6:00 PM", not "6:00\u202FPM" (KAN-1093 Q12).
String plainTimeSpaces(String s) => s.replaceAll('\u202F', ' ');

/// KAN-1095: the meridiem markers [localeTimeChip] prints ("ص"/"م" in
/// Arabic, "AM"/"PM" in English), from the same `intl` symbols.
({String am, String pm}) localeMeridiem(BuildContext context) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  final ampms = DateFormat.d(locale).dateSymbols.AMPMS;
  return (am: ampms[0], pm: ampms[1]);
}

/// KAN-1094: a composer date chip ("Dec 24" / "24 ديسمبر") in the viewer's
/// locale with Western digits, matching the calendar grid and the cards.
String localeDateChip(BuildContext context, DateTime date) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  return toWestern(DateFormat.MMMd(locale).format(date));
}

/// Western digits, the app's rule for numbers on cards and calendars.
String toWestern(String s) => DabblerType.toWesternDigits(s);
