// KAN-1052: Meetups' sport tabs and All list follow the viewer's can-solo
// sports only. CEO 2026-12-24: no way to browse other sports.

import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/meetups/presentation/screens/meetups_screen.dart';
import 'package:dabbler/features/sports/presentation/providers/my_sports_provider.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../meetups/meetup_screens_harness.dart';

// The harness's solo sports are s1 Running and s2 Yoga.
const _yoga = Sport(id: 's2', nameEn: 'Yoga', canSolo: true);

FakeMeetupRepository _repo() => FakeMeetupRepository()
  ..list = [
    meetupRow('run', title: 'Sunrise run').copyWith(sportId: 's1'),
    meetupRow(
      'yoga',
      title: 'Beach yoga',
    ).copyWith(sportId: 's2', sportNameEn: 'Yoga'),
  ];

Future<void> _pump(WidgetTester tester, {Locale locale = const Locale('en')}) =>
    pumpMeetups(
      tester,
      const MeetupsScreen(),
      _repo(),
      locale: locale,
      overrides: [
        mySportsNowProvider.overrideWithValue(const MySports([_yoga])),
      ],
    );

void main() {
  testWidgets('tabs show only the viewer\'s sports', (tester) async {
    await _pump(tester);
    expect(find.text('Yoga'), findsWidgets);
    expect(find.text('Running'), findsNothing);
  });

  testWidgets('the All tab lists only the viewer\'s sports', (tester) async {
    await _pump(tester);
    expect(find.textContaining('Beach yoga'), findsWidgets);
    expect(find.textContaining('Sunrise run'), findsNothing);
  });

  testWidgets('no globe action to browse other sports', (tester) async {
    await _pump(tester);
    final header = tester.widget<DabblerPageHeader>(
      find.byType(DabblerPageHeader),
    );
    expect(header.actions.map((a) => a.icon), isNot(contains('global')));
    expect(find.textContaining('Sunrise run'), findsNothing);
  });
}
