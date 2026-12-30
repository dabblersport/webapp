// KAN-1124: the birth-date sheet offers only dates inside the limits, so what
// Confirm returns is always the date that was highlighted.
import 'package:dabbler/features/auth_onboarding/presentation/widgets/birth_date_sheet.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';

void main() {
  final first = DateTime(1925, 12, 31);
  final last = DateTime(2010, 12, 5);
  DateTime? picked;
  var closed = false;

  Future<void> open(WidgetTester tester, DateTime? initial) async {
    picked = null;
    closed = false;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: DabblerDesignSystemTheme.withTokens(renderThemeBase()),
        home: Builder(
          builder: (context) => DabblerButton(
            label: 'open',
            onPressed: () async {
              picked = await showBirthDateSheet(
                context: context,
                initialDate: initial,
                firstDate: first,
                lastDate: last,
              );
              closed = true;
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  DabblerDateColumns columns(WidgetTester tester) =>
      tester.widget(find.byType(DabblerDateColumns));

  Future<void> choose(
    WidgetTester tester, {
    int? day,
    int? month,
    int? year,
  }) async {
    if (day != null) columns(tester).onDayChanged!(day);
    if (month != null) columns(tester).onMonthChanged!(month);
    if (year != null) columns(tester).onYearChanged!(year);
    await tester.pump();
  }

  testWidgets('the limit month offers no day after the limit', (tester) async {
    await open(tester, DateTime(2010, 12, 5));
    expect(find.text('5'), findsOneWidget);
    expect(find.text('6'), findsNothing);
    await tester.tap(find.text('4'));
    await tester.pump();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(picked, DateTime(2010, 12, 4));
  });

  testWidgets('a day the limit rules out is cleared, not changed', (
    tester,
  ) async {
    await open(tester, DateTime(2009, 12, 20));
    await choose(tester, year: 2010);
    expect(columns(tester).day, isNull);
    expect(columns(tester).month, 12);
    // Nothing to confirm until a day is chosen again.
    expect(find.text('Confirm'), findsNothing);
    await choose(tester, day: 5);
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(picked, DateTime(2010, 12, 5));
  });

  testWidgets('31 is cleared by a month without it', (tester) async {
    await open(tester, DateTime(1990, 1, 31));
    await choose(tester, month: 2);
    expect(columns(tester).day, isNull);
    expect(find.text('Confirm'), findsNothing);
  });

  testWidgets('a date past the limit opens with nothing chosen', (
    tester,
  ) async {
    await open(tester, DateTime(2012, 3, 4));
    expect(tester.takeException(), isNull);
    expect(columns(tester).year, isNull);
    expect(find.text('Confirm'), findsNothing);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(closed, isTrue);
    expect(picked, isNull);
  });
}
