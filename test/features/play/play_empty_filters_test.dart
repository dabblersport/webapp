// KAN-1092: the Play empty answers (all / sport / filtered) and the shared
// filter sheet, as the Listings design's `Play ·` frames draw them.

import 'package:dabbler/core/feedback/shell_action_area_host.dart';
import 'package:dabbler/features/games/presentation/providers/nearby_games_provider.dart';
import 'package:dabbler/features/play/presentation/providers/play_filters.dart';
import 'package:dabbler/features/play/presentation/widgets/play_empty_state.dart';
import 'package:dabbler/features/play/presentation/widgets/play_filter_sheet.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/l10n/app_localizations_en.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';

Future<void> _host(
  WidgetTester t,
  Widget child, {
  Locale locale = const Locale('en'),
  List<Override> overrides = const <Override>[],
}) async {
  t.view.physicalSize = const Size(393, 1600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: DabblerDesignSystemTheme.withTokens(renderThemeBase()),
        home: child,
      ),
    ),
  );
  await t.pump();
}

void main() {
  final l = AppLocalizationsEn();

  test('the empty answer follows the filters and the tab', () {
    expect(
      playEmptyKind(filtersActive: false, sportId: null),
      PlayEmptyKind.all,
    );
    expect(
      playEmptyKind(filtersActive: false, sportId: 'padel'),
      PlayEmptyKind.sport,
    );
    expect(
      playEmptyKind(filtersActive: true, sportId: 'padel'),
      PlayEmptyKind.filtered,
    );
    expect(
      playEmptyKind(filtersActive: true, sportId: null),
      PlayEmptyKind.filtered,
    );
  });

  test('padel and swimming have their own tips, others the generic set', () {
    expect(playTipsFor(l, 'padel').first.title, l.play_tip_padel_rules_title);
    expect(playTipsFor(l, 'swimming').first.title, l.play_tip_swim_rules_title);
    expect(playTipsFor(l, 'football').first.title, l.play_tip_level_title);
    expect(playTipsFor(l, null).last.title, l.play_tip_first_title);
  });

  testWidgets('empty_all: title and get-ready tips', (t) async {
    await _host(t, PlayEmpty(kind: PlayEmptyKind.all, onClearFilters: () {}));
    expect(find.text('No games or meetups available'), findsOneWidget);
    expect(find.text('While you wait, get ready to play'), findsOneWidget);
    expect(find.text('Find your level'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('empty_padel: team game badge and padel copy', (t) async {
    await _host(
      t,
      PlayEmpty(
        kind: PlayEmptyKind.sport,
        sport: const PlayEmptySport(
          label: 'Padel',
          sportKey: 'padel',
          games: true,
        ),
        onClearFilters: () {},
      ),
    );
    expect(find.text('Team game'), findsOneWidget);
    expect(find.text('No padel games yet'), findsOneWidget);
    expect(find.text('Rules in a minute'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('empty_swim in Arabic: meetup badge and swim copy', (t) async {
    await _host(
      t,
      PlayEmpty(
        kind: PlayEmptyKind.sport,
        sport: const PlayEmptySport(
          label: 'سباحة',
          sportKey: 'swimming',
          games: false,
        ),
        onClearFilters: () {},
      ),
      locale: const Locale('ar'),
    );
    expect(find.text('لقاء'), findsOneWidget);
    expect(find.text('لا توجد لقاءات سباحة بعد'), findsOneWidget);
    expect(find.text('قواعد المسبح'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('empty_filter: clear filters resets', (t) async {
    var cleared = 0;
    await _host(
      t,
      PlayEmpty(
        kind: PlayEmptyKind.filtered,
        sport: const PlayEmptySport(
          label: 'Padel',
          sportKey: 'padel',
          games: true,
        ),
        onClearFilters: () => cleared++,
      ),
    );
    expect(find.text('No padel games with these filters'), findsOneWidget);
    await t.tap(find.text('Clear filters'));
    expect(cleared, 1);
  });

  testWidgets('empty_filter on a sport tab: clear filters and create', (
    t,
  ) async {
    var created = 0;
    await _host(
      t,
      PlayEmpty(
        kind: PlayEmptyKind.filtered,
        sport: const PlayEmptySport(
          label: 'Padel',
          sportKey: 'padel',
          games: true,
        ),
        onClearFilters: () {},
        onCreate: () => created++,
      ),
    );
    expect(find.text('Clear filters'), findsOneWidget);
    await t.tap(find.text(l.play_create_sport_game('padel')));
    expect(created, 1);
  });

  testWidgets('empty_filter on All: create game or meetup; none for a '
      'partner', (t) async {
    await _host(
      t,
      PlayEmpty(
        kind: PlayEmptyKind.filtered,
        onClearFilters: () {},
        onCreate: () {},
      ),
    );
    expect(find.text(l.play_create_game_or_meetup), findsOneWidget);
    await _host(
      t,
      PlayEmpty(kind: PlayEmptyKind.filtered, onClearFilters: () {}),
    );
    expect(find.text(l.play_create_game_or_meetup), findsNothing);
    expect(find.text('Clear filters'), findsOneWidget);
  });

  // KAN-1092 QA: the shell's bottom nav floats over the page; every empty
  // answer pads by its inset so the create button stays tappable above it.
  for (final kind in PlayEmptyKind.values) {
    testWidgets('${kind.name}: create button clears the nav inset', (t) async {
      const inset = 120.0;
      var created = 0;
      t.view.physicalSize = const Size(393, 700);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: DabblerDesignSystemTheme.withTokens(renderThemeBase()),
            home: Stack(
              children: <Widget>[
                ShellOverlayInset(
                  inset: inset,
                  child: PlayEmpty(
                    kind: kind,
                    sport: kind == PlayEmptyKind.sport
                        ? const PlayEmptySport(
                            label: 'Padel',
                            sportKey: 'padel',
                            games: true,
                          )
                        : null,
                    onClearFilters: () {},
                    onCreate: () => created++,
                  ),
                ),
                // The nav bar: swallows any tap in the bottom inset.
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: inset,
                  child: AbsorbPointer(child: SizedBox.expand()),
                ),
              ],
            ),
          ),
        ),
      );
      await t.pump();
      final label = kind == PlayEmptyKind.sport
          ? l.play_create_sport_game('padel')
          : l.play_create_game_or_meetup;
      final button = find.text(label);
      await t.scrollUntilVisible(
        button,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await t.drag(find.byType(Scrollable).first, const Offset(0, -2000));
      await t.pumpAndSettle();
      expect(t.getRect(button).bottom, lessThan(700 - inset));
      await t.tap(button);
      expect(created, 1);
    });
  }

  testWidgets('filter sheet: frame groups in order, lowest price sort', (
    t,
  ) async {
    await _host(t, const SingleChildScrollView(child: PlayFilterBody()));
    final labels = <String>[
      l.listing_group_distance,
      l.listing_group_date,
      l.play_group_city,
      l.listing_group_sort,
      l.play_group_skill_games,
      l.play_group_setting_meetups,
    ];
    final ys = [for (final s in labels) t.getTopLeft(find.text(s)).dy];
    for (var i = 1; i < ys.length; i++) {
      expect(ys[i], greaterThan(ys[i - 1]), reason: labels[i]);
    }
    final container = ProviderScope.containerOf(
      t.element(find.byType(PlayFilterBody)),
    );
    await t.tap(find.text('Lowest price'));
    await t.pump();
    expect(container.read(playSortProvider), PlaySort.lowestPrice);
    expect(container.read(playDateProvider), GamesDateFilter.any);
  });
}
