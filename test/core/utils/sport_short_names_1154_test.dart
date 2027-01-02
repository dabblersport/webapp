import 'package:dabbler/core/utils/sport_keys.dart';
import 'package:dabbler/core/utils/sport_short_names.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/classes/domain/class_models.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_tags.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// KAN-1154: chips take the short names of `sports`, not a copy in the app.
Map<String, dynamic> gym({String? en = 'Fitness', String? ar = 'لياقة'}) => {
  'id': 's-gym',
  'sport_key': 'gym_training',
  'name_en': 'Gym & Fitness',
  'name_ar': 'جيم ولياقة',
  'short_name_en': en,
  'short_name_ar': ar,
};

Future<void> pump(
  WidgetTester t,
  String lang,
  String Function(BuildContext) label,
) => t.pumpWidget(
  SportShortNamesScope(
    child: MaterialApp(
      locale: Locale(lang),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(builder: (c) => Text(label(c))),
    ),
  ),
);

void main() {
  final names = SportShortNames.instance;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    names.clear();
  });
  tearDown(names.clear);

  for (final (lang, full, short) in [
    ('en', 'Gym & Fitness', 'Fitness'),
    ('ar', 'جيم ولياقة', 'لياقة'),
  ]) {
    testWidgets('$lang: full until known, then the short name', (t) async {
      await pump(t, lang, (c) => sportChipLabel(c, full, key: 'gym_training'));
      await t.pump();
      expect(find.text(full), findsOneWidget);
      names.learn([gym()]);
      await t.pump();
      expect(find.text(short), findsOneWidget);
      // By name alone, in either language.
      expect(names.of(full, lang), short);
    });

    testWidgets('$lang: no short name shows the full one', (t) async {
      names.learn([gym(en: '', ar: null)]);
      await pump(t, lang, (c) => sportChipLabel(c, full, key: 'gym_training'));
      await t.pump();
      expect(find.text(full), findsOneWidget);
    });

    testWidgets('$lang: a row with the name needs nothing else', (t) async {
      final sport = ClassSport.fromRow({
        'sport_id': 's-gym',
        'sport_name_en': 'Gym & Fitness',
        'sport_name_ar': 'جيم ولياقة',
        'sport_short_name_en': 'Fitness',
        'sport_short_name_ar': 'لياقة',
      });
      await pump(t, lang, (c) => classSportChip(c, sport));
      await t.pump();
      expect(find.text(short), findsOneWidget);
      await pump(t, lang, (c) => Sport.fromMap(gym()).chipName(c));
      await t.pump();
      expect(find.text(short), findsOneWidget);
    });
  }

  test('kept on the device for the next launch, offline too', () async {
    names.learn([gym()]);
    await pumpEventQueue();
    final next = SportShortNames();
    await next.preload();
    expect(next.of('Gym & Fitness', 'en'), 'Fitness');
    expect(next.of('gym_training', 'ar'), 'لياقة');
    // Removed in the database: gone here with the next list.
    next.learn([gym(en: null, ar: null)]);
    await pumpEventQueue();
    final after = SportShortNames();
    await after.preload();
    expect(after.of('gym_training', 'en'), isNull);
  });

  test('rows without the columns change nothing; others have none', () {
    names.learn([gym()]);
    names.learn([
      {'sport_key': 'gym_training', 'name_en': 'Gym & Fitness'},
    ]);
    expect(names.of('gym_training', 'en'), 'Fitness');
    for (final key in kActiveSportKeys.where((k) => k != 'gym_training')) {
      expect(names.of(key, 'en'), isNull);
      expect(names.of(key, 'ar'), isNull);
    }
  });
}
