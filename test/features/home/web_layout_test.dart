// KAN-1127, Web layout 1 (`WEB-LAYOUT.md`): the shell and the main tabs at the
// three window sizes, and what a resize keeps.
import 'package:dabbler/core/feedback/shell_action_area_host.dart';
import 'package:dabbler/features/classes/presentation/providers/classes_providers.dart';
import 'package:dabbler/features/classes/presentation/screens/classes_screen.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_calendar_view.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_upcoming_row.dart';
import 'package:dabbler/features/home/presentation/widgets/home_side_panel.dart';
import 'package:dabbler/features/home/presentation/widgets/home_upcoming.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';
import 'home_test_harness.dart';
import 'web_layout_support.dart';

Finder get _bar => find.byType(DabblerNavigationBottomBar);
Finder get _side => find.byType(DabblerSideNavigation);
Finder get _feed => find.byType(CustomScrollView).first;

double _offset(WidgetTester t, Finder list) => t
    .state<ScrollableState>(
      find.descendant(of: list, matching: find.byType(Scrollable)).first,
    )
    .position
    .pixels;

/// The rows [cards] fall in: how many on the first one, and the narrowest.
({int columns, double width}) _grid(WidgetTester t, Finder cards) {
  final rects = <Rect>[
    for (var i = 0; i < cards.evaluate().length; i++) t.getRect(cards.at(i)),
  ];
  final top = rects.map((r) => r.top).reduce((a, b) => a < b ? a : b);
  return (
    columns: rects.where((r) => r.top == top).length,
    width: rects.map((r) => r.width).reduce((a, b) => a < b ? a : b),
  );
}

