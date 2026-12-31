// KAN-1145: in Arabic the sport page writes the city in Arabic, and a Latin
// game title keeps its own direction, so it is cut at its end.
import 'package:dabbler/core/fp/result.dart';
import 'package:dabbler/features/games/data/models/nearby_game_model.dart';
import 'package:dabbler/features/sports/presentation/widgets/sport_cards.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';
import 'sport_test_harness.dart';

const _ar = Locale('ar');
const _title = 'Intermediate Padel at the Marina Courts tonight';

void main() {
  setUpAll(loadRenderFonts);
  final l = lookupAppLocalizations(_ar);

  testWidgets('the city reads in Arabic on the page and its sheet', (t) async {
    await pumpSport(t, SportHarness(), locale: _ar);
    expect(find.text('دبي'), findsOneWidget);
    expect(
      find.text(l.sport_overview_play_in('كرة القدم', 'دبي')),
      findsOneWidget,
    );
    expect(find.textContaining('Dubai'), findsNothing);

    await t.tap(find.text('دبي'));
    await settle(t);
    expect(find.text(l.sport_overview_city_use_device('دبي')), findsOneWidget);
    expect(find.textContaining('Dubai'), findsNothing);
  });

  testWidgets('a city without an Arabic name stays as it is', (t) async {
    await pumpSport(t, SportHarness(city: 'London'), locale: _ar);
    expect(find.text('London'), findsOneWidget);
  });

  testWidgets('a Latin game title reads left to right', (t) async {
    final h = SportHarness();
    h.repo.gamesResult = Ok(<NearbyGameModel>[game('g1', title: _title)]);
    await pumpSport(t, h, locale: _ar);
    final title = find.descendant(
      of: find.byType(SportRailGameCard),
      matching: find.text(_title),
    );
    expect(Directionality.of(t.element(title)), TextDirection.ltr);
    // The rest of the card stays right to left.
    expect(
      Directionality.of(t.element(find.byType(SportRailGameCard))),
      TextDirection.rtl,
    );
  });
}
