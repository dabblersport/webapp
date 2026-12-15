// KAN-1074 D3: Game details in Arabic carries no English, and the headcount,
// times and dates are one localised string each (EN and AR).

import 'package:dabbler/features/games/presentation/controllers/game_view_controller.dart';
import 'package:dabbler/features/games/presentation/screens/join_game/game_detail_screen.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/l10n/app_localizations_ar.dart';
import 'package:dabbler/l10n/app_localizations_en.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_harness.dart';
import '../../support/render_mode.dart';

class _FakeGameController extends StateNotifier<GameViewState>
    implements GameViewController {
  _FakeGameController(super.state);

  @override
  String? get currentUserId => 'me';
  @override
  bool get isHost => false;
  @override
  bool get isOnRoster => false;
  @override
  bool get isOnWaitlist => false;
  @override
  Future<void> refresh() async {}
  @override
  Future<void> resync() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

GameView _game() {
  final now = DateTime.now();
  final start = DateTime(now.year, now.month, now.day + 2, 16);
  return GameView(
    id: 'g1',
    title: 'Evening padel',
    gameType: 'casual',
    startAt: start,
    endAt: start.add(const Duration(minutes: 90)),
    capacity: 4,
    benchSlots: 0,
    totalSlots: 4,
    rosterCount: 2,
    listingVisibility: 'public',
    joinPolicy: 'open',
    allowSpectators: false,
    allowsWaitlist: false,
    isCancelled: false,
    joiningRule: 'free',
    costCover: 'free',
    sportNameEn: 'Padel',
    variantNameEn: 'Doubles',
    variantNameAr: 'زوجي',
    creatorProfileId: 'p1',
    creatorDisplayName: 'Ahmed Farouk',
    venueName: 'Court Club',
  );
}

const List<GameRosterEntry> _roster = [
  GameRosterEntry(
    profileId: 'p1',
    userId: 'u1',
    role: 'host',
    displayName: 'Ahmed Farouk',
  ),
  GameRosterEntry(
    profileId: 'p2',
    userId: 'u2',
    role: 'player',
    displayName: 'Rahul Menon',
  ),
];

void main() {
  setUpAll(() async {
    await initHomeTestSupabase();
    await loadRenderFonts();
  });

  for (final (Locale locale, AppLocalizations l) in [
    (const Locale('en'), AppLocalizationsEn()),
    (const Locale('ar'), AppLocalizationsAr()),
  ]) {
    testWidgets('[${locale.languageCode}] game detail is localised', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(393, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            gameViewControllerProvider.overrideWith(
              (ref, id) => _FakeGameController(
                GameViewState(game: _game(), roster: _roster),
              ),
            ),
          ],
          child: MaterialApp(
            builder: (context, child) => DabblerToastProvider(child: child!),
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: DabblerDesignSystemTheme.withFonts(
              DabblerDesignSystemTheme.withTokens(renderThemeBase()),
              locale: locale,
            ),
            home: const GameDetailScreen(gameId: 'g1'),
          ),
        ),
      );
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(find.text(l.gd_players_in(2, 4)), findsOneWidget);
      expect(find.text(l.gd_hosted_by), findsOneWidget);
      expect(find.text(l.gd_join_game), findsOneWidget);
      expect(find.text(l.gd_entry_no_fees), findsOneWidget);
      expect(find.text(l.gd_status_upcoming), findsWidgets);
      expect(find.textContaining(l.gd_until('')), findsOneWidget);

      final texts = [
        for (final w in tester.widgetList<Text>(find.byType(Text)))
          w.data ?? w.textSpan?.toPlainText() ?? '',
      ];
      // Times read "4:00" with Western digits in both languages.
      expect(texts.any((t) => t.contains('4:00')), isTrue, reason: '$texts');
      if (locale.languageCode == 'ar') {
        expect(find.text('زوجي'), findsOneWidget);
        for (final english in const [
          'Join game',
          'Free',
          'Entry · No fees',
          'Hosted by',
          'Upcoming',
          'Doubles',
          'players in',
          'AM',
          'PM',
          'Until',
        ]) {
          expect(
            texts.where((t) => t.contains(english)),
            isEmpty,
            reason: '"$english" in Arabic game detail: $texts',
          );
        }
      }
      await tester.pumpWidget(const SizedBox());
    });
  }
}
