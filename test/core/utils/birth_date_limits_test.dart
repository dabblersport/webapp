// KAN-1121: birth-date pickers count calendar years, not days.
import 'dart:io';

import 'package:dabbler/core/utils/birth_date_limits.dart';
import 'package:dabbler/core/utils/constants.dart';
import 'package:dabbler/features/auth_onboarding/presentation/providers/onboarding_data_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('exactly 16 years ago today is the last date offered', () {
    final now = DateTime(2026, 12, 29, 15, 30);
    expect(BirthDateLimits.latest(now), DateTime(2010, 12, 29));
    expect(BirthDateLimits.ageOn(DateTime(2010, 12, 29), now), 16);
    expect(BirthDateLimits.ageOn(DateTime(2010, 12, 30), now), 15);
  });

  test('the first date offered is the oldest one still at the maximum age', () {
    final now = DateTime(2026, 12, 29, 15, 30);
    expect(BirthDateLimits.earliest(now), DateTime(1925, 12, 30));
    expect(BirthDateLimits.ageOn(DateTime(1925, 12, 30), now), 100);
    expect(BirthDateLimits.ageOn(DateTime(1925, 12, 29), now), 101);
  });

  test('29 February: today, and as a birth date', () {
    final leap = DateTime(2028, 2, 29);
    expect(BirthDateLimits.latest(leap), DateTime(2012, 2, 29));
    expect(BirthDateLimits.earliest(leap), DateTime(1927, 3));
    // Born 29 February 2012, a year with no 29 February later: a year older on
    // 1 March, not the day before.
    final born = DateTime(2012, 2, 29);
    expect(BirthDateLimits.ageOn(born, DateTime(2029, 2, 28)), 16);
    expect(BirthDateLimits.ageOn(born, DateTime(2029, 3)), 17);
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

  test('the youngest age is one constant, 16 today', () {
    expect(AppConstants.minAge, 16);
    expect(
      RegistrationOnboardingData(email: 'a@b.c', age: 15).hasUserInfo,
      isFalse,
    );
    expect(
      RegistrationOnboardingData(email: 'a@b.c', age: 16).hasUserInfo,
      isTrue,
    );
    // Both screens with a birth-date picker take their limits from it.
    for (final screen in <String>[
      'lib/features/auth_onboarding/presentation/screens/create_user_information.dart',
      'lib/features/profile/presentation/screens/profile_edit_screen.dart',
    ]) {
      final source = File(screen).readAsStringSync();
      expect(source, contains('BirthDateLimits.latest('), reason: screen);
      expect(source, isNot(matches(RegExp(r'\b1[368]\b'))), reason: screen);
    }
  });
}
