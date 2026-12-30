// The page layout rule (`WEB-LAYOUT.md`): every routed page is one of the eight
// page types and leaves its width to the layout. How to add a page:
// "How to add a page" in `CONVENTIONS.md`.
//
// Two halves:
// - the app's real route table is walked and every page opened in a wide
//   window: it must name a type and be laid out as that type;
// - `lib/` is read for page widths, window breakpoints and page routes of its
//   own.
import 'dart:io';

import 'package:dabbler/app/app_router.dart';
import 'package:dabbler/core/services/location_service.dart';
import 'package:dabbler/features/games/presentation/widgets/game_composer_sheet_page.dart';
import 'package:dabbler/utils/transitions/page_transitions.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../features/web_layout_4/app_support.dart' show settle, wide;
import '../support/routed_page.dart';

// ── Every routed page has a type ─────────────────────────────────────────────

/// What breaks the rule on the page at [r], or null.
Future<String?> _pageProblem(WidgetTester tester, RoutedPage r) async {
  const untyped =
      'has no page type. Give the route a pageBuilder that returns one of the '
      'pages of lib/utils/transitions/page_transitions.dart, with its '
      'pageType.';
  if (r.route.pageBuilder == null) return '${r.path} $untyped';

  final open = await openRoutedPage(tester, r, size: wide);
  Page<dynamic>? page() => open.page;

  String? look(String when) {
    final p = page();
    if (p is! TypedPage) return '${r.path} $untyped';
    // These two are the panel themselves.
    if (p is AdaptiveModalPage || p is GameComposerSheetPage) return null;
    final type = (p as TypedPage).pageType;
    final drawn = find.byType(DabblerPageLayout).evaluate();
    if (drawn.isEmpty) {
      return '${r.path} says it is a ${type.name} page, but its screen $when '
          'is not laid out as one. Build the screen on '
          'DabblerPageLayout(type: DabblerPageType.${type.name}, …), in its '
          'loading, empty and error states too.';
    }
    final is_ = (drawn.first.widget as DabblerPageLayout).type;
    return is_ == type
        ? null
        : '${r.path} says it is a ${type.name} page in its route, and its '
              'screen $when is laid out as ${is_.name}. Make them the same.';
  }

  await tester.pump(const Duration(milliseconds: 500));
  var problem = look('as it opens');
  await settle(tester, 4);
  problem ??= look('once it has loaded');
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(minutes: 1));
  // Explore starts a clock it never stops; it is one for the whole app.
  if (r.path == RoutePaths.sportsExplore) LocationService().dispose();
  open.router.dispose();
  return problem;
}

// ── No widths, breakpoints or page routes in `lib/` ──────────────────────────

/// `path:part of the line` -> why it may. An entry that is not needed fails.
const Map<String, String> _allowed = <String, String>{
  'lib/core/feedback/notification_popup_presenter.dart:'
          'maxWidth: DabblerWindowSize.of(context).isPhone':
      'A notification over the page, not a page: the width of a short message.',
  'lib/features/profile/presentation/screens/profile/'
          'sport_profile_screen.dart:DabblerSportTrackerFrame.tabsWidth':
      'A row of tabs inside the page, at the width the design draws it.',
  'lib/features/classes/presentation/widgets/class_tags.dart:nameCap':
      'A partner name inside a card, so it leaves the place some room.',
  'lib/features/app_boot/startup_splash.dart:composition.bounds.width':
      'The splash animation, never larger than it is drawn. Not a page.',
  'lib/utils/constants/profile_constants.dart:maxImageWidth':
      'The size a picked photo is saved at, not a width on screen.',
  'lib/features/social/presentation/widgets/post_media_carousel.dart:'
          'PageRouteBuilder<void>':
      'The full-screen photo viewer over the page (section 4 of the rule).',
  'lib/features/classes/presentation/widgets/class_outcome_screens.dart:'
          'PageRouteBuilder<ClassOutcomeChoice>':
      'The booked and waitlist screens over a class; they return a choice and '
      'are laid out as a details page.',
};

