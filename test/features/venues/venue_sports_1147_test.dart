import 'package:dabbler/data/models/games/venue_model.dart';
import 'package:dabbler/features/games/presentation/widgets/game_composer_formats.dart';
import 'package:dabbler/features/sports/presentation/widgets/sport_page_link.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// KAN-1147: a venue's sports are its active spaces'. KAN-1149: formats by size.
List<String> _sports(List<String> listed, List<(String, bool)> spaces) =>
    VenueModel.fromJson({
      'id': 'v1',
      'name_en': 'V',
      'sports': listed,
      'venue_spaces': [
        for (final (key, active) in spaces)
          {
            'is_active': active,
            'price_per_hour': null,
            'sports': {'sport_key': key},
          },
      ],
      'created_at': '2026-01-01T00:00:00Z',
      'updated_at': '2026-01-01T00:00:00Z',
    }).supportedSports;

void main() {
  const old = ['hiit', 'functional_training', 'gym_training'];

  test('active spaces win over venues.sports, priced or not', () {
    expect(_sports(old, [('gym_training', true)]), ['gym_training']);
    expect(
      _sports(old, [('padel', true), ('padel', true), ('tennis', false)]),
      ['padel'],
    );
  });

  test('with no active space, only the live listed sports', () {
    expect(_sports(old, []), ['gym_training']);
    expect(_sports(['padel', 'yoga'], [('tennis', false)]), ['padel']);
    expect(_sports(['hiit'], []), isEmpty);
  });

  test('formats go by players per side, then name', () {
    Map<String, dynamic> f(String name, int? size) => {
      'name_en': name,
      'players_per_side': size,
    };
    expect(
      formatsBySize([
        f('7-a-side', 7),
        f('Any', null),
        f('Futsal', 5),
        f('11-a-side', 11),
        f('Beach', 5),
      ]).map((v) => v['name_en']),
      ['Beach', 'Futsal', '7-a-side', '11-a-side', 'Any'],
    );
  });

  for (final (lang, label) in [
    ('en', 'Open Gym & Fitness page'),
    ('ar', 'افتح صفحة جيم ولياقة'),
  ]) {
    testWidgets('$lang: the sport page button says the full name', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(lang),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: DabblerDesignSystemTheme.withTokens(ThemeData.light()),
          home: const SportPageLink(sportName: 'Gym'),
        ),
      );
      await tester.pump();
      expect(find.bySemanticsLabel(label), findsOneWidget);
    });
  }
}
