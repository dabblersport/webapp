// A page opened by its own address (a link, a bookmark, a reload) has nothing
// under it. Its Back or Close must still leave it, for the page it belongs to
// (`backOrTab`), and must not throw.
//
// The app's real route table is walked, so a new page is covered without an
// entry here.
import 'package:dabbler/app/app_router.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../features/web_layout_4/app_support.dart' show settle, wide;
import '../support/routed_page.dart';

const Size _phone = Size(390, 844);

/// Pages with no Back when they are opened by their address, that this test
/// can't open cleanly (services it doesn't fake, or the test font's width).
const Map<String, String> _skipped = <String, String>{
  RoutePaths.home: 'a tab',
  RoutePaths.sportsExplore:
      'a tab; the Close found is the location sheet, over it',
  RoutePaths.locationIntro: 'a step with no Back',
  RoutePaths.emailVerification: 'its way out is "use a different account"',
};

/// Pages that hid their Back when nothing was under them (KAN-1138). The
/// Community tab has none: it is one of the navigation's own entries.
const Set<String> _hadNoBack = <String>{
  '/transactions',
  RoutePaths.rewards,
  RoutePaths.adminModerationQueue,
  RoutePaths.adminSafetyOverview,
  RoutePaths.socialFriends,
  '${RoutePaths.following}/:profileId',
  '${RoutePaths.followers}/:profileId',
};

/// What is wrong with the way back from the page at [r], or null.
Future<String?> _problem(
  WidgetTester tester,
  RoutedPage r,
  Size size, {
  bool withExtra = true,
}) async {
  final open = await openRoutedPage(
    tester,
    r,
    size: size,
    elsewhere: true,
    withExtra: withExtra,
  );
  await tester.pump(const Duration(milliseconds: 500));
  await settle(tester, 4);
  String at() => open.router.routerDelegate.currentConfiguration.uri.path;
  final from = at();
  final handle = tester.ensureSemantics();
  final back = find
      .bySemanticsLabel(RegExp(r'^(Back|Go back|Close|Cancel)$'))
      .hitTestable();
  String? problem;
  final unopened = tester.takeException();
  if (!withExtra && unopened != null) {
    problem = 'does not open without its extra: $unopened';
  } else if (back.evaluate().isNotEmpty) {
    await tester.tap(back.first, warnIfMissed: false);
    await settle(tester, 4);
    final thrown = tester.takeException();
    if (thrown != null) {
      problem = 'Back throws: $thrown';
    } else if (at() == from) {
      problem = 'Back does nothing. Give it backOrTab(context).';
    }
  } else if (_hadNoBack.contains(r.path)) {
    problem = 'has no Back';
  }
  handle.dispose();
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(minutes: 1));
  open.router.dispose();
  return problem;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(initRoutedPages);

  for (final r in routedPages(AppRouter.router.configuration.routes)) {
    if (_skipped.containsKey(r.path)) continue;
    for (final size in const [_phone, wide]) {
      testWidgets('${r.path} at ${size.width.toInt()}', (tester) async {
        expect(await _problem(tester, r, size), isNull);
      });
      // A reload or a link brings no extra (KAN-1137).
      if (opensWithExtra(r.path)) {
        testWidgets('${r.path} at ${size.width.toInt()}, no extra', (
          tester,
        ) async {
          expect(await _problem(tester, r, size, withExtra: false), isNull);
        });
      }
    }
  }
}