const String _useLayout =
    'a page takes its width from its type. Use DabblerPageLayout(type: …), and '
    'DabblerPageLayout.contentWidthOf for a part of a page';
const String _useSize =
    'ask DabblerWindowSize.of(context) for isPhone or isWide, or let '
    'DabblerCardGridBuilder count the cards in a row';
const String _useRoute =
    'open pages with a route, or with FramedPageRoute from '
    'page_transitions.dart, which asks for the page type';

/// Comments and text blanked, offsets and lines kept.
String _codeOnly(String source) => source.replaceAllMapped(
  RegExp(
    r"//[^\n]*|/\*[\s\S]*?\*/|'''[\s\S]*?'''|"
    r"'(?:\\.|[^'\\\n])*'|"
    r'"(?:\\.|[^"\\\n])*"',
  ),
  (m) => m[0]!.replaceAll(RegExp(r'[^\n]'), ' '),
);

/// The argument starting at [from], up to its comma or closing bracket.
String _argument(String code, int from) {
  var depth = 0;
  for (var i = from; i < code.length; i++) {
    final c = code[i];
    if ('([{'.contains(c)) depth++;
    if (')]}'.contains(c) && depth-- == 0) return code.substring(from, i);
    if (c == ',' && depth == 0) return code.substring(from, i);
  }
  return code.substring(from);
}

final RegExp _cap = RegExp(r'\bmaxContentWidth\s*:');
final RegExp _box = RegExp(r'\bBoxConstraints(?:\s*\.\s*\w+)?\s*\(');
final RegExp _boxWidth = RegExp(r'\b(?:maxWidth|width)\s*:');
final RegExp _sized = RegExp(r'\b(?:SizedBox|Container)\s*\(\s*width\s*:');
final RegExp _phoneColumn = RegExp(r'\breadableWidth\b');
final RegExp _widthConst = RegExp(
  r'\bconst\s+(?:double\s+|int\s+)?\w*(?:[wW]idth|[bB]reakpoint)\w*\s*=\s*'
  r'(\d+)',
);
final RegExp _edges = RegExp(
  r'\bDabblerWindowSize\s*\.\s*(?:mediumFrom|wideFrom)',
);
final RegExp _pageRoute = RegExp(
  r'\b(?:MaterialPageRoute|CupertinoPageRoute|PageRouteBuilder|MaterialPage|'
  r'CupertinoPage|NoTransitionPage|CustomTransitionPage)\b(?=\s*[<(])',
);

const String _side = r'\s*\.\s*(?:width|shortestSide|longestSide)\b';
const String _media =
    r'MediaQuery\s*\.\s*(?:sizeOf\s*\([^()]*\)|of\s*\([^()]*\)\s*\.\s*size)';

/// The window's width compared with anything, or a box's with a number.
Iterable<RegExp> _comparisons(String code) sync* {
  final sizes = <String>[
    _media,
    for (final m in RegExp('\\b(\\w+)\\s*=\\s*$_media\\s*;').allMatches(code))
      '\\b${m[1]}',
  ];
  final widths = <String>[for (final s in sizes) '$s$_side'];
  final named = <String>[
    for (final w in widths)
      for (final m in RegExp('\\b(\\w+)\\s*=\\s*$w\\s*;').allMatches(code))
        '\\b${m[1]}\\b(?!\\s*[.(])',
  ];
  final any = '(?:${[...widths, ...named].join('|')})';
  yield RegExp('$any\\s*[<>]=?|[<>]=?\\s*$any');
  const box = r'\b\w+\s*\.\s*maxWidth\b';
  const number = r'(?:\d|_?k[A-Z])';
  yield RegExp(
    '$box\\s*[<>]=?\\s*$number|\\b\\d+(?:\\.\\d+)?\\s*[<>]=?\\s*$box',
  );
}

