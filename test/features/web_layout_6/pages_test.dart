// What a real browser showed of pages on a large window, and of a section page
// opened by its address on a phone (KAN-1127).
import 'dart:io';

import 'package:dabbler/core/config/notification_preference.dart';
import 'package:dabbler/services/notifications/push_prompt_preference.dart';
import 'package:dabbler/core/providers/locale_provider.dart';
import 'package:dabbler/features/notifications/presentation/widgets/notif_chips.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';
import '../../support/routed_page.dart';
import '../web_layout_4/app_support.dart';

const _ar = Locale('ar');

String? _marked(WidgetTester t) => t
    .widget<DabblerSideNavigation>(find.byType(DabblerSideNavigation).last)
    .active;

void main() {
  setUpAll(() async {
    await initRoutedPages();
    // Home would ask Firebase, which a test has not.
    await PushPromptPreference.save(
      NotificationPreference.never,
      cooldown: Duration.zero,
    );
    await loadRenderFonts();
  });

  for (final locale in const [Locale('en'), _ar]) {
    testWidgets('the Notifications title is whole beside Back ($locale)', (
      t,
    ) async {
      await openApp(
        t,
        size: wide,
        at: RoutePaths.notifications,
        below: RoutePaths.aboutTerms,
        locale: locale,
      );
      expect(find.byKey(const ValueKey('notif-header-back')), findsOneWidget);
      final title = find.descendant(
        of: find.byKey(const ValueKey('notif-header-title')).first,
        matching: find.byType(RichText),
      );
      expect(t.renderObject<RenderParagraph>(title).didExceedMaxLines, isFalse);
      expect(find.byKey(const ValueKey('notif-mark-all-read')), findsOneWidget);
      await closeApp(t);
    });
  }

  testWidgets('the filter chips have arrows, not on a phone', (t) async {
    final arrow = find.descendant(
      of: find.byType(ChipsRow),
      matching: find.byKey(DabblerRailArrows.forwardKey),
    );
    await openApp(t, size: wide, at: RoutePaths.notifications);
    expect(arrow, findsWidgets);
    await t.tap(arrow.first);
    await settle(t);
    expect(find.byKey(DabblerRailArrows.backKey), findsWidgets);
    await resize(t, phone);
    expect(arrow, findsNothing);
    await closeApp(t);
  });

  for (final (path, up) in const [
    ('/settings/location', '/settings'),
    ('/settings/privacy', '/settings'),
    ('/settings/language', '/settings'),
    ('/settings/notifications', '/settings'),
    ('/help/contact', '/settings'),
    ('/settings', RoutePaths.home),
    ('/messaging', RoutePaths.home),
    (RoutePaths.notifications, RoutePaths.home),
  ]) {
    testWidgets('$path by address on a phone goes back to $up', (t) async {
      await openApp(t, size: phone, at: path);
      final back = find.byWidgetPredicate(
        (w) => w is DabblerIcon && w.name == DabblerNavigationTopBar.backIcon,
      );
      expect(back, findsOneWidget);
      await t.tap(back);
      await settle(t);
      expect(address, up);
      await closeApp(t);
    });
  }

  testWidgets('the same after a large window gets small', (t) async {
    await openApp(t, size: wide, at: '/settings/location');
    await resize(t, phone);
    await t.tap(
      find.byWidgetPredicate(
        (w) => w is DabblerIcon && w.name == DabblerNavigationTopBar.backIcon,
      ),
    );
    await settle(t);
    expect(address, '/settings');
    await closeApp(t);
  });

  testWidgets('pages the menu has no entry for mark none', (t) async {
    for (final path in const [
      '/messaging',
      RoutePaths.notifications,
      '/settings',
      '/settings/location',
      RoutePaths.profile,
    ]) {
      await openApp(t, size: wide, at: path);
      expect(_marked(t), isNull, reason: path);
      await closeApp(t);
      await openApp(t, size: wide, at: path, below: RoutePaths.aboutTerms);
      expect(_marked(t), isNull, reason: '$path pushed');
      await closeApp(t);
    }
    await openApp(t, size: wide, at: RoutePaths.aboutTerms);
    expect(_marked(t), isNotNull);
    await closeApp(t);
  });

  testWidgets('Add a place stands under the places, over them on a phone', (
    t,
  ) async {
    final button = find.byWidgetPredicate(
      (w) => w is DabblerButton && w.icon == 'location-add',
    );
    DabblerPage page() => t.widget<DabblerPage>(
      find.ancestor(of: button, matching: find.byType(DabblerPage)).first,
    );
    await openApp(t, size: const Size(1366, 620), at: '/settings/location');
    expect(page().bottomOverlay, isNull);
    final list = find.descendant(
      of: find.ancestor(of: button, matching: find.byType(DabblerPage)).first,
      matching: find.byType(Scrollable),
    );
    if (list.evaluate().isNotEmpty) {
      expect(
        t.getRect(list.first).bottom,
        lessThanOrEqualTo(t.getRect(button).top),
      );
    }
    await resize(t, phone);
    expect(page().bottomOverlay, isNotNull);
    await closeApp(t);
  });

  testWidgets('/settings/language switches the app itself', (t) async {
    await openApp(t, size: wide, at: '/settings/language');
    final container = ProviderScope.containerOf(
      t.element(find.byType(DabblerPageLayout).first),
    );
    expect(container.read(localeProvider).languageCode, 'en');
    await t.tap(find.text('English · English'));
    await settle(t);
    await t.tap(find.textContaining('العربية').last);
    await settle(t);
    expect(container.read(localeProvider).languageCode, 'ar');
    expect(find.textContaining('العربية'), findsWidgets);
    await container.read(localeProvider.notifier).setLocale(const Locale('en'));
    await closeApp(t);
  });

  for (final size in const [Size(1280, 600), Size(1366, 620)]) {
    testWidgets('the log-in fields are in sight at $size', (t) async {
      final open = await openRoutedPage(
        t,
        routedPageAt('/enter-password'),
        size: size,
        signedIn: false,
      );
      await settle(t);
      final fields = find.byType(EditableText);
      expect(fields.hitTestable(), findsNWidgets(2));
      final button = find.byWidgetPredicate(
        (w) => w is DabblerButton && w.fullWidth,
      );
      expect(
        t.getRect(fields.last).bottom,
        lessThan(t.getRect(button.first).top),
      );
      expect(t.getRect(button.first).bottom, lessThan(size.height));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(minutes: 1));
      open.router.dispose();
    });
  }

  test('every row that scrolls sideways has arrows', () {
    final bare = [
      for (final f in Directory('lib').listSync(recursive: true))
        if (f is File && f.path.endsWith('.dart'))
          if (f.readAsStringSync() case final code
              when code.contains('scrollDirection: Axis.horizontal') &&
                  !code.contains('DabblerRailArrows('))
            f.path,
    ];
    expect(bare, isEmpty);
  });
}
