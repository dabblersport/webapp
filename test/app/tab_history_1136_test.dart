// KAN-1136: the browser's Back skipped tabs that were tapped quickly. Flutter
// tells the browser the address once a frame, so of two tabs tapped within a
// frame only the last one was ever in the history.
import 'package:dabbler/core/navigation/section_address.dart';
import 'package:dabbler/services/notifications/push_prompt_preference.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/web_layout_4/app_support.dart';

/// The browser's history: a new entry, or a change to the last one.
final List<String> history = <String>[];

Future<Object?> _navigation(MethodCall call) async {
  if (call.method != 'routeInformationUpdated') return null;
  final args = call.arguments as Map<Object?, Object?>;
  final at = Uri.parse((args['uri'] ?? args['location'])! as String).path;
  if (args['replace'] == true && history.isNotEmpty) history.removeLast();
  history.add(at);
  return null;
}

void main() {
  setUpAll(() async {
    await initApp();
    // Home would ask Firebase, which a test has not, and offer notifications.
    SharedPreferences.setMockInitialValues({
      PushPromptPreference.preferenceKey: 'never',
    });
  });

  testWidgets('warm up', (t) async {
    await openApp(t, size: phone, at: RoutePaths.aboutTerms);
    await closeApp(t);
  });

  for (final (name, size, from) in [
    ('the bottom bar', phone, RoutePaths.home),
    ('the side menu', wide, RoutePaths.home),
    ('the menu beside a pushed page', wide, RoutePaths.notifications),
  ]) {
    testWidgets('$name: tabs tapped within a frame each leave an entry', (
      t,
    ) async {
      await openApp(t, size: size, at: from);
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.navigation,
        _navigation,
      );
      addTearDown(
        () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.navigation,
          null,
        ),
      );
      history
        ..clear()
        ..add(from);
      // No frame is drawn between the taps.
      final places = [
        for (final tab in ['Venues', 'Play', 'Classes'])
          t.getCenter(find.bySemanticsLabel(tab).hitTestable().first),
      ];
      for (final place in places) {
        await t.tapAt(place);
      }
      await settle(t);
      expect(history, [
        from,
        RoutePaths.venuesTab,
        RoutePaths.play,
        RoutePaths.classes,
      ]);
      await closeApp(t);
    });
  }

  testWidgets('an address the browser has is not told twice', (t) async {
    await openApp(t, size: wide, at: RoutePaths.home);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.navigation,
      _navigation,
    );
    history.clear();
    recordAddress(router);
    expect(history, isEmpty);
    router.go(RoutePaths.classes);
    await t.idle();
    recordAddress(router);
    expect(history, [RoutePaths.classes]);
    await settle(t);
    expect(history, [RoutePaths.classes]);
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.navigation,
      null,
    );
    await closeApp(t);
  });
}
