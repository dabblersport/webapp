// Web layout 4 (KAN-1131): Messages, Settings and Notifications as a list and
// its open item, on the app's real router.
import 'dart:math' as math;

import 'package:dabbler/core/navigation/list_detail_section.dart';
import 'package:dabbler/features/messaging/presentation/screens/game_chat_screen.dart';
import 'package:dabbler/features/messaging/presentation/screens/messages_list_screen.dart';
import 'package:dabbler/features/profile/presentation/screens/settings/account_management_screen.dart';
import 'package:dabbler/features/profile/presentation/screens/settings/settings_screen.dart';
import 'package:dabbler/features/profile/presentation/screens/theme_settings_screen.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_support.dart';

const _list = '/messaging';
String _chat(int i) => '/messaging/thread/conv-d$i';

Finder _row(int i) => find.text('Person $i');
Finder get _composer => find.descendant(
  of: find.byType(GameChatScreen),
  matching: find.byType(EditableText),
);
String _draft(WidgetTester t) =>
    t.widget<EditableText>(_composer).controller.text;

ScrollPosition _listScroll(WidgetTester t) => t
    .stateList<ScrollableState>(
      find.descendant(
        of: find.byType(MessagesListScreen),
        matching: find.byType(Scrollable),
      ),
    )
    .map((s) => s.position)
    .firstWhere((p) => p.maxScrollExtent > 0);

/// The system's or the browser's one step back inside the app.
Future<void> _systemBack(WidgetTester t) async {
  await t.binding.handlePopRoute();
  await settle(t);
}

Future<void> _tapRow(WidgetTester t, int i) async {
  await t.tap(_row(i).first);
  await settle(t);
}

