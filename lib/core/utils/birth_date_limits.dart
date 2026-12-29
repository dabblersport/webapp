import 'package:dabbler/core/utils/constants.dart';

/// Calendar-year arithmetic for every birth-date picker and age check, so the
/// dates a sheet offers and the ages a screen accepts always agree.
abstract final class BirthDateLimits {
  /// Whole years lived by someone born on [birth], on the day [now].
  static int ageOn(DateTime birth, DateTime now) {
    final hadBirthday =
        now.month > birth.month ||
        (now.month == birth.month && now.day >= birth.day);
    return now.year - birth.year - (hadBirthday ? 0 : 1);
  }

  /// The latest birth date a picker offers: [AppConstants.minAge] today.
  static DateTime latest(DateTime now) =>
      _yearsBefore(now, AppConstants.minAge);

  /// The earliest birth date a picker offers: the oldest person who is still
  /// [AppConstants.maxAge] today, the day after the one turning a year older.
  static DateTime earliest(DateTime now) {
    final tooOld = _yearsBefore(now, AppConstants.maxAge + 1);
    return DateTime(tooOld.year, tooOld.month, tooOld.day + 1);
  }

  /// The same day [years] earlier; 29 February becomes 28 February in a year
  /// without one (1 March would be a day short of [years]).
  static DateTime _yearsBefore(DateTime now, int years) {
    final year = now.year - years;
    final lastDay = DateTime(year, now.month + 1, 0).day;
    return DateTime(year, now.month, now.day > lastDay ? lastDay : now.day);
  }
}
