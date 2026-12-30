// KAN-1138: the browser's own Back asks before it throws away what was typed in
// a form, on a medium or wide window.
import 'dart:async';

import 'package:dabbler/core/navigation/browser_back.dart';
import 'package:dabbler/core/navigation/form_close.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/create_play/presentation/providers/create_play_providers.dart';
import 'package:dabbler/features/create_play/presentation/screens/create_play_screen.dart';
import 'package:dabbler/features/games/presentation/screens/game_composer_screen.dart';
import 'package:dabbler/features/profile/domain/models/persona_rules.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/services/notifications/push_prompt_preference.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler/utils/transitions/app_sheet_route.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/web_layout_4/app_support.dart';

const _form = '/profile/edit';
Finder get _question => find.byType(DabblerDialog);
Finder get _typable => find.byType(EditableText).hitTestable().first;

/// A browser's history: the address has moved before the app hears of it.
class _Browser {
  _Browser(this.t);

  final WidgetTester t;
  final List<({String at, Object? state})> entries = [];
  int index = -1;

  String get shows => Uri.parse(entries[index].at).path;

  void start() {
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.navigation,
      (call) async {
        if (call.method != 'routeInformationUpdated') return null;
        final args = call.arguments as Map<Object?, Object?>;
        final entry = (
          at: (args['uri'] ?? args['location'])! as String,
          state: args['state'],
        );
        if (args['replace'] == true && index >= 0) {
          entries[index] = entry;
        } else {
          entries
            ..removeRange(index + 1, entries.length)
            ..add(entry);
          index++;
        }
        return null;
      },
    );
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.navigation,
        null,
      ),
    );
  }

  Future<void> back() async {
    index--;
    unawaited(
      t.binding.defaultBinaryMessenger.handlePlatformMessage(
        SystemChannels.navigation.name,
        SystemChannels.navigation.codec.encodeMethodCall(
          MethodCall('pushRouteInformation', <String, Object?>{
            'location': entries[index].at,
            'state': entries[index].state,
          }),
        ),
        (_) {},
      ),
    );
    await settle(t);
  }
}

/// Notifications, with the form pushed over it by the app.
Future<_Browser> _open(WidgetTester t, Size size) async {
  final browser = _Browser(t)..start();
  await openApp(t, size: size, at: RoutePaths.aboutTerms);
  router.go(RoutePaths.notifications);
  await settle(t);
  router.push(_form);
  await settle(t);
  expect(pages, 2);
  return browser;
}

