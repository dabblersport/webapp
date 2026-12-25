// KAN-1103 rework: the shared empty answer against the Listings design's
// `Play · empty_*` frames, for all 11 sports, in both languages and at larger
// text sizes.

import 'package:dabbler/core/utils/sport_keys.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_empty_answer.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_tips.dart';
import 'package:dabbler/features/play/presentation/widgets/play_empty_state.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';

const _names = <String, (String, String)>{
  'football': ('Football', 'كرة القدم'),
  'padel': ('Padel', 'بادل'),
  'cricket': ('Cricket', 'كريكيت'),
  'gym_training': ('Gym Training', 'تدريب الجيم'),
  'badminton': ('Badminton', 'الريشة الطائرة'),
  'basketball': ('Basketball', 'كرة السلة'),
  'road_cycling': ('Road Cycling', 'ركوب الدراجات'),
  'running': ('Running', 'جري'),
  'swimming': ('Swimming', 'سباحة'),
  'tennis': ('Tennis', 'تنس'),
  'volleyball': ('Volleyball', 'كرة الطائرة'),
};
const _solo = {'gym_training', 'road_cycling', 'running', 'swimming'};

PlayEmptySport _sport(String key, String tag) => PlayEmptySport(
  id: key,
  label: tag == 'ar' ? _names[key]!.$2 : _names[key]!.$1,
  sportKey: key,
  games: !_solo.contains(key),
);

Future<void> _pump(
  WidgetTester t,
  String tag,
  PlayEmptyKind kind, {
  PlayEmptySport? sport,
  double scale = 1,
  VoidCallback? onCreate,
  VoidCallback? onClear,
}) async {
  t.view.physicalSize = const Size(393, 852);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      key: UniqueKey(),
      locale: Locale(tag),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: DabblerDesignSystemTheme.withTokens(renderThemeBase()),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: PlayEmpty(
        kind: kind,
        sport: sport,
        onClearFilters: onClear ?? () {},
        onCreate: onCreate ?? () {},
      ),
    ),
  );
  await t.pump();
}

Finder _tipCards() => find.descendant(
  of: find.byType(DabblerTipRail),
  matching: find.byType(DabblerCard),
);