/// The rule's breaches in [source], as `path:line  text  -> what to do`.
List<String> findLayoutBreaches(
  String path,
  String source, {
  Map<String, String> allowed = _allowed,
  Set<String>? used,
}) {
  final code = _codeOnly(source);
  final hits = <int, String>{};
  bool ours(String value) =>
      value.contains('contentWidthOf(') || value.trim() == 'double.infinity';

  for (final m in _cap.allMatches(code)) {
    if (!ours(_argument(code, m.end))) hits[m.start] = _useLayout;
  }
  for (final m in _box.allMatches(code)) {
    // The whole call, then its width arguments.
    var depth = 1, end = m.end;
    while (end < code.length && depth > 0) {
      if (code[end] == '(') depth++;
      if (code[end] == ')') depth--;
      end++;
    }
    for (final w in _boxWidth.allMatches(code.substring(m.end, end))) {
      if (!ours(_argument(code, m.end + w.end))) {
        hits[m.end + w.start] = _useLayout;
      }
    }
  }
  for (final m in _sized.allMatches(code)) {
    final n = double.tryParse(_argument(code, m.end).trim());
    if (n != null && n >= 300) hits[m.start] = _useLayout;
  }
  for (final m in _phoneColumn.allMatches(code)) {
    hits[m.start] = _useLayout;
  }
  for (final m in _widthConst.allMatches(code)) {
    if (int.parse(m[1]!) >= 300) hits[m.start] = _useLayout;
  }
  for (final m in _edges.allMatches(code)) {
    hits[m.start] = _useSize;
  }
  for (final re in _comparisons(code)) {
    for (final m in re.allMatches(code)) {
      hits[m.start] = _useSize;
    }
  }
  for (final m in _pageRoute.allMatches(code)) {
    hits[m.start] = _useRoute;
  }

  final out = <String>{};
  for (final MapEntry(key: at, value: help) in hits.entries) {
    final start = source.lastIndexOf('\n', at) + 1;
    final stop = source.indexOf('\n', at);
    final text = source
        .substring(start, stop < 0 ? source.length : stop)
        .trim();
    final ok = allowed.keys.where((e) {
      final cut = e.indexOf('.dart') + 5;
      return e.substring(0, cut) == path && text.contains(e.substring(cut + 1));
    });
    used?.addAll(ok);
    if (ok.isNotEmpty) continue;
    final line = '\n'.allMatches(source.substring(0, at)).length + 1;
    out.add('$path:$line  $text\n    -> $help.');
  }
  return out.toList();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(initRoutedPages);

  // Off mobile, Home never asks the push-permission plugin.
  final desktop = TargetPlatformVariant.only(TargetPlatform.macOS);

  group('a routed page has a type and is laid out as it:', () {
    for (final r in routedPages(AppRouter.router.configuration.routes)) {
      testWidgets(r.path, (tester) async {
        final problem = await _pageProblem(tester, r);
        expect(problem, isNull, reason: problem);
      }, variant: desktop);
    }
  });

  group('the check on the pages sees', () {
    Future<String?> open(
      WidgetTester t, {
      GoRouterPageBuilder? page,
      GoRouterWidgetBuilder? builder,
    }) => _pageProblem(t, (
      path: '/x',
      route: GoRoute(path: '/x', pageBuilder: page, builder: builder),
    ));
    FadeTransitionPage feed(Widget child) =>
        FadeTransitionPage(pageType: DabblerPageType.feed, child: child);

    testWidgets('a route with no page of ours', (t) async {
      expect(
        await open(t, builder: (_, _) => const SizedBox()),
        contains('no page type'),
      );
      expect(
        await open(
          t,
          page: (_, _) => const MaterialPage<void>(child: SizedBox()),
        ),
        contains('no page type'),
      );
    });

    testWidgets('a screen that is not laid out', (t) async {
      expect(
        await open(
          t,
          page: (_, _) => feed(const DabblerPage(body: SizedBox())),
        ),
        contains('is not laid out as one'),
      );
    });

    testWidgets('a screen of another type', (t) async {
      expect(
        await open(
          t,
          page: (_, _) => feed(
            const DabblerPageLayout(
              type: DabblerPageType.form,
              child: SizedBox(),
            ),
          ),
        ),
        contains('laid out as form'),
      );
    });

    testWidgets('nothing wrong with a right one', (t) async {
      expect(
        await open(
          t,
          page: (_, _) => feed(
            const DabblerPageLayout(
              type: DabblerPageType.feed,
              child: SizedBox(),
            ),
          ),
        ),
        isNull,
      );
    });
  });

  test('no page width, window breakpoint or page route of its own', () {
    final found = <String>[];
    final used = <String>{};
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final path = entity.path.replaceAll(r'\', '/');
      // The app's half of the layout: the pages the routes return.
      if (path.startsWith('lib/utils/transitions/')) continue;
      found.addAll(
        findLayoutBreaches(path, entity.readAsStringSync(), used: used),
      );
    }
    expect(
      found,
      isEmpty,
      reason: 'See "How to add a page" in CONVENTIONS.md.\n${found.join('\n')}',
    );
    expect(
      _allowed.keys.toSet().difference(used),
      isEmpty,
      reason: 'These exceptions are not needed any more: take them out.',
    );
  });

  test('the check on lib/ sees each breach', () {
    const breaches = <String>[
      'DabblerPage(maxContentWidth: 720, body: x)',
      'DabblerPage(maxContentWidth: DabblerPage.readableWidth, body: x)',
      'DabblerPage(maxContentWidth: _pageWidth, body: x)',
      'ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640))',
      'ConstrainedBox(constraints: BoxConstraints(maxWidth: DabblerPageType.feed.column))',
      'ConstrainedBox(constraints: BoxConstraints.tightFor(width: 640))',
      'SizedBox(width: 480, child: x)',
      'static const double _pageWidth = 720;',
      'const kTabletBreakpoint = 768;',
      'if (MediaQuery.sizeOf(context).width > 600) {}',
      'if (MediaQuery.of(context).size.width >= 1024) {}',
      'if (600 < MediaQuery.sizeOf(context).width) {}',
      'final size = MediaQuery.sizeOf(context); final wide = size.width > 900;',
      'final w = MediaQuery.sizeOf(context).width; if (w < kSmall) {}',
      'final tablet = MediaQuery.sizeOf(context).shortestSide >= 600;',
      'LayoutBuilder(builder: (_, box) => box.maxWidth > 600 ? a : b)',
      'if (size >= DabblerWindowSize.wideFrom) {}',
      'Navigator.push(context, MaterialPageRoute(builder: (_) => x));',
      'pageBuilder: (_, s) => NoTransitionPage<void>(child: x)',
    ];
    for (final b in breaches) {
      expect(findLayoutBreaches('lib/x.dart', b), isNotEmpty, reason: b);
    }
    const fine = <String>[
      'DabblerPageLayout(type: DabblerPageType.feed, child: x)',
      'maxContentWidth: DabblerPageLayout.contentWidthOf(size, DabblerPageType.cards),',
      'BoxConstraints(maxHeight: 640)',
      'BoxConstraints(maxWidth: double.infinity)',
      'final wide = DabblerWindowSize.of(context).isWide;',
      'final item = MediaQuery.sizeOf(context).width * 0.72;',
      'if (painter.width > box.maxWidth) {}',
      'SizedBox(width: 48)',
      "// was: maxWidth: 480, 'if (size.width > 600)'",
    ];
    for (final f in fine) {
      expect(findLayoutBreaches('lib/x.dart', f), isEmpty, reason: f);
    }
  });
}
