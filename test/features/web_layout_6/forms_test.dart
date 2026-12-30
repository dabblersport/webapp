// How a form closes on a large window (KAN-1127): Esc and the X, by address and
// pushed, and never throwing away what was typed without asking.
import 'package:dabbler/core/config/notification_preference.dart';
import 'package:dabbler/services/notifications/push_prompt_preference.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../web_layout_4/app_support.dart';

const _forms = [
  RoutePaths.createPlay,
  RoutePaths.createVenueSubmission,
  '/profile/edit',
  RoutePaths.socialCreatePost,
];

Finder get _question => find.byType(DabblerDialog);

/// A field of the open form: the page under it may have one too.
Finder get _typable => find.byType(EditableText).hitTestable().first;

Future<void> _esc(WidgetTester t) async {
  await t.sendKeyEvent(LogicalKeyboardKey.escape);
  await settle(t);
}

void main() {
  setUpAll(() async {
    await initApp();
    // Home would ask Firebase, which a test has not.
    await PushPromptPreference.save(
      NotificationPreference.never,
      cooldown: Duration.zero,
    );
  });

  for (final path in _forms) {
    testWidgets('Esc closes $path, pushed and by address', (t) async {
      await openApp(t, size: wide, at: path, below: RoutePaths.notifications);
      expect(pages, 2);
      await _esc(t);
      expect(_question, findsNothing);
      expect(pages, 1);
      await closeApp(t);

      await openApp(t, size: wide, at: path);
      expect(address, path);
      await _esc(t);
      expect(address, isNot(path));
      await closeApp(t);
    });
  }

  for (final path in _forms.skip(1)) {
    testWidgets('$path asks before it drops what was typed', (t) async {
      await openApp(t, size: wide, at: path, below: RoutePaths.notifications);
      await t.enterText(_typable, 'Something typed');
      await settle(t);
      await _esc(t);
      expect(_question, findsOneWidget);
      // Esc answers the question with "keep".
      await _esc(t);
      expect(_question, findsNothing);
      expect(find.text('Something typed'), findsWidgets);
      expect(pages, 2);

      await _esc(t);
      await t.tap(find.text('Discard'));
      await settle(t);
      expect(pages, 1);
      await closeApp(t);
    });
  }

  for (final path in _forms.take(3)) {
    testWidgets('$path has an X on a large window, not on a phone', (t) async {
      final x = find.descendant(
        of: find.byType(DabblerNavigationTopBar),
        matching: find.byWidgetPredicate(
          (w) => w is DabblerIcon && w.name == 'close-circle',
        ),
      );
      await openApp(t, size: wide, at: path, below: RoutePaths.notifications);
      expect(x, findsOneWidget);
      await t.tap(x);
      await settle(t);
      expect(pages, 1);
      await closeApp(t);
    });
  }

  testWidgets('a phone closes without a question, as before', (t) async {
    for (final close in [() => _esc(t), t.binding.handlePopRoute]) {
      await openApp(
        t,
        size: phone,
        at: '/profile/edit',
        below: RoutePaths.notifications,
      );
      await t.enterText(_typable, 'Something typed');
      expect(pages, 2);
      await close();
      await settle(t);
      expect(_question, findsNothing);
      expect(pages, 1);
      await closeApp(t);
    }
  });
}