void main() {
  setUpAll(loadRenderFonts);

  for (final tag in ['en', 'ar']) {
    testWidgets('$tag: every tip is whole, every card as tall as the tallest', (
      t,
    ) async {
      for (final key in kActiveSportKeys) {
        for (final scale in [1.0, 1.3, 2.0]) {
          await _pump(
            t,
            tag,
            PlayEmptyKind.sport,
            sport: _sport(key, tag),
            scale: scale,
          );
          final why = '$key at $scale';
          expect(t.takeException(), isNull, reason: why);
          final l = AppLocalizations.of(t.element(find.byType(PlayEmpty)));
          final heights = <double>{};
          final tips = listingTipsFor(l, key);
          for (var i = 0; i < tips.length; i++) {
            final card = t.getRect(_tipCards().at(i));
            heights.add(card.height);
            expect(card.width, 292);
            final p = t.renderObject<RenderParagraph>(
              find.descendant(
                of: find.text(tips[i].text),
                matching: find.byType(RichText),
                matchRoot: true,
              ),
            );
            expect(p.didExceedMaxLines, isFalse, reason: why);
            expect(
              t.getRect(find.text(tips[i].text)).bottom,
              lessThanOrEqualTo(card.bottom - DabblerSpacing.space5),
              reason: why,
            );
          }
          expect(heights, hasLength(1), reason: why);
        }
      }
    });

    testWidgets('$tag: the frame gaps and the hero, every sport', (t) async {
      for (final key in kActiveSportKeys) {
        await _pump(t, tag, PlayEmptyKind.sport, sport: _sport(key, tag));
        final hero = t.getRect(find.byType(DabblerPhotoHero));
        expect(hero.size, const Size(357, 190), reason: key);
        expect(hero.left, 18);
        final dots = t.getRect(find.byType(DabblerPageDots));
        final button = t.getRect(find.byType(DabblerButton));
        expect(dots.top - t.getRect(_tipCards().first).bottom, 12);
        expect(button.top - dots.bottom, 12);
        expect(button.width, 357);
      }
    });

    testWidgets('$tag: Clear filters sits beside the create button', (t) async {
      for (final key in kActiveSportKeys) {
        await _pump(t, tag, PlayEmptyKind.filtered, sport: _sport(key, tag));
        final a = t.getRect(find.byType(DabblerButton).at(0));
        final b = t.getRect(find.byType(DabblerButton).at(1));
        if (tag == 'en' && key == 'gym_training') {
          // "Create a gym training meetup" and "Clear filters" are wider than
          // the row together: they stack, whole.
          expect(b.top - a.bottom, 9);
          expect((a.width, b.width), (311, 311));
          continue;
        }
        expect(a.top, b.top, reason: key);
        expect(a.width + 9 + b.width, 311, reason: key);
      }
    });
  }

  testWidgets('ar: a sport loses its article inside a sentence', (t) async {
    const names = <String, (String, String)>{
      'football': ('كرة القدم', 'كرة القدم'),
      'padel': ('بادل', 'بادل'),
      'cricket': ('كريكيت', 'كريكيت'),
      'gym_training': ('الجيم', 'جيم'),
      'badminton': ('الريشة الطائرة', 'ريشة طائرة'),
      'basketball': ('كرة السلة', 'كرة السلة'),
      'road_cycling': ('ركوب الدراجات', 'ركوب الدراجات'),
      'running': ('الجري', 'جري'),
      'swimming': ('السباحة', 'سباحة'),
      'tennis': ('التنس', 'تنس'),
      'volleyball': ('الكرة الطائرة', 'كرة طائرة'),
    };
    expect(names.keys.toSet(), kActiveSportKeys.toSet());
    await _pump(
      t,
      'ar',
      PlayEmptyKind.sport,
      sport: const PlayEmptySport(
        id: 'swimming',
        label: 'السباحة',
        sportKey: 'swimming',
        games: false,
      ),
    );
    expect(find.text('لسه مفيش لقاءات سباحة'), findsOneWidget);
    expect(find.text('أنشئ لقاء سباحة'), findsOneWidget);
    final context = t.element(find.byType(PlayEmpty));
    for (final MapEntry(:key, value: (label, inSentence)) in names.entries) {
      expect(sportInSentence(context, label), inSentence, reason: key);
    }
  });

  testWidgets('only the buttons act, each as its own node', (t) async {
    final handle = t.ensureSemantics();
    final taps = <String>[];
    await _pump(
      t,
      'en',
      PlayEmptyKind.sport,
      sport: _sport('padel', 'en'),
      onCreate: () => taps.add('create'),
    );
    final create = find.bySemanticsLabel('Create a padel game');
    expect(create, findsOneWidget);
    expect(
      t.getSemantics(create),
      isSemantics(isButton: true, hasTapAction: true),
    );
    for (final label in [
      'Team game\nNo padel games yet',
      'While you wait, get ready to play',
    ]) {
      expect(find.bySemanticsLabel(label), findsOneWidget);
      expect(
        t.getSemantics(find.bySemanticsLabel(label)),
        isNot(isSemantics(hasTapAction: true)),
      );
    }
    await t.tap(find.byType(DabblerPhotoHero));
    await t.tap(_tipCards().first);
    expect(taps, isEmpty);
    await t.tap(create);
    expect(taps, ['create']);

    await _pump(
      t,
      'en',
      PlayEmptyKind.filtered,
      sport: _sport('padel', 'en'),
      onCreate: () => taps.add('create'),
      onClear: () => taps.add('clear'),
    );
    await t.tap(find.text('No padel games with these filters'));
    expect(taps, ['create']);
    for (final label in ['Clear filters', 'Create a padel game']) {
      expect(
        t.getSemantics(find.bySemanticsLabel(label)),
        isSemantics(isButton: true, hasTapAction: true),
      );
    }
    await t.tap(find.text('Clear filters'));
    expect(taps, ['create', 'clear']);
    handle.dispose();
  });

  testWidgets('a swipe moves the dots, in both directions of text', (t) async {
    for (final (tag, dx) in [('en', -200.0), ('ar', 200.0)]) {
      await _pump(t, tag, PlayEmptyKind.sport, sport: _sport('padel', tag));
      int dot() =>
          t.widget<DabblerPageDots>(find.byType(DabblerPageDots)).index;
      expect(dot(), 0);
      await t.fling(_tipCards().first, Offset(dx, 0), 800);
      await t.pumpAndSettle();
      expect(dot(), 1, reason: tag);
    }
  });
}
