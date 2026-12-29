// KAN-1128, Web layout 1's quality fixes on the real shell: the wheel, the
// menu's semantics and keyboard, the logo, the news picture, the tips, the
// class cards and the browser's Back.
import 'dart:ui' show Tristate;

import 'package:dabbler/data/models/feed/feed_item.dart';
import 'package:dabbler/features/classes/domain/class_models.dart';
import 'package:dabbler/features/classes/presentation/providers/classes_providers.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_card.dart';
import 'package:dabbler/features/news/providers/news_providers.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';
import '../classes/classes_harness.dart';
import 'home_test_harness.dart';
import 'web_layout_support.dart';

const Size _narrowWide = Size(1024, 768);

final FeedNewsItem _news = FeedNewsItem(
  newsId: 'n1',
  id: 'n1',
  title: const <String, String>{'en': 'New padel courts', 'ar': 'ملاعب جديدة'},
  body: const <String, String>{'en': 'Ten courts.', 'ar': 'عشر ملاعب.'},
  likeCount: 0,
  commentCount: 24,
  viewCount: 1902,
  tags: const [],
  isPinned: false,
  priorityScore: 0,
  createdAt: DateTime(2026),
);

Finder get _side => find.byType(DabblerSideNavigation);

String? _active(WidgetTester t) =>
    t.widget<DabblerSideNavigation>(_side).active;

/// The page's main list: the tallest vertical one on show.
ScrollPosition _main(WidgetTester t) {
  final lists =
      t
          .stateList<ScrollableState>(find.byType(Scrollable))
          .where((s) => s.axisDirection == AxisDirection.down)
          .toList()
        ..sort((a, b) {
          double area(ScrollableState s) {
            final size = (s.context.findRenderObject()! as RenderBox).size;
            return size.width * size.height;
          }

          return area(b).compareTo(area(a));
        });
  return lists.first.position;
}

Future<void> _wheel(WidgetTester t, Offset at, double by) async {
  final mouse = TestPointer(1, PointerDeviceKind.mouse)..hover(at);
  await t.sendEventToBinding(mouse.scroll(Offset(0, by)));
  await settleWeb(t);
}

