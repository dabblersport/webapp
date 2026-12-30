// Web layout 5 (KAN-1132): reading pages at 680 with the navigation beside
// them, and focus pages at 480 with none.
import 'package:dabbler/utils/transitions/page_transitions.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';
import '../../support/routed_page.dart';
import '../web_layout_4/app_support.dart' show medium, phone, settle, wide;

const _laptop = Size(1280, 600);
const _ar = Locale('ar');

const _reading = ['/about/terms', '/about/privacy', '/about/licenses'];

/// Focus pages with a main button at the bottom.
const _steps = [
  '/landing',
  '/auth-welcome',
  '/email_input',
  '/otp_verification',
  '/enter-password',
  '/forgot-password',
  '/reset-password',
  '/create-user-info',
  '/intent-selection',
  '/interests-selection',
  '/set-username',
];

Finder get _nav => find.byType(DabblerSideNavigation);

Future<void> _close(WidgetTester t, OpenPage open) async {
  expect(t.takeException(), isNull);
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(minutes: 1));
  open.router.dispose();
}

Future<OpenPage> _open(
  WidgetTester t,
  String path, {
  Size size = wide,
  Locale locale = const Locale('en'),
  bool signedIn = true,
}) async {
  final open = await openRoutedPage(
    t,
    routedPageAt(path),
    size: size,
    locale: locale,
    signedIn: signedIn,
  );
  await settle(t);
  return open;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await initRoutedPages();
    await loadRenderFonts();
  });

  group('reading', () {
    for (final path in [..._reading, '/news/:newsId']) {
      testWidgets('$path is 680 wide beside the navigation', (t) async {
        final open = await _open(t, path);
        expect(_nav, findsOneWidget);
        final scroll = t.getSize(
          find
              .descendant(
                of: find.byType(DabblerPageLayout),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(scroll.width, 680);
        await _close(t, open);
      });
    }

    testWidgets('no navigation before signing in', (t) async {
      final open = await _open(t, '/about/terms', signedIn: false);
      expect(_nav, findsNothing);
      await _close(t, open);
    });

    testWidgets('a phone fills the window', (t) async {
      final open = await _open(t, '/about/terms', size: phone);
      expect(_nav, findsNothing);
      expect(t.getSize(find.byType(Scrollable).last).width, phone.width);
      await _close(t, open);
    });

    testWidgets('Arabic puts the navigation on the right', (t) async {
      final open = await _open(t, '/about/terms', locale: _ar);
      expect(
        t.getCenter(_nav).dx,
        greaterThan(t.getCenter(find.byType(Scrollable).last).dx),
      );
      await _close(t, open);
    });
  });

  group('focus', () {
    for (final path in _steps) {
      for (final size in const [medium, _laptop, wide]) {
        testWidgets('$path at ${size.width.toInt()} is a centred 480 with a '
            'button as wide', (t) async {
          final open = await _open(t, path, size: size);
          expect(_nav, findsNothing);
          final button = t.getRect(
            find
                .byWidgetPredicate((w) => w is DabblerButton && w.fullWidth)
                .first,
          );
          expect(button.center.dx, closeTo(size.width / 2, 0.5));
          // The 480 column less the 24 the steps keep on each side.
          expect(button.width, 480 - 24 * 2);
          expect(button.bottom, lessThanOrEqualTo(size.height));
          await _close(t, open);
        });
      }
    }

    for (final path in [
      '/email_input',
      '/enter-password',
      '/forgot-password',
      '/reset-password',
      '/set-username',
    ]) {
      testWidgets('$path keeps its button above a tablet keyboard', (t) async {
        final open = await _open(t, path, size: medium);
        await t.showKeyboard(find.byType(EditableText).first);
        t.view.viewInsets = const FakeViewPadding(bottom: 400);
        await settle(t);
        final keyboard = medium.height - 400;
        final button = t.getRect(
          find
              .byWidgetPredicate((w) => w is DabblerButton && w.fullWidth)
              .first,
        );
        expect(button.bottom, lessThanOrEqualTo(keyboard));
        expect(
          t.getRect(find.byType(EditableText).first).bottom,
          lessThanOrEqualTo(keyboard),
        );
        await _close(t, open);
      });
    }

    testWidgets('a resize keeps what was typed', (t) async {
      final open = await _open(t, '/email_input', size: phone);
      await t.enterText(find.byType(EditableText).first, 'sam@example.com');
      for (final size in const [medium, wide, _laptop, phone]) {
        t.view.physicalSize = size;
        await settle(t);
        expect(find.text('sam@example.com'), findsOneWidget);
      }
      await _close(t, open);
    });

    testWidgets('a resize keeps the landing step', (t) async {
      final open = await _open(t, '/landing', size: phone);
      final first = t
          .widgetList<Text>(find.byType(Text))
          .map((w) => w.data)
          .toList();
      await t.tap(
        find.byWidgetPredicate((w) => w is DabblerButton && w.fullWidth).first,
      );
      await settle(t);
      List<String?> texts() =>
          t.widgetList<Text>(find.byType(Text)).map((w) => w.data).toList();
      final second = texts();
      expect(second, isNot(first));
      t.view.physicalSize = wide;
      await settle(t);
      expect(texts(), second);
      await _close(t, open);
    });

    testWidgets('Tab goes from the email to the password', (t) async {
      final open = await _open(t, '/enter-password', size: _laptop);
      final fields = find.byType(EditableText);
      await t.tap(fields.first);
      await t.pump();
      for (var i = 0; i < 4; i++) {
        if (t.widget<EditableText>(fields.last).focusNode.hasFocus) break;
        await t.sendKeyEvent(LogicalKeyboardKey.tab);
        await settle(t, 3);
      }
      expect(t.widget<EditableText>(fields.last).focusNode.hasFocus, isTrue);
      // The page scrolls it out from under the buttons on a short window.
      expect(
        t.getRect(fields.last).bottom,
        lessThanOrEqualTo(
          t
              .getRect(
                find
                    .byWidgetPredicate((w) => w is DabblerButton && w.fullWidth)
                    .first,
              )
              .top,
        ),
      );
      await _close(t, open);
    });
  });

  testWidgets('a page a widget pushes keeps the navigation', (t) async {
    final open = await _open(t, '/about/terms');
    Navigator.of(t.element(find.byType(DabblerPageLayout).first)).push(
      FramedPageRoute<void>(
        pageType: DabblerPageType.details,
        builder: (_) => const DabblerPageLayout(
          type: DabblerPageType.details,
          child: Text('over'),
        ),
      ),
    );
    await settle(t);
    expect(find.text('over'), findsOneWidget);
    expect(_nav, findsOneWidget);
    await _close(t, open);
  });
}
