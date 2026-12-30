// KAN-1130, Web layout 3 (`WEB-LAYOUT.md` §3 type 4, §4): forms in a panel,
// sheets as dialogs, menus beside their button, messages over the content and
// the photo viewer, at the three window sizes.
import 'package:dabbler/features/auth_onboarding/presentation/providers/auth_providers.dart'
    show isAuthenticatedProvider;
import 'package:dabbler/features/create_play/presentation/screens/create_play_screen.dart';
import 'package:dabbler/features/classes/domain/class_draft.dart';
import 'package:dabbler/features/classes/presentation/screens/class_composer_screen.dart';
import 'package:dabbler/features/games/presentation/screens/game_composer_screen.dart';
import 'package:dabbler/features/games/presentation/widgets/game_composer_sheet_page.dart';
import 'package:dabbler/features/home/presentation/widgets/app_side_navigation.dart';
import 'package:dabbler/features/home/presentation/widgets/home_post_row.dart';
import 'package:dabbler/features/meetups/presentation/screens/meetup_composer_screen.dart';
import 'package:dabbler/features/profile/presentation/screens/profile_edit_screen.dart';
import 'package:dabbler/features/profile/presentation/screens/support/contact_support_screen.dart';
import 'package:dabbler/features/social/presentation/screens/post_composer_screen.dart';
import 'package:dabbler/features/social/presentation/widgets/post_media_carousel.dart';
import 'package:dabbler/features/squads/presentation/screens/create_squad_screen.dart';
import 'package:dabbler/features/venue_submissions/presentation/screens/create_venue_submission_screen.dart';
import 'package:dabbler/utils/transitions/page_transitions.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../support/connectivity_overrides.dart';
import '../../support/render_mode.dart';
import 'home_test_harness.dart';
import 'web_layout_support.dart';

Finder get _side => find.byType(DabblerSideNavigation).hitTestable();
Finder get _sheet => find.byType(DabblerSheet);
Finder get _sheetPanel =>
    find.descendant(of: _sheet, matching: find.byType(ClipRRect)).first;

Widget _form(Widget child) =>
    DabblerPageLayout.bare(type: DabblerPageType.form, child: child);

/// The app's form routes, with the pages it opens them in.
List<RouteBase> _routes() {
  GoRoute page(String path, Page<void> Function(GoRouterState s) build) =>
      GoRoute(
        path: path,
        parentNavigatorKey: shellRootKey,
        pageBuilder: (_, s) => build(s),
      );
  Page<void> axis(GoRouterState s, Widget child) => SharedAxisTransitionPage(
    key: s.pageKey,
    pageType: DabblerPageType.form,
    type: SharedAxisType.vertical,
    child: child,
  );
  return <RouteBase>[
    page('/contact', (s) => axis(s, _form(const ContactSupportScreen()))),
    page('/step0', (s) => axis(s, const CreatePlayScreen())),
    page('/venue', (s) => axis(s, _form(const CreateVenueSubmissionScreen()))),
    page('/squad', (s) => axis(s, const CreateSquadScreen())),
    page(
      '/class',
      (s) => axis(
        s,
        _form(
          ClassComposerScreen(
            draft: ClassDraft(),
            initialStep: ClassStep.type,
            onPublished: (_, _) {},
          ),
        ),
      ),
    ),
    page(
      '/me/edit',
      (s) => BottomSheetTransitionPage(
        key: s.pageKey,
        pageType: DabblerPageType.form,
        child: _form(const ProfileEditScreen()),
      ),
    ),
    page(
      '/post',
      (s) =>
          AdaptiveModalPage(key: s.pageKey, child: const PostComposerScreen()),
    ),
    page(
      '/game',
      (s) => GameComposerSheetPage(
        key: s.pageKey,
        child: const GameComposerScreen(),
      ),
    ),
  ];
}

Future<void> _pump(
  WidgetTester t,
  Size size, {
  String? open,
  Locale locale = const Locale('en'),
}) async {
  await pumpWeb(
    t,
    size: size,
    locale: locale,
    routes: _routes(),
    more: <Override>[
      onlineConnectivity(),
      isAuthenticatedProvider.overrideWithValue(true),
    ],
  );
  if (open != null) await _open(t, open);
}

BuildContext _context(WidgetTester t) => t.element(find.byType(Navigator).last);

