import 'package:dabbler/data/models/search/game_search_result.dart';
import 'package:dabbler/data/models/search/meetup_search_result.dart';
import 'package:dabbler/data/models/search/post_search_result.dart';
import 'package:dabbler/features/profile/domain/models/persona_rules.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart'
    show activePersonaProvider;
import 'package:dabbler/features/social/presentation/widgets/search_cards.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';

// Search result cards show the game's real values, in the app's language, and
// leave out what is unknown.

const _title = '5-a-side in Nad Al Sheba — Join Us';
const _bare = GameSearchResult(id: 'g1', title: 'Night game');

DateTime _at(int days) {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day + days, 18);
}

GameSearchResult _game(DateTime at) => GameSearchResult(
  id: 'g1',
  title: _title,
  startAt: at,
  sportKey: 'padel',
  sportNameEn: 'Padel',
  sportNameAr: 'بادل',
  place: '321 Sports',
  capacity: 14,
  playersIn: 9,
);

Future<void> _pump(WidgetTester t, String lang, Widget card) async {
  await t.pumpWidget(
    ProviderScope(
      overrides: [activePersonaProvider.overrideWithValue(PersonaType.player)],
      child: MaterialApp(
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: DabblerDesignSystemTheme.withTokens(renderThemeBase()),
        home: Scaffold(body: Center(child: card)),
      ),
    ),
  );
  await t.pumpAndSettle();
}

String _texts(WidgetTester t) => t
    .widgetList<RichText>(find.byType(RichText))
    .map((r) => r.text.toPlainText())
    .join('\n');

void main() {
  for (final lang in ['en', 'ar']) {
    final l = lookupAppLocalizations(Locale(lang));
    final cards = <String, Widget Function(GameSearchResult)>{
      'card': (g) => SearchGameCard(game: g, query: ''),
      'events row': (g) => SearchGameEventCard(game: g, query: ''),
    };
    for (final e in cards.entries) {
      testWidgets('${e.key} $lang: day words and count', (t) async {
        await _pump(t, lang, e.value(_game(_at(0))));
        expect(_texts(t), contains('${l.listing_today} · '));
        expect(_texts(t), contains('9/14'));
        await _pump(t, lang, e.value(_game(_at(1))));
        expect(_texts(t), contains('${l.listing_tomorrow} · '));
        await _pump(t, lang, e.value(_game(_at(40))));
        expect(_texts(t), isNot(contains(l.listing_today)));
        if (lang == 'ar') {
          expect(_texts(t), isNot(contains('Today')));
          expect(_texts(t), isNot(contains('Tomorrow')));
        }
      });

      testWidgets('${e.key} $lang: unknown details are left out', (t) async {
        await _pump(t, lang, e.value(_bare));
        final shown = _texts(t);
        expect(shown, contains('Night game'));
        expect(shown, isNot(contains(l.listing_today)));
        expect(shown, isNot(contains(l.sfx_spots)));
        expect(shown, isNot(contains('/')));
        expect(find.byType(DabblerBadge), findsNothing);
        expect(find.byType(DabblerCardEventResult), findsNothing);
      });
    }

    if (lang == 'ar') {
      testWidgets('a Latin title keeps its order and its start', (t) async {
        final game = _game(_at(3));
        await _pump(t, lang, SearchGameCard(game: game, query: 'Join'));
        // Its own left-to-right paragraph, so the ellipsis is at its end.
        final title = find.descendant(
          of: find.byType(DabblerHighlightedText),
          matching: find.byType(RichText),
        );
        expect(Directionality.of(t.element(title)), TextDirection.ltr);
        await _pump(t, lang, SearchGameEventCard(game: game, query: ''));
        expect(find.text('\u2068$_title\u2069'), findsOneWidget);
        expect(find.text('\u2068321 Sports\u2069'), findsOneWidget);
      });
    }

    testWidgets('the sport reads in $lang', (t) async {
      await _pump(t, lang, SearchGameCard(game: _game(_at(3)), query: ''));
      expect(find.text(lang == 'ar' ? 'بادل' : 'Padel'), findsOneWidget);
    });
  }

  for (final lang in ['en', 'ar']) {
    testWidgets('$lang: a game that ended shows Ended, not Join', (t) async {
      final l = lookupAppLocalizations(Locale(lang));
      GameSearchResult ending(Duration d) => GameSearchResult(
        id: 'g1',
        title: 'Night game',
        startAt: DateTime.now().add(d - const Duration(hours: 1)),
        endAt: DateTime.now().add(d),
      );
      await _pump(
        t,
        lang,
        SearchGameEventCard(game: ending(const Duration(hours: -1)), query: ''),
      );
      expect(find.text(l.sfx_join), findsNothing);
      final button = t.widget<DabblerButton>(find.byType(DabblerButton));
      expect(button.label, l.gd_status_ended);
      expect(button.onPressed, isNull);
      await _pump(
        t,
        lang,
        SearchGameEventCard(game: ending(const Duration(hours: 3)), query: ''),
      );
      expect(find.text(l.sfx_join), findsOneWidget);
    });
  }

  test('the end time comes from the game card row', () {
    expect(GameSearchResult.cardColumns, contains('end_at'));
    final g = const GameSearchResult(
      id: 'g',
      title: 't',
    ).withCard({'id': 'g', 'end_at': '2026-01-01T10:00:00Z'});
    expect(g.hasEnded(DateTime.utc(2026, 1, 1, 9)), isFalse);
    expect(g.hasEnded(DateTime.utc(2026, 1, 1, 11)), isTrue);
    expect(
      const GameSearchResult(id: 'g', title: 't').hasEnded(DateTime.now()),
      isFalse,
    );
  });

  testWidgets('a meet-up without a date draws no date tile', (t) async {
    const meetup = MeetupSearchResult(id: 'm1', title: 'Morning run');
    await _pump(
      t,
      'en',
      const SearchMeetupEventCard(meetup: meetup, query: ''),
    );
    expect(find.text('Morning run'), findsOneWidget);
    expect(find.byType(DabblerCardEventResult), findsNothing);
  });

  testWidgets('a post without an author name invents none', (t) async {
    const post = PostSearchResult(id: 'p1', body: 'Need two more');
    await _pump(t, 'en', const SearchPostCard(post: post, query: ''));
    expect(find.text('Post'), findsNothing);
  });
}
