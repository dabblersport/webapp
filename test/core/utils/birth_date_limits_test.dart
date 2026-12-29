// KAN-1121: birth-date pickers count calendar years, not days.
import 'package:dabbler/core/utils/birth_date_limits.dart';
import 'package:dabbler/core/utils/constants.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('exactly 13 years ago today is the last date offered', () {
    final now = DateTime(2026, 12, 29, 15, 30);
    expect(BirthDateLimits.latest(now), DateTime(2013, 12, 29));
    expect(BirthDateLimits.ageOn(DateTime(2013, 12, 29), now), 13);
    expect(BirthDateLimits.ageOn(DateTime(2013, 12, 30), now), 12);
  });

  test('the first date offered is the oldest one still at the maximum age', () {
    final now = DateTime(2026, 12, 29, 15, 30);
    expect(BirthDateLimits.earliest(now), DateTime(1925, 12, 30));
    expect(BirthDateLimits.ageOn(DateTime(1925, 12, 30), now), 100);
    expect(BirthDateLimits.ageOn(DateTime(1925, 12, 29), now), 101);
  });

  test('29 February: today, and as a birth date', () {
    final leap = DateTime(2028, 2, 29);
    expect(BirthDateLimits.latest(leap), DateTime(2015, 2, 28));
    expect(BirthDateLimits.earliest(leap), DateTime(1927, 3));
    // Born 29 February 2012: 13 on 1 March 2025, not the day before.
    final born = DateTime(2012, 2, 29);
    expect(BirthDateLimits.ageOn(born, DateTime(2025, 2, 28)), 12);
    expect(BirthDateLimits.latest(DateTime(2025, 2, 28)).isBefore(born), true);
    expect(BirthDateLimits.latest(DateTime(2025, 3)).isBefore(born), false);
  });

  test('on every day of a leap cycle the limits agree with the age', () {
    for (
      var d = DateTime(2024);
      d.isBefore(DateTime(2029));
      d = DateTime(d.year, d.month, d.day + 1)
    ) {
      final last = BirthDateLimits.latest(d);
      final first = BirthDateLimits.earliest(d);
      DateTime next(DateTime t, int n) => DateTime(t.year, t.month, t.day + n);
      expect(BirthDateLimits.ageOn(last, d), AppConstants.minAge, reason: '$d');
      expect(
        BirthDateLimits.ageOn(next(last, 1), d),
        lessThan(AppConstants.minAge),
        reason: '$d',
      );
      expect(
        BirthDateLimits.ageOn(first, d),
        AppConstants.maxAge,
        reason: '$d',
      );
      expect(
        BirthDateLimits.ageOn(next(first, -1), d),
        greaterThan(AppConstants.maxAge),
        reason: '$d',
      );
    }
  });
}
