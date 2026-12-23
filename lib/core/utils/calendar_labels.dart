// KAN-1093 QA: `DabblerCalendar` draws Latin month and weekday names unless
// it is given the locale's own. These read them from intl's bundled date
// symbols, so they need no async initialisation.

import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart' show dateTimeSymbolMap;
import 'package:intl/date_symbols.dart';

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