void main() {
  setUpAll(() async {
    await initHomeTestSupabase();
    await loadRenderFonts();
  });

  final desktop = TargetPlatformVariant.only(TargetPlatform.macOS);

  for (final (String tab, List<double> xs) in <(String, List<double>)>[
    ('home', <double>[260, 300, 700, 1420]),
    ('venues', <double>[260, 700, 1420]),
    ('play', <double>[260, 1420]),
    ('classes', <double>[260, 1420]),
  ]) {
    testWidgets('the wheel scrolls $tab from anywhere beside the menu', (
      tester,
    ) async {
      await pumpWeb(tester, size: wideWindow, venues: 40, listed: 30);
      if (tab != 'home') await openTab(tester, tab);
      for (final x in xs) {
        final before = _main(tester).pixels;
        await _wheel(tester, Offset(x, 600), 40);
        expect(_main(tester).pixels, before + 40, reason: '$x');
      }
    }, variant: desktop);
  }

  for (final size in <Size>[mediumWindow, _narrowWide, wideWindow]) {
    testWidgets('the menu speaks at ${size.width.toInt()}: a button, its name, '
        'and which is open', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpWeb(tester, size: size);
      await openTab(tester, 'venues');
      // The tree a reader gets, not the widget's own node.
      final nodes = <SemanticsData>[];
      bool visit(SemanticsNode n) {
        nodes.add(n.getSemanticsData());
        n.visitChildren(visit);
        return true;
      }

      visit(
        tester
            .binding
            .renderViews
            .first
            .owner!
            .semanticsOwner!
            .rootSemanticsNode!,
      );
      for (final item in tester.widget<DabblerSideNavigation>(_side).items) {
        final entry = nodes.where(
          (d) =>
              d.label == item.label &&
              d.flagsCollection.isButton &&
              d.flagsCollection.isSelected != Tristate.none,
        );
        expect(entry, isNotEmpty, reason: item.id);
        expect(
          entry.first.flagsCollection.isSelected == Tristate.isTrue,
          item.id == 'venues',
          reason: item.id,
        );
      }
      handle.dispose();
    }, variant: desktop);
  }

  testWidgets('Home shows the logo once', (tester) async {
    await pumpWeb(tester, size: phoneWindow);
    expect(find.byType(DabblerWordmark), findsOneWidget);
    await resize(tester, mediumWindow);
    // The rail has none, so the header keeps it.
    expect(find.byType(DabblerWordmark), findsOneWidget);
    for (final size in <Size>[_narrowWide, wideWindow]) {
      await resize(tester, size);
      expect(find.byType(DabblerWordmark), findsOneWidget);
      expect(
        find.descendant(of: _side, matching: find.byType(DabblerWordmark)),
        findsOneWidget,
      );
      expect(find.text('JLT').hitTestable(), findsOneWidget);
    }
  }, variant: desktop);

  testWidgets('a news picture keeps the phone\'s shape', (tester) async {
    await pumpWeb(
      tester,
      size: phoneWindow,
      newsState: NewsTabState(
        items: <FeedNewsItem>[_news],
        loaded: true,
        hasMore: false,
      ),
    );
    await tester.tap(find.text('News').first);
    await settleWeb(tester);
    Size picture() => tester.getSize(
      find
          .descendant(
            of: find.byType(DabblerNewsCard),
            matching: find.byType(ClipRRect),
          )
          .first,
    );
    final phone = picture();
    expect(phone.height, 210);
    for (final size in <Size>[mediumWindow, wideWindow]) {
      await resize(tester, size);
      expect(picture().width, greaterThan(500));
      expect(picture().aspectRatio, closeTo(phone.aspectRatio, 0.01));
    }
  }, variant: desktop);

  for (final (String tab, Size size) in <(String, Size)>[
    ('classes', mediumWindow),
    ('classes', wideWindow),
    ('play', wideWindow),
    ('calendar', _narrowWide),
    ('calendar', wideWindow),
  ]) {
    testWidgets('$tab with nothing in it at ${size.width.toInt()}: whole tips '
        'and clear arrows', (tester) async {
      await pumpWeb(
        tester,
        size: size,
        games: 0,
        classes: 0,
        listed: 0,
        meetupRows: 0,
        classRows: 0,
      );
      final calendar = tab == 'calendar';
      await openTab(tester, calendar ? 'classes' : tab);
      if (calendar) {
        ProviderScope.containerOf(
          tester.element(_side),
        ).read(classesViewProvider.notifier).state = ClassesView.calendar;
        await settleWeb(tester);
      }
      final rail = find.byType(DabblerTipRail);
      await tester.ensureVisible(rail);
      await settleWeb(tester);
      final tips = tester.widget<DabblerTipRail>(rail).tips;
      final forward = find.descendant(
        of: rail,
        matching: find.byKey(DabblerRailArrows.forwardKey),
      );
      for (var i = 0; i < tips.length; i++) {
        final card = tester.getRect(
          find
              .ancestor(
                of: find.text(tips[i].title),
                matching: find.byType(DabblerCard),
              )
              .first,
        );
        // Between the gutters a card is whole or not there at all.
        final row = tester
            .getRect(rail)
            .deflate(tester.widget<DabblerTipRail>(rail).gutter);
        for (final tip in tips) {
          final other = tester.getRect(
            find
                .ancestor(
                  of: find.text(tip.title),
                  matching: find.byType(DabblerCard),
                )
                .first,
          );
          final whole =
              other.left > row.left - 1 && other.right < row.right + 1;
          expect(whole, tip == tips[i], reason: tip.title);
          expect(whole || !other.overlaps(row), isTrue, reason: tip.title);
        }
        expect(
          tester
              .widget<DabblerPageDots>(
                find.descendant(
                  of: rail,
                  matching: find.byType(DabblerPageDots),
                ),
              )
              .index,
          i,
        );
        if (i == tips.length - 1) {
          expect(forward, findsNothing);
        } else {
          expect(tester.getRect(forward).overlaps(card), isFalse);
          await tester.tap(forward);
          await settleWeb(tester);
        }
      }
    }, variant: desktop);
  }

  testWidgets('a class card keeps its status and price at the bottom', (
    tester,
  ) async {
    final item = ClassListing.fromJson(
      classRow(id: 'c', title: 'Padel Fundamentals', start: kNow),
    );
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          theme: ThemeData(
            extensions: <ThemeExtension<dynamic>>[
              DabblerColors.resolve(
                theme: DabblerTheme.active,
                brightness: Brightness.light,
              ),
            ],
          ),
          home: Column(
            children: <Widget>[
              ClassCard(item: item),
              SizedBox(height: 260, child: ClassCard(item: item)),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    double foot(int i) {
      final card = find.byType(ClassCard).at(i);
      final last = find.descendant(of: card, matching: find.byType(Text)).last;
      return tester.getRect(card).bottom - tester.getRect(last).bottom;
    }

    expect(tester.getSize(find.byType(ClassCard).at(1)).height, 260);
    expect(foot(1), foot(0));
  });

  testWidgets('every tab opened is one step of the browser\'s history, and '
      'Back and Forward walk them', (tester) async {
    final entries = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.navigation,
      (call) async {
        if (call.method == 'routeInformationUpdated') {
          final a = call.arguments as Map;
          if (a['replace'] != true) entries.add('${a['uri']}');
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.navigation,
        null,
      ),
    );
    await pumpWeb(tester, size: wideWindow);
    entries.clear();
    for (final id in <String>['venues', 'play', 'classes']) {
      await openTab(tester, id);
    }
    expect(entries, <String>['/venues', '/play', '/classes']);

    Future<void> browserGoes(String to) async {
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        SystemChannels.navigation.name,
        SystemChannels.navigation.codec.encodeMethodCall(
          MethodCall('pushRouteInformation', <String, dynamic>{
            'location': to,
            'state': null,
          }),
        ),
        (_) {},
      );
      await settleWeb(tester);
    }

    entries.clear();
    for (final id in <String>['play', 'venues', 'play', 'classes']) {
      await browserGoes('/$id');
      expect(_active(tester), id);
    }
    expect(entries, isEmpty);
  }, variant: desktop);
}