Future<void> _open(WidgetTester t, String path) async {
  GoRouter.of(_context(t)).push(path);
  await settleWeb(t);
  await settleWeb(t);
}

Future<void> _key(WidgetTester t, LogicalKeyboardKey key) async {
  await t.sendKeyEvent(key);
  await settleWeb(t);
}

/// The form page inside its panel.
Rect _formRect(WidgetTester t) => t.getRect(
  find
      .descendant(
        of: find.byType(DabblerFormPanel),
        matching: find.byType(ClipRRect),
      )
      .first,
);

void main() {
  setUpAll(() async {
    await initHomeTestSupabase();
    await loadRenderFonts();
  });
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  final desktop = TargetPlatformVariant.only(TargetPlatform.macOS);

  group('a form page', () {
    for (final path in <String>[
      '/contact',
      '/step0',
      '/venue',
      '/squad',
      '/class',
      '/me/edit',
    ]) {
      testWidgets('$path: a page on a phone, a 560 panel above it', (t) async {
        await _pump(t, phoneWindow, open: path);
        expect(_formRect(t), Offset.zero & phoneWindow);
        expect(_side, findsNothing);

        await resize(t, mediumWindow);
        expect(_side, findsOneWidget);
        expect(_formRect(t).width, 560);
        expect(_formRect(t).center.dx, 80 + (768 - 80) / 2);

        await resize(t, wideWindow);
        expect(_formRect(t).width, 560);
        expect(_formRect(t).center.dx, 240 + (1440 - 240) / 2);
        expect(find.byType(DabblerFormPanel), findsOneWidget);
        expect(t.takeException(), isNull);
      }, variant: desktop);
    }

    testWidgets('a resize keeps what was typed', (t) async {
      await _pump(t, wideWindow, open: '/venue');
      await t.enterText(find.byType(EditableText).first, 'Al Quoz');
      for (final size in <Size>[phoneWindow, mediumWindow, wideWindow]) {
        await resize(t, size);
        expect(find.text('Al Quoz'), findsOneWidget);
      }
    }, variant: desktop);

    testWidgets('a toast over it is centred on the content', (t) async {
      await _pump(t, wideWindow);
      // The app mounts the shell in this one (`home_shell_route.dart`).
      await _open(t, '/contact');
      DabblerToastProvider.of(
        _context(t),
      ).show(const DabblerToastSpec(message: 'Saved'));
      await settleWeb(t);
      final Rect toast = t.getRect(find.byType(DabblerToast));
      expect(toast.width, 420);
      expect(toast.center.dx, 240 + (1440 - 240) / 2);
      await resize(t, phoneWindow);
      expect(t.getCenter(find.byType(DabblerToast)).dx, 195);
      await t.pump(const Duration(seconds: 10));
    }, variant: desktop);
  });

  group('a composer', () {
    testWidgets('post: a panel of 560, Esc closes, a resize keeps the text', (
      t,
    ) async {
      final Finder composer = find.byType(PostComposerScreen);
      await _pump(t, wideWindow, open: '/post');
      final Rect r = t.getRect(composer);
      expect(r.width, 560);
      expect(r.center.dx, 720);
      expect(r.height, lessThanOrEqualTo(900 * 0.8 + 0.5));
      await t.enterText(find.byType(EditableText).first, 'Padel tonight?');
      final state = t.state(composer);

      await resize(t, phoneWindow);
      expect(t.getRect(composer).bottom, 844);
      expect(t.getSize(composer).width, 390);
      expect(find.text('Padel tonight?'), findsOneWidget);
      await resize(t, wideWindow);
      expect(t.state(composer), same(state));
      expect(composer, findsOneWidget);

      // What was typed is not dropped without a question (KAN-1127).
      await _key(t, LogicalKeyboardKey.escape);
      expect(composer, findsOneWidget);
      await t.tap(find.text('Discard'));
      await settleWeb(t);
      await settleWeb(t);
      expect(composer, findsNothing);
    }, variant: desktop);

    testWidgets('game: the same panel', (t) async {
      await _pump(t, wideWindow, open: '/game');
      expect(t.getRect(_sheetPanel).width, 560);
      expect(t.getRect(_sheetPanel).center.dx, 720);
      expect(t.getRect(_sheetPanel).height, lessThanOrEqualTo(900 * 0.8 + 0.5));
      await resize(t, phoneWindow);
      expect(t.getRect(_sheetPanel).bottom, 844);
      expect(find.byType(GameComposerScreen), findsOneWidget);
      await resize(t, wideWindow);
      await _key(t, LogicalKeyboardKey.escape);
      expect(_sheet, findsNothing);
    }, variant: desktop);

    testWidgets('meetup: the same panel', (t) async {
      await _pump(t, wideWindow);
      showMeetupComposerSheet(_context(t));
      await settleWeb(t);
      await settleWeb(t);
      expect(t.getRect(_sheetPanel).width, 560);
      expect(find.byType(MeetupComposerScreen), findsOneWidget);
    }, variant: desktop);
  });

  group("a post's options", () {
    Finder more() => find
        .descendant(
          of: find.byType(HomePostRow),
          matching: find.byWidgetPredicate(
            (w) => w is DabblerIcon && w.name == 'more-circle',
          ),
        )
        .first;

    testWidgets('are a menu beside the button', (t) async {
      await _pump(t, wideWindow);
      final Offset button = t.getCenter(more());
      await t.tapAt(button);
      await settleWeb(t);
      final Rect menu = t.getRect(_sheetPanel);
      expect(menu.width, DabblerSheet.menuPanelWidth);
      expect((menu.top - button.dy).abs(), lessThan(40));
      await t.tapAt(const Offset(1400, 880));
      await settleWeb(t);
      expect(_sheet, findsNothing);
    }, variant: desktop);

    testWidgets('are the bottom sheet on a phone', (t) async {
      await _pump(t, phoneWindow);
      await t.tapAt(t.getCenter(more()));
      await settleWeb(t);
      expect(t.getRect(_sheetPanel).bottom, 844);
    }, variant: desktop);
  });

  group('the photo viewer', () {
    Future<void> view(WidgetTester t, Size size, {bool ar = false}) async {
      await _pump(t, size, locale: Locale(ar ? 'ar' : 'en'));
      PostMediaCarousel.openViewer(_context(t), const <String>[
        'https://example.test/a.png',
        'https://example.test/b.png',
        'https://example.test/c.png',
      ], 0);
      await settleWeb(t);
      await settleWeb(t);
    }

    testWidgets('arrows, arrow keys and Esc on a wide window', (t) async {
      await view(t, wideWindow);
      expect(t.getSize(find.byType(MediaViewer)), wideWindow);
      expect(
        t
            .widget<DabblerImage>(
              find.descendant(
                of: find.byType(MediaViewer),
                matching: find.byType(DabblerImage),
              ),
            )
            .fit,
        BoxFit.scaleDown,
      );
      await t.tap(find.byKey(DabblerViewerArrows.nextKey));
      await settleWeb(t);
      expect(find.text('2/3'), findsOneWidget);
      await _key(t, LogicalKeyboardKey.arrowRight);
      expect(find.text('3/3'), findsOneWidget);
      await _key(t, LogicalKeyboardKey.arrowRight);
      expect(find.text('3/3'), findsOneWidget);
      await _key(t, LogicalKeyboardKey.arrowLeft);
      expect(find.text('2/3'), findsOneWidget);
      await _key(t, LogicalKeyboardKey.escape);
      expect(find.byType(MediaViewer), findsNothing);
    }, variant: desktop);

    testWidgets('mirrored in Arabic', (t) async {
      await view(t, wideWindow, ar: true);
      expect(
        t.getCenter(find.byKey(DabblerViewerArrows.nextKey)).dx,
        lessThan(200),
      );
      await _key(t, LogicalKeyboardKey.arrowLeft);
      expect(find.text('2/3'), findsOneWidget);
    }, variant: desktop);

    testWidgets('no arrows on a phone', (t) async {
      await view(t, phoneWindow);
      expect(find.byKey(DabblerViewerArrows.nextKey), findsNothing);
    }, variant: desktop);
  });

  testWidgets('the shell reports the space beside the navigation', (t) async {
    await _pump(t, wideWindow);
    expect(DabblerContentArea.start.value, 0);
    await _open(t, '/contact');
    expect(find.byType(BesideNavigation), findsOneWidget);
    expect(DabblerContentArea.start.value, 240);
    await resize(t, mediumWindow);
    await t.pump();
    expect(DabblerContentArea.start.value, 80);
  }, variant: desktop);
}
