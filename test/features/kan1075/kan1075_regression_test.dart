// KAN-1075: launch regression fixes.
// D4  — a vibe chip the list does not know yet is never drawn as a raw key.
// D7  — the stored language is the very first locale on a restored session.
// D11 — venue detail data: Arabic name, per-sport space prices (D6).
// D19 — a sole founder sees Delete squad (not Leave) and deletes after confirm.
import 'package:dabbler/core/providers/locale_provider.dart';
import 'package:dabbler/data/models/games/venue_model.dart';
import 'package:dabbler/data/models/social/vibe.dart';
import 'package:dabbler/features/home/presentation/widgets/home_post_vibes.dart';
import 'package:dabbler/features/squads/presentation/screens/squad_detail_screen.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/l10n/app_localizations_ar.dart';
import 'package:dabbler/l10n/app_localizations_en.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../squads/squads_fakes.dart';

void main() {
  group('D4 vibe chips', () {
    testWidgets('unknown vibe keys are not drawn', (tester) async {
      const known = Vibe(id: 'v1', key: 'fun', labelEn: 'Fun', labelAr: 'متعة');
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: DabblerDesignSystemTheme.withTokens(ThemeData.light()),
          home: HomeVibeChips(
            counts: const {'fun': 1, 'positive': 2},
            mine: const <String>{},
            vibes: const [known],
            onToggle: (_) {},
          ),
        ),
      );
      await tester.pump();
      expect(find.textContaining('positive'), findsNothing);
      expect(find.text('Fun 1'), findsOneWidget);
    });
  });

  group('D7 locale', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    setUp(
      () => SharedPreferences.setMockInitialValues({'mock_language': 'ar'}),
    );
    tearDown(() => LocaleNotifier.debugSetPreloaded(null));

    test('stored Arabic is the first state', () {
      LocaleNotifier.debugSetPreloaded('ar');
      expect(LocaleNotifier().state, const Locale('ar'));
    });

    test('an unsupported stored value falls back to the device', () {
      LocaleNotifier.debugSetPreloaded('xx');
      expect(LocaleNotifier().state.languageCode, isNot('xx'));
    });
  });

  group('D6/D11 venue detail data', () {
    final json = <String, dynamic>{
      'id': 'v1',
      'name_en': 'Ballers',
      'name_ar': 'نادي بالرز',
      'created_at': '2026-01-01T00:00:00Z',
      'updated_at': '2026-01-01T00:00:00Z',
      'venue_spaces': [
        {
          'price_per_hour': 450,
          'is_active': true,
          'sports': {'sport_key': 'padel'},
        },
        {
          'price_per_hour': 1000,
          'is_active': true,
          'sports': {'sport_key': 'football'},
        },
        {
          'price_per_hour': null,
          'is_active': true,
          'sports': {'sport_key': 'yoga'},
        },
        {
          'price_per_hour': 10,
          'is_active': false,
          'sports': {'sport_key': 'padel'},
        },
      ],
    };

    test('prices come from active spaces, per sport; unknown is absent', () {
      final v = VenueModel.fromJson(json);
      expect(v.sportPrices, {'padel': 450.0, 'football': 1000.0});
      expect(v.pricePerHour, 450);
    });

    test('Arabic name in Arabic, English otherwise', () {
      final v = VenueModel.fromJson(json);
      expect(v.localizedName('ar'), 'نادي بالرز');
      expect(v.localizedName('en'), 'Ballers');
    });
  });

  for (final (locale, AppLocalizations l) in [
    (const Locale('en'), AppLocalizationsEn()),
    (const Locale('ar'), AppLocalizationsAr()),
  ]) {
    group('[${locale.languageCode}] D19 delete squad', () {
      testWidgets('sole founder deletes after confirming', (tester) async {
        final repo = FakeSquadsRepo()
          ..squads = [squad()]
          ..members = {
            'sq1': [member(me, myProfile, role: 'captain')],
          };
        await pumpSquads(
          tester,
          const SquadDetailScreen(squadId: 'sq1'),
          repo: repo,
          locale: locale,
        );
        expect(find.byKey(const ValueKey('squad-leave')), findsNothing);
        expect(find.byKey(const ValueKey('squad-delete')), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('squad-delete')));
        await tester.pumpAndSettle();
        expect(find.text(l.squads_delete_confirm_title), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('squad-delete-confirm')));
        await tester.pumpAndSettle();
        expect(repo.calls, ['delete:$myProfile']);
      });

      testWidgets('founder with members still sees Leave', (tester) async {
        final repo = FakeSquadsRepo()
          ..squads = [squad()]
          ..members = {
            'sq1': [
              member(me, myProfile, role: 'captain'),
              member('u-b', 'p-b'),
            ],
          };
        await pumpSquads(
          tester,
          const SquadDetailScreen(squadId: 'sq1'),
          repo: repo,
          locale: locale,
        );
        expect(find.byKey(const ValueKey('squad-leave')), findsOneWidget);
        expect(find.byKey(const ValueKey('squad-delete')), findsNothing);
      });
    });
  }
}