void main() {
  setUpAll(() async {
    await initHomeTestSupabase();
    await loadRenderFonts();
  });

  // Off mobile, Home never asks the push-permission plugin.
  final desktop = TargetPlatformVariant.only(TargetPlatform.macOS);

  testWidgets('bottom bar, then the rail, then the menu', (tester) async {
    await pumpWeb(tester, size: phoneWindow);
    expect(_bar, findsOneWidget);
    expect(_side, findsNothing);
    expect(tester.takeException(), isNull);

    await resize(tester, mediumWindow);
    expect(_bar, findsNothing);
    expect(tester.getSize(_side), const Size(80, 1024));
    expect(
      find.descendant(of: _side, matching: find.text('Venues')),
      findsNothing,
    );

    await resize(tester, wideWindow);
    expect(tester.getSize(_side), const Size(240, 900));
    for (final id in <String>['home', 'venues', 'play', 'classes']) {
      expect(find.byKey(DabblerSideNavigation.itemKeyFor(id)), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  }, variant: desktop);

  testWidgets('a phone on its side keeps the bottom bar', (tester) async {
    await pumpWeb(tester, size: const Size(844, 390));
    expect(_bar, findsOneWidget);
    expect(_side, findsNothing);
  }, variant: desktop);

  testWidgets('the menu is on the right in Arabic', (tester) async {
    await pumpWeb(tester, size: wideWindow, locale: const Locale('ar'));
    expect(tester.getRect(_side).right, 1440);
    expect(
      tester.getRect(find.byKey(HomeSidePanel.panelKey)).right,
      lessThan(tester.getRect(_feed).left),
    );
    expect(tester.takeException(), isNull);
  }, variant: desktop);

  testWidgets('the sections keep their themes', (tester) async {
    await pumpWeb(tester, size: wideWindow);
    Color brand() => DabblerColors.of(tester.element(_side)).brandPrimary;
    Color of(DabblerTheme t) => DabblerColors.resolve(
      theme: t,
      brightness: Brightness.light,
    ).brandPrimary;
    for (final (id, theme) in <(String, DabblerTheme)>[
      ('home', DabblerTheme.main),
      ('venues', DabblerTheme.main),
      ('play', DabblerTheme.sport),
      ('classes', DabblerTheme.active),
    ]) {
      await openTab(tester, id);
      expect(brand(), of(theme), reason: id);
      expect(tester.takeException(), isNull, reason: id);
    }
  }, variant: desktop);

  testWidgets('create opens beside the button and Esc closes it; it stays '
      'open through a resize', (tester) async {
    await pumpWeb(tester, size: mediumWindow);
    final menu = find.byType(DabblerNavigationCreateMenu);
    await tester.tap(find.byKey(DabblerSideNavigation.actionKey));
    await settleWeb(tester);
    expect(menu, findsOneWidget);
    await resize(tester, wideWindow);
    expect(menu, findsOneWidget);
    await resize(tester, phoneWindow);
    expect(menu, findsOneWidget);
    await resize(tester, mediumWindow);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await settleWeb(tester);
    expect(menu, findsNothing);
  }, variant: desktop);

  testWidgets('a message shows alone at the foot of the content, 420 at most', (
    tester,
  ) async {
    await pumpWeb(tester, size: wideWindow);
    expect(tester.getSize(find.byType(ShellActionAreaHost)).height, 0);
    final Rect r = tester.getRect(find.byType(ShellActionAreaHost));
    expect(r.width, lessThanOrEqualTo(DabblerAppFrame.maxMessageWidth));
    expect(r.center.dx, 240 + 1200 / 2);
    // The lift the bar has on a phone, so the message clears the edge.
    expect(r.bottom, 900 - DabblerFadeTokens.bottomInset);
  }, variant: desktop);

  group('Home', () {
    testWidgets('a 600 feed; the panel beside it on wide only', (tester) async {
      await pumpWeb(tester, size: mediumWindow);
      expect(tester.getSize(_feed).width, 600);
      expect(tester.getRect(_feed).center.dx, 80 + 688 / 2);
      expect(find.byKey(HomeSidePanel.panelKey), findsNothing);
      expect(
        find.descendant(of: _feed, matching: find.byType(HomeUpcoming)),
        findsOneWidget,
      );

      await resize(tester, wideWindow);
      final panel = find.byKey(HomeSidePanel.panelKey);
      expect(tester.getSize(_feed).width, 600);
      expect(tester.getSize(panel).width, 320);
      // The games leave the feed for the panel; three classes and the way to
      // the rest.
      expect(find.byType(HomeUpcoming), findsOneWidget);
      expect(
        find.descendant(of: panel, matching: find.byType(HomeUpcoming)),
        findsOneWidget,
      );
      expect(find.byType(ClassUpcomingTile), findsNWidgets(3));
      expect(
        find.widgetWithText(DabblerTextLink, 'See all 4 upcoming'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    }, variant: desktop);

    testWidgets('no games and no classes: no panel, the feed centred', (
      tester,
    ) async {
      await pumpWeb(tester, size: wideWindow, games: 0, classes: 0);
      expect(find.byKey(HomeSidePanel.panelKey), findsNothing);
      expect(tester.getSize(_feed).width, 600);
      expect(tester.getRect(_feed).center.dx, 240 + 1200 / 2);
    }, variant: desktop);

    testWidgets('a resize keeps the scroll', (tester) async {
      await pumpWeb(tester, size: mediumWindow);
      await tester.drag(_feed, const Offset(0, -900));
      await settleWeb(tester);
      final at = _offset(tester, _feed);
      expect(at, greaterThan(300));
      for (final size in <Size>[wideWindow, phoneWindow, mediumWindow]) {
        await resize(tester, size);
        // The games move in and out of the feed's top; nothing else shifts.
        expect(_offset(tester, _feed), at, reason: '$size');
      }
      expect(tester.takeException(), isNull);
    }, variant: desktop);
  });

  group('cards', () {
    testWidgets('Venues: 1, 2 then 3 a row, and never under 300', (
      tester,
    ) async {
      await pumpWeb(tester, size: mediumWindow);
      await openTab(tester, 'venues');
      final cards = find.byType(DabblerCardVenue);
      expect(_grid(tester, cards).columns, 2);
      for (final (size, columns) in <(Size, int)>[
        (wideWindow, 3),
        (const Size(1024, 768), 2),
        (const Size(620, 900), 1),
        (phoneWindow, 1),
      ]) {
        await resize(tester, size);
        final g = _grid(tester, cards);
        expect(g.columns, columns, reason: '$size');
        expect(g.width, greaterThanOrEqualTo(300), reason: '$size');
        expect(tester.takeException(), isNull, reason: '$size');
      }
    }, variant: desktop);

    testWidgets('Venues: a resize keeps the tab and the scroll', (
      tester,
    ) async {
      await pumpWeb(tester, size: mediumWindow, venues: 60);
      await openTab(tester, 'venues');
      final list = find.ancestor(
        of: find.byType(DabblerCardVenue).first,
        matching: find.byType(ListView),
      );
      await tester.drag(list, const Offset(0, -700));
      await settleWeb(tester);
      final at = _offset(tester, list);
      expect(at, greaterThan(300));
      for (final size in <Size>[wideWindow, phoneWindow, mediumWindow]) {
        await resize(tester, size);
        expect(_offset(tester, list), at, reason: '$size');
      }
    }, variant: desktop);

    testWidgets('Play: 2 then 3 a row under the own games', (tester) async {
      await pumpWeb(tester, size: mediumWindow);
      await openTab(tester, 'play');
      final cards = find.byType(DabblerCardGame);
      expect(_grid(tester, cards).columns, 2);
      await resize(tester, wideWindow);
      expect(_grid(tester, cards).columns, 3);
      expect(_grid(tester, cards).width, greaterThanOrEqualTo(300));
      expect(tester.takeException(), isNull);
    }, variant: desktop);

    testWidgets(
      'Classes: rows a day, and the calendar with the day beside it',
      (tester) async {
        await pumpWeb(tester, size: mediumWindow);
        await openTab(tester, 'classes');
        expect(find.byType(ClassUpcomingRow), findsOneWidget);
        double left(int i) =>
            tester.getTopLeft(find.text('Padel Fundamentals $i')).dx;
        double top(int i) =>
            tester.getTopLeft(find.text('Padel Fundamentals $i')).dy;
        expect(top(0), top(1));
        expect(left(1) - left(0), greaterThan(300));
        expect(top(2), greaterThan(top(1)));
        await resize(tester, wideWindow);
        expect(top(0), top(2));

        final container = ProviderScope.containerOf(
          tester.element(find.byType(ClassesScreen)),
        );
        container.read(classesMonthProvider.notifier).state = DateTime(2030, 1);
        container.read(classesViewProvider.notifier).state =
            ClassesView.calendar;
        container.read(classesCalendarDayProvider.notifier).state = DateTime(
          2030,
          1,
          6,
        );
        await settleWeb(tester);
        Rect month() => tester.getRect(find.byKey(ClassesScreen.calendarKey));
        final day = find.byType(ClassTimelineRow);
        expect(day, findsNWidgets(5));
        expect(tester.getRect(day.first).left, greaterThan(month().right));
        expect(tester.takeException(), isNull);

        // The chosen day and the view stay; the classes go under the month.
        await resize(tester, mediumWindow);
        expect(day, findsWidgets);
        expect(tester.getRect(day.first).top, greaterThan(month().bottom));
        expect(tester.takeException(), isNull);
      },
      variant: desktop,
    );
  });

  testWidgets('Community keeps its typed text and sits in the frame', (
    tester,
  ) async {
    await pumpWeb(tester, size: mediumWindow);
    // Out of the navigation while its flag is off, but still a branch.
    final shell = tester.element(_feed);
    goTo(shell, '/community');
    await settleWeb(tester);
    final field = find.byType(TextField);
    await tester.enterText(field, 'layla');
    for (final size in <Size>[wideWindow, phoneWindow, mediumWindow]) {
      await resize(tester, size);
      expect(find.text('layla'), findsOneWidget, reason: '$size');
    }
    expect(tester.takeException(), isNull);
  }, variant: desktop);

  testWidgets('Tab and Enter walk the menu', (tester) async {
    await pumpWeb(tester, size: wideWindow);
    Future<void> tab({bool back = false}) async {
      if (back) await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      if (back) await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pump();
    }

    bool inMenu() =>
        FocusManager.instance.primaryFocus!.context!
            .findAncestorWidgetOfExactType<DabblerSideNavigation>() !=
        null;
    // The open page has the first Tab; the menu comes before it, bottom up.
    await tab();
    expect(inMenu(), isFalse);
    await tab(back: true);
    expect(inMenu(), isTrue);
    // Classes, Play, Venues.
    await tab(back: true);
    await tab(back: true);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await settleWeb(tester);
    expect(tester.widget<DabblerSideNavigation>(_side).active, 'venues');
    // The opened page takes the focus, and the menu is again right before it.
    await tab();
    expect(inMenu(), isFalse);
    await tab(back: true);
    await tab(back: true);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await settleWeb(tester);
    expect(tester.widget<DabblerSideNavigation>(_side).active, 'play');
  }, variant: desktop);
}
