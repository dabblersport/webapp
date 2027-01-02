import 'package:dabbler/core/utils/sport_short_names.dart';
import 'package:dabbler/features/games/data/models/nearby_game_model.dart';
import 'package:dabbler/features/games/presentation/widgets/games_listing_card.dart';
import 'package:dabbler/features/profile/domain/models/persona_rules.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart'
    show activePersonaProvider;
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_harness.dart';

void main() {
  setUpAll(initHomeTestSupabase);

  for (final lang in ['en', 'ar']) {
    testWidgets('$lang: an ended gym game has no Join and a short tag', (
      tester,
    ) async {
      final l = lookupAppLocalizations(Locale(lang));
      NearbyGameModel game(Duration end) => NearbyGameModel(
        id: 'g1',
        title: 'Morning',
        sportName: 'Gym & Fitness',
        scheduledAt: DateTime.now().add(end - const Duration(hours: 1)),
        endAt: DateTime.now().add(end),
        distanceMeters: 0,
        playerCount: 1,
        spotsRemaining: 3,
        isPublic: true,
      );
      SportShortNames.instance.learn([
        {
          'sport_key': 'gym_training',
          'name_en': 'Gym & Fitness',
          'name_ar': 'جيم ولياقة',
          'short_name_en': 'Fitness',
          'short_name_ar': 'لياقة',
        },
      ]);
      addTearDown(SportShortNames.instance.clear);
      Future<void> pump(NearbyGameModel g) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              activePersonaProvider.overrideWithValue(PersonaType.player),
            ],
            child: MaterialApp(
              locale: Locale(lang),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: DabblerDesignSystemTheme.withTokens(ThemeData.light()),
              home: DabblerPage(
                body: SingleChildScrollView(child: GamesListingCard(game: g)),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }

      await pump(game(const Duration(hours: -2)));
      expect(find.text(l.gd_status_ended), findsOneWidget);
      expect(find.text(l.listing_join_game), findsNothing);
      expect(find.text(lang == 'ar' ? 'لياقة' : 'Fitness'), findsOneWidget);
      await pump(game(const Duration(hours: 2)));
      expect(find.text(l.gd_status_ended), findsNothing);
      expect(find.text(l.listing_join_game), findsOneWidget);
    });
  }
}
