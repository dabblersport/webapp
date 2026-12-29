// KAN-1093 (CEO 2026-12-24): the Classes tabs and rows follow the viewer's
// own sports, like Play, Games, Meetups and Venues.

import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/classes/presentation/screens/classes_screen.dart';
import 'package:dabbler/features/sports/presentation/providers/my_sports_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import 'classes_harness.dart';

Map<String, dynamic> _row(String id, String title, String sport, String en) =>
    classRow(id: id, title: title)
      ..['sport_id'] = sport
      ..['sport_name_en'] = en
      ..['sport_name_ar'] = en;

FakeClassesDataSource _ds() => FakeClassesDataSource()
  ..extraSports = <Map<String, dynamic>>[
    {'id': 's3', 'name_en': 'Swimming', 'name_ar': 'سباحة', 'emoji': '🏊'},
  ]
  ..listRows = <Map<String, dynamic>>[
    _row('c1', 'Padel Fundamentals', 's1', 'Padel'),
    _row('c2', 'Junior Football Skills', 's2', 'Football'),
    _row('c3', 'Adult Learn-to-Swim', 's3', 'Swimming'),
  ];

const _mine = MySports(<Sport>[
  Sport(id: 's1', nameEn: 'Padel'),
  Sport(id: 's2', nameEn: 'Football'),
]);

void main() {
  test('Classes takes every one of the viewer sports', () {
    expect(_mine.idsFor(SportSection.classes), {'s1', 's2'});
    expect(_mine.shows(SportSection.classes), isTrue);
    expect(MySports.none.idsFor(SportSection.classes), isNull);
  });

  for (final locale in locales) {
    final ar = locale.languageCode == 'ar';
    testWidgets(
      'Football + Padel user sees only those (${locale.languageCode})',
      (tester) async {
        await pumpClasses(
          tester,
          ClassesScreen(onOpen: (_) {}),
          _ds(),
          locale: locale,
          mySports: _mine,
        );
        await tester.pumpAndSettle();
        expect(find.text(ar ? 'بادل' : 'Padel'), findsWidgets);
        expect(find.text(ar ? 'كرة القدم' : 'Football'), findsWidgets);
        expect(find.text(ar ? 'سباحة' : 'Swimming'), findsNothing);
        expect(find.text('Padel Fundamentals'), findsOneWidget);
        expect(find.text('Junior Football Skills'), findsOneWidget);
        expect(find.text('Adult Learn-to-Swim'), findsNothing);
      },
    );

    testWidgets(
      'a user with no sports sees everything (${locale.languageCode})',
      (tester) async {
        await pumpClasses(
          tester,
          ClassesScreen(onOpen: (_) {}),
          _ds(),
          locale: locale,
        );
        await tester.pumpAndSettle();
        expect(find.text(ar ? 'سباحة' : 'Swimming'), findsWidgets);
        expect(find.text('Padel Fundamentals'), findsOneWidget);
        expect(find.text('Junior Football Skills'), findsOneWidget);
        expect(find.text('Adult Learn-to-Swim'), findsOneWidget);
      },
    );
  }
}