void main() {
  setUpAll(() async {
    await initApp();
    SharedPreferences.setMockInitialValues({
      PushPromptPreference.preferenceKey: 'never',
    });
  });
  setUp(() => holdsBrowserBack = true);
  tearDown(() => holdsBrowserBack = false);

  testWidgets('keep: the form stays, and so does its address', (t) async {
    final browser = await _open(t, wide);
    await t.enterText(_typable, 'Something typed');
    final before = browser.entries.length;
    await browser.back();
    expect(_question, findsOneWidget);
    // Pressed again while the question is open.
    await browser.back();
    expect(_question, findsOneWidget);
    await t.tap(find.text('Keep editing'));
    await settle(t);
    expect(_question, findsNothing);
    expect(find.text('Something typed'), findsWidgets);
    expect(pages, 2);
    expect(Uri.parse(address).path, browser.shows);
    expect(browser.entries.length, lessThanOrEqualTo(before));

    // It asks every time.
    await browser.back();
    expect(_question, findsOneWidget);
    await t.tap(find.text('Discard'));
    await settle(t);
    expect(_question, findsNothing);
    expect(find.text('Something typed'), findsNothing);
    expect(Uri.parse(address).path, browser.shows);
    await closeApp(t);
  });

  testWidgets('discard: Back does what it was asked to', (t) async {
    final browser = await _open(t, wide);
    await t.enterText(_typable, 'Something typed');
    await browser.back();
    await t.tap(find.text('Discard'));
    await settle(t);
    expect(pages, 1);
    expect(address, RoutePaths.notifications);
    expect(browser.shows, RoutePaths.notifications);
    await closeApp(t);
  });

  testWidgets('nothing typed, or a phone: Back is as before', (t) async {
    for (final (size, typed) in [(wide, false), (phone, true)]) {
      final browser = await _open(t, size);
      if (typed) await t.enterText(_typable, 'Something typed');
      await browser.back();
      expect(_question, findsNothing);
      expect(pages, 1);
      await closeApp(t);
    }
  });

  testWidgets('a form sheet over a page asks, and closes with it', (t) async {
    final browser = _Browser(t)..start();
    await openApp(t, size: wide, at: RoutePaths.aboutTerms);
    router.go(RoutePaths.aboutPrivacy);
    await settle(t);
    router.go(RoutePaths.notifications);
    await settle(t);
    final typed = TextEditingController();
    unawaited(
      Navigator.of(
        t.element(find.byType(DabblerPage).first),
        rootNavigator: true,
      ).push(
        AppSheetRoute<void>(
          wide: DabblerSheetWide.form,
          builder: (_) => UnsavedInput(
            values: () => [typed.text],
            child: const Text('the sheet'),
          ),
        ),
      ),
    );
    await settle(t);
    typed.text = 'Something typed';
    await browser.back();
    expect(_question, findsOneWidget);
    await t.tap(find.text('Keep editing'));
    await settle(t);
    expect(find.text('the sheet'), findsOneWidget);
    expect(address, RoutePaths.notifications);
    expect(browser.shows, RoutePaths.notifications);
    await browser.back();
    await t.tap(find.text('Discard'));
    await settle(t);
    // Its page stays; the next Back leaves it.
    expect(find.text('the sheet'), findsNothing);
    expect(address, RoutePaths.notifications);
    expect(browser.shows, RoutePaths.notifications);
    await browser.back();
    expect(address, RoutePaths.aboutPrivacy);
    expect(browser.shows, RoutePaths.aboutPrivacy);
    await closeApp(t);
  });

  testWidgets('Back closes what is open over a page, one at a time, and the '
      'page stays, on a phone too', (t) async {
    for (final size in [wide, phone]) {
      final browser = _Browser(t)..start();
      await openApp(t, size: size, at: RoutePaths.aboutTerms);
      router.go(RoutePaths.aboutPrivacy);
      await settle(t);
      router.go(RoutePaths.notifications);
      await settle(t);
      for (final (name, kind) in [
        ('a form', DabblerSheetWide.form),
        ('a dialog', DabblerSheetWide.dialog),
      ]) {
        unawaited(
          Navigator.of(
            t.element(find.byType(DabblerPage).first),
            rootNavigator: true,
          ).push(AppSheetRoute<void>(wide: kind, builder: (_) => Text(name))),
        );
        await settle(t);
      }
      await browser.back();
      expect(find.text('a dialog'), findsNothing);
      expect(find.text('a form'), findsOneWidget);
      expect(browser.shows, RoutePaths.notifications);
      await browser.back();
      expect(find.text('a form'), findsNothing);
      expect(address, RoutePaths.notifications);
      expect(browser.shows, RoutePaths.notifications);
      await browser.back();
      expect(address, RoutePaths.aboutPrivacy);
      expect(browser.shows, RoutePaths.aboutPrivacy);
      await closeApp(t);
    }
  });

  testWidgets('a composer opened from Step 0 goes with it: Back is Step 0, '
      'then the page before', (t) async {
    for (final size in [wide, phone]) {
      final browser = _Browser(t)..start();
      await openApp(
        t,
        size: size,
        at: RoutePaths.aboutTerms,
        overrides: [
          createPlaySportsProvider.overrideWith(
            (ref, _) async => const [
              Sport(id: 's1', nameEn: 'Padel', sportKey: 'padel'),
            ],
          ),
          activePersonaProvider.overrideWithValue(PersonaType.player),
        ],
      );
      router.go(RoutePaths.aboutPrivacy);
      await settle(t);
      router.push(RoutePaths.createPlay);
      await settle(t);
      await t.tap(find.byKey(CreatePlayScreen.continueKey));
      await settle(t);
      expect(find.byType(GameComposerScreen), findsOneWidget);
      expect(find.byType(CreatePlayScreen), findsNothing);

      await browser.back();
      expect(find.byType(GameComposerScreen), findsNothing);
      expect(find.byType(CreatePlayScreen), findsOneWidget);
      await browser.back();
      expect(find.byType(GameComposerScreen), findsNothing);
      expect(find.byType(CreatePlayScreen), findsNothing);
      expect(address, RoutePaths.aboutPrivacy);
      await closeApp(t);
    }
  });

  testWidgets('the "+" menu closes when Back changes the tab under it', (
    t,
  ) async {
    final browser = _Browser(t)..start();
    await openApp(t, size: wide, at: RoutePaths.play);
    router.go(RoutePaths.classes);
    await settle(t);
    await t.tap(find.text('Create').hitTestable().first);
    await settle(t);
    bool open() => t
        .widget<DabblerSideNavigation>(find.byType(DabblerSideNavigation))
        .menuOpen;
    expect(open(), isTrue);
    await browser.back();
    expect(address, RoutePaths.play);
    expect(open(), isFalse);
    await closeApp(t);
  });

  testWidgets('keep: the caret is where it was', (t) async {
    final browser = await _open(t, wide);
    await t.enterText(_typable, 'Something typed');
    final field = t.state<EditableTextState>(_typable);
    field.widget.controller.selection = const TextSelection.collapsed(
      offset: 4,
    );
    // What a browser does when a field gets the focus back.
    void selectAll() {
      if (!field.widget.focusNode.hasFocus) return;
      field.widget.controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: field.widget.controller.text.length,
      );
    }

    field.widget.focusNode.addListener(selectAll);
    await browser.back();
    await t.tap(find.text('Keep editing'));
    await settle(t);
    field.widget.focusNode.removeListener(selectAll);
    expect(field.widget.focusNode.hasFocus, isTrue);
    expect(
      field.widget.controller.selection,
      const TextSelection.collapsed(offset: 4),
    );
    await closeApp(t);
  });
}