void main() {
  setUpAll(initApp);

  testWidgets('the shared router leaves its first page', (t) async {
    await openApp(t, size: wide, at: RoutePaths.aboutTerms);
    await closeApp(t);
  });

  group('Messages', () {
    testWidgets('a wide window opens nothing by itself', (t) async {
      final chats = ChatRepo();
      await openApp(t, size: wide, at: _list, chats: chats);
      expect(find.byType(MessagesListScreen), findsOneWidget);
      expect(find.byType(GameChatScreen), findsNothing);
      expect(find.text('No conversation open'), findsOneWidget);
      expect(chats.myConversationsCalls, 1);
      expect(address, _list);
      await closeApp(t);
    });

    testWidgets('a row opens beside the list; the list stays as it was', (
      t,
    ) async {
      final chats = ChatRepo();
      await openApp(t, size: wide, at: _list, chats: chats);
      final list = t.state(find.byType(MessagesListScreen));
      _listScroll(t).jumpTo(300);
      await t.pump();
      await _tapRow(t, 8);
      expect(find.byType(GameChatScreen), findsOneWidget);
      expect(address, _chat(8));
      expect(pages, 1);
      expect(t.state(find.byType(MessagesListScreen)), same(list));
      expect(_listScroll(t).pixels, 300);

      await _tapRow(t, 9);
      expect(address, _chat(9));
      expect(_listScroll(t).pixels, 300);
      expect(chats.myConversationsCalls, 1, reason: 'the rows are reused');
      expect(
        t
            .widgetList<DabblerConversationRow>(
              find.byType(DabblerConversationRow),
            )
            .where((r) => r.selected)
            .map((r) => r.title),
        ['Person 9'],
      );
      await closeApp(t);
    });

    testWidgets('a half-typed message is there when its chat reopens', (
      t,
    ) async {
      await openApp(t, size: wide, at: _list, chats: ChatRepo());
      await _tapRow(t, 1);
      await t.enterText(_composer, 'half a mess');
      await _tapRow(t, 2);
      expect(_draft(t), isEmpty);
      await _tapRow(t, 1);
      expect(_draft(t), 'half a mess');
      await closeApp(t);
    });

    testWidgets('a direct link opens the chat with its list', (t) async {
      final chats = ChatRepo();
      await openApp(t, size: wide, at: _chat(3), chats: chats);
      expect(find.byType(MessagesListScreen), findsOneWidget);
      expect(find.byType(GameChatScreen), findsOneWidget);
      expect(address, _chat(3));
      expect(chats.myConversationsCalls, 1, reason: 'one request, two panes');
      // Beside the list the chat has nothing to go back to.
      expect(
        t
            .widget<DabblerConversationHeader>(
              find.byType(DabblerConversationHeader),
            )
            .showBack,
        isFalse,
      );
      await _systemBack(t);
      expect(address, _list);
      expect(find.byType(GameChatScreen), findsNothing);
      await closeApp(t);
    });

    testWidgets('Back goes from the chat to the list to the page before', (
      t,
    ) async {
      await openApp(
        t,
        size: wide,
        below: RoutePaths.aboutTerms,
        at: _list,
        chats: ChatRepo(),
      );
      expect(address, _list, reason: 'a reload brings Messages back');
      await _tapRow(t, 1);
      await _tapRow(t, 2);
      expect(address, _chat(2));
      expect(pages, 2);
      await _systemBack(t);
      expect(address, _list);
      expect(pages, 2);
      await _systemBack(t);
      expect(address, RoutePaths.aboutTerms);
      expect(pages, 1);
      await closeApp(t);
    });

    testWidgets("the browser's Back and Forward restore the chat", (t) async {
      await openApp(
        t,
        size: wide,
        below: RoutePaths.aboutTerms,
        at: _list,
        chats: ChatRepo(),
      );
      await _tapRow(t, 1);
      final parser = router.routeInformationParser;
      final open = parser.restoreRouteInformation(
        router.routerDelegate.currentConfiguration,
      )!;
      await _systemBack(t);
      expect(address, _list);
      // The browser hands back the address it shows with the state it saved.
      await router.routeInformationProvider.didPushRouteInformation(
        RouteInformation(uri: Uri.parse(_chat(1)), state: open.state),
      );
      await settle(t);
      expect(address, _chat(1));
      expect(find.byType(GameChatScreen), findsOneWidget);
      expect(pages, 2);
      await closeApp(t);
    });

    testWidgets('resizing keeps the chat, the draft and the list place', (
      t,
    ) async {
      final chats = ChatRepo();
      await openApp(t, size: wide, at: _list, chats: chats);
      _listScroll(t).jumpTo(300);
      await t.pump();
      await _tapRow(t, 8);
      await t.enterText(_composer, 'still here');
      for (final size in [laptop, medium, phone, medium, wide]) {
        await resize(t, size);
        expect(t.takeException(), isNull);
        expect(address == _chat(8) || size == phone, isTrue);
        expect(_draft(t), 'still here', reason: '$size');
        final beside = size.width >= 1024;
        expect(
          find.byType(MessagesListScreen),
          beside ? findsOneWidget : findsNothing,
        );
      }
      expect(_listScroll(t).pixels, 300);
      expect(chats.myConversationsCalls, 1);
      await closeApp(t);
    });

    testWidgets('medium shows one at a time, in a column of 640', (t) async {
      await openApp(t, size: medium, at: _list, chats: ChatRepo());
      expect(find.text('No conversation open'), findsNothing);
      expect(t.getSize(find.byType(MessagesListScreen)).width, 640);
      await _tapRow(t, 1);
      expect(find.byType(MessagesListScreen), findsNothing);
      expect(t.getSize(find.byType(GameChatScreen)).width, 640);
      expect(
        t
            .widget<DabblerConversationHeader>(
              find.byType(DabblerConversationHeader),
            )
            .showBack,
        isTrue,
      );
      await _systemBack(t);
      expect(find.byType(MessagesListScreen), findsOneWidget);
      await closeApp(t);
    });

    testWidgets('a phone still opens a page of its own', (t) async {
      final chats = ChatRepo();
      await openApp(
        t,
        size: phone,
        below: RoutePaths.aboutTerms,
        at: _list,
        chats: chats,
      );
      await _tapRow(t, 1);
      expect(pages, 3);
      expect(address, RoutePaths.aboutTerms, reason: 'as before');
      expect(find.byType(MessagesListScreen), findsNothing);
      await _systemBack(t);
      expect(pages, 2);
      expect(find.byType(MessagesListScreen), findsOneWidget);
      await closeApp(t);
    });

    testWidgets('a direct link on a phone does not build the list', (t) async {
      await openApp(t, size: phone, at: _chat(3), chats: ChatRepo());
      expect(
        find.byType(MessagesListScreen, skipOffstage: false),
        findsNothing,
      );
      await closeApp(t);
    });

    testWidgets('Enter sends and each pane scrolls on its own', (t) async {
      final chats = ChatRepo();
      await openApp(t, size: wide, at: _chat(1), chats: chats);
      await t.enterText(_composer, 'on my way');
      await t.pump();
      await t.testTextInput.receiveAction(TextInputAction.send);
      await settle(t);
      expect(
        chats.storedMessages('conv-d1').map((m) => m.body),
        contains('on my way'),
      );

      final mouse = TestPointer(1, PointerDeviceKind.mouse);
      mouse.hover(t.getCenter(find.byType(MessagesListScreen)));
      await t.sendEventToBinding(mouse.scroll(const Offset(0, 120)));
      await settle(t);
      expect(_listScroll(t).pixels, greaterThan(0));
      await closeApp(t);
    });

    testWidgets('Enter opens a focused row', (t) async {
      await openApp(t, size: wide, at: _list, chats: ChatRepo());
      Focus.of(t.element(_row(1).first)).requestFocus();
      await t.pump();
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await settle(t);
      expect(address, _chat(1));
      await closeApp(t);
    });

    testWidgets('Arabic puts the list on the right', (t) async {
      await openApp(
        t,
        size: wide,
        at: _chat(1),
        chats: ChatRepo(),
        locale: const Locale('ar'),
      );
      expect(
        t.getTopLeft(find.byType(MessagesListScreen)).dx,
        greaterThan(t.getTopRight(find.byType(GameChatScreen)).dx - 1),
      );
      expect(t.getSize(find.byType(MessagesListScreen)).width, 360);
      await closeApp(t);
    });
  });

  group('Settings', () {
    testWidgets('a page opens beside the menu, and Back returns', (t) async {
      await openApp(
        t,
        size: wide,
        below: RoutePaths.aboutTerms,
        at: '/settings',
      );
      expect(find.text('Nothing open yet'), findsOneWidget);
      final menu = t.state(find.byType(SettingsScreen));
      await t.tap(find.text('Appearance').first);
      await settle(t);
      expect(find.byType(ThemeSettingsScreen), findsOneWidget);
      expect(address, '/settings/theme');
      expect(t.state(find.byType(SettingsScreen)), same(menu));
      await _systemBack(t);
      expect(address, '/settings');
      await _systemBack(t);
      expect(address, RoutePaths.aboutTerms);
      await closeApp(t);
    });

    testWidgets('a page opened from a page goes back to it', (t) async {
      await openApp(t, size: wide, at: '/settings/account');
      await t.tap(find.text('Sign-ins and devices'));
      await settle(t);
      expect(address, '/security/sign-ins');
      await _systemBack(t);
      expect(address, '/settings/account');
      expect(find.byType(AccountManagementScreen), findsOneWidget);
      await closeApp(t);
    });

    for (final path in [
      '/settings/account',
      '/settings/privacy',
      '/settings/notifications',
      '/settings/theme',
      '/settings/language',
      '/settings/location',
      '/settings/bench',
      '/profile/sports-preferences',
      '/preferences/games',
      '/help/contact',
      '/help/bug-report',
      '/security/sign-ins',
    ]) {
      testWidgets('$path: a direct link stands beside the menu and asks for '
          'nothing twice', (t) async {
        requests.clear();
        await openApp(t, size: wide, at: path);
        expect(t.takeException(), isNull);
        expect(address, path);
        expect(find.byType(SettingsScreen), findsOneWidget);
        expect(sectionOpenItem(t.element(find.byType(SettingsScreen))), path);
        final onWide = List.of(requests);
        // What the navigation beside every page asks for.
        requests.clear();
        await closeApp(t);
        await openApp(t, size: wide, at: RoutePaths.aboutTerms);
        final frame = List.of(requests);
        await closeApp(t);

        // Alone on phones: the page's own requests, and the menu's.
        requests.clear();
        await openApp(t, size: phone, at: path);
        expect(find.byType(SettingsScreen, skipOffstage: false), findsNothing);
        final alone = List.of(requests);
        await closeApp(t);
        requests.clear();
        await openApp(t, size: phone, at: '/settings');
        final menu = List.of(requests);
        await closeApp(t);

        int count(List<String> l, String r) => l.where((x) => x == r).length;
        for (final r in onWide.toSet()) {
          final most =
              count(frame, r) + math.max(count(alone, r), count(menu, r));
          expect(count(onWide, r), lessThanOrEqualTo(most), reason: r);
        }
      });
    }

    testWidgets("Back answers a page's own step first", (t) async {
      await openApp(
        t,
        size: wide,
        below: RoutePaths.aboutTerms,
        at: '/settings/privacy',
      );
      await t.tap(find.text('Profile & identity'));
      await settle(t);
      expect(find.text('Privacy preset'), findsOneWidget); // the menu's tile
      await _systemBack(t);
      expect(address, '/settings/privacy');
      expect(find.text('Profile & identity'), findsWidgets);
      expect(pages, 2);
      await closeApp(t);
    });

    testWidgets('Delete account opens its own steps beside the menu', (
      t,
    ) async {
      await openApp(t, size: wide, at: '/settings/account');
      requests.clear();
      await t.tap(find.text('Delete account'));
      await settle(t);
      expect(address, '/settings/account');
      expect(find.byType(DabblerSheet), findsOneWidget);
      expect(
        requests.where((r) => r.contains('delete')),
        isEmpty,
        reason: 'opening it deletes nothing',
      );
      await closeApp(t);
    });

    testWidgets('a phone still opens a page of its own', (t) async {
      await openApp(t, size: phone, at: '/settings');
      await t.tap(find.text('Appearance').first);
      await settle(t);
      expect(pages, 2);
      expect(address, '/settings');
      await closeApp(t);
    });
  });

  group('Notifications', () {
    testWidgets('both panes stand on wide, one at a time below', (t) async {
      requests.clear();
      await openApp(t, size: wide, at: RoutePaths.notifications);
      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('Activity log'), findsOneWidget);
      expect(
        requests.where((r) => !r.startsWith('GET')),
        everyElement(isNot(matches(r'mark|seen|click'))),
        reason: 'opening the page marks nothing as read',
      );
      await resize(t, medium);
      expect(find.byType(DabblerTabs), findsOneWidget);
      expect(t.takeException(), isNull);
      await resize(t, phone);
      expect(t.takeException(), isNull);
      await closeApp(t);
    });
  });
}
