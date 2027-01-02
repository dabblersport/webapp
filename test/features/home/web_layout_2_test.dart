// KAN-1129, Web layout 2 (`WEB-LAYOUT.md`): details pages, lists of cards and
// the navigation beside a pushed page, at the three window sizes.
import 'package:dabbler/features/profile/presentation/widgets/partner_cant_join_bar.dart';
import 'package:dabbler/features/auth_onboarding/presentation/providers/auth_providers.dart'
    show isAuthenticatedProvider;
import 'package:dabbler/features/classes/presentation/providers/classes_providers.dart';
import 'package:dabbler/features/classes/presentation/screens/class_detail_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/classes_screen.dart';
import 'package:dabbler/features/squads/presentation/screens/my_squads_screen.dart';
import 'package:dabbler/features/squads/presentation/screens/squad_detail_screen.dart';
import 'package:dabbler/utils/transitions/page_transitions.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../support/connectivity_overrides.dart';
import '../../support/render_mode.dart';
import '../classes/classes_harness.dart' hide settle;
import '../squads/squads_fakes.dart';
import 'home_test_harness.dart';
import 'web_layout_support.dart';

Finder get _side => find.byType(DabblerSideNavigation).hitTestable();
Finder get _bottom => find.byType(DabblerNavigationBottomBar).hitTestable();
Finder get _detail => find.byType(ClassDetailScreen);
Finder get _action => find.byKey(ClassDetailScreen.actionKey);

/// The shell with a class detail pushed over it, as the app's routes do it.
Future<void> _pushClass(
  WidgetTester t,
  Size size, {
  Locale locale = const Locale('en'),
}) async {
  await pumpWeb(
    t,
    size: size,
    locale: locale,
    routes: <RouteBase>[
      GoRoute(
        path: '/class/:id',
        parentNavigatorKey: shellRootKey,
        pageBuilder: (_, s) => SharedAxisTransitionPage(
          key: s.pageKey,
          pageType: DabblerPageType.details,
          type: SharedAxisType.horizontal,
          child: ClassDetailScreen(classId: s.pathParameters['id']!),
        ),
      ),
    ],
    more: <Override>[
      onlineConnectivity(),
      isAuthenticatedProvider.overrideWithValue(true),
      classesDataSourceProvider.overrideWithValue(
        webClasses()..classes = {'c1': classRow()},
      ),
    ],
  );
  GoRouter.of(t.element(find.byType(Navigator).last)).push('/class/c1');
  await settleWeb(t);
  await settleWeb(t);
}

void main() {
  setUpAll(() async {
    await initHomeTestSupabase();
    await loadRenderFonts();
  });

  final desktop = TargetPlatformVariant.only(TargetPlatform.macOS);

  group('a pushed page', () {
    testWidgets('covers the bottom bar of a phone', (t) async {
      await _pushClass(t, phoneWindow);
      expect(_detail, findsOneWidget);
      expect(_bottom, findsNothing);
      expect(_side, findsNothing);
      expect(t.getSize(_detail).width, 390);
    }, variant: desktop);

    testWidgets('stands beside the navigation, and a resize keeps it', (
      t,
    ) async {
      await _pushClass(t, wideWindow);
      expect(_side, findsOneWidget);
      expect(t.getRect(_side), const Rect.fromLTWH(0, 0, 240, 900));
      expect(t.getTopLeft(_detail).dx, 240);
      final page = t.state(_detail);

      await resize(t, mediumWindow);
      expect(t.getSize(_side).width, 80);
      expect(t.getTopLeft(_detail).dx, 80);
      await resize(t, phoneWindow);
      expect(_side, findsNothing);
      expect(t.state(_detail), same(page));
      expect(t.takeException(), isNull);
    }, variant: desktop);

    testWidgets('Back returns to the tab, and a tab leaves the page', (
      t,
    ) async {
      await _pushClass(t, wideWindow);
      await t.binding.handlePopRoute();
      await settleWeb(t);
      expect(_detail, findsNothing);
      expect(find.byType(DabblerSideNavigation), findsOneWidget);

      GoRouter.of(t.element(find.byType(Navigator).last)).push('/class/c1');
      await settleWeb(t);
      await t.tap(
        find.byKey(DabblerSideNavigation.itemKeyFor('classes')).hitTestable(),
      );
      await settleWeb(t);
      expect(_detail, findsNothing);
      expect(find.byType(ClassesScreen), findsOneWidget);
    }, variant: desktop);

    testWidgets('has the navigation on the right in Arabic', (t) async {
      await _pushClass(t, wideWindow, locale: const Locale('ar'));
      expect(t.getTopRight(_side).dx, 1440);
      expect(t.getTopLeft(_detail).dx, 0);
      // The action card is on the left of the content.
      expect(t.getCenter(_action).dx, lessThan(600));
    }, variant: desktop);
  });

  group('class detail', () {
    Future<void> pump(WidgetTester t, Size size, {bool owner = false}) async {
      await pumpClasses(
        t,
        const ClassDetailScreen(classId: 'c1'),
        FakeClassesDataSource()..classes = {'c1': classRow()},
        size: size,
        partner: owner,
      );
    }

    testWidgets('one action: in the bar, or in the card', (t) async {
      await pump(t, mediumWindow);
      expect(_action, findsOneWidget);
      expect(find.byType(DabblerActionCardBody), findsNothing);
      final bar = t.getRect(_action);
      expect(bar.left, greaterThanOrEqualTo(64));
      expect(bar.right, lessThanOrEqualTo(704));
      expect(bar.bottom, greaterThan(900));

      await resize(t, wideWindow);
      expect(_action, findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(DabblerActionCardScope),
          matching: _action,
        ),
        findsOneWidget,
      );
      expect(t.getRect(_action).bottom, lessThan(500));
    });

    testWidgets('a Partner who is not the host reads why instead', (t) async {
      for (final size in <Size>[phoneWindow, mediumWindow, wideWindow]) {
        await pump(t, size, owner: true);
        // KAN-1154: in the bar, or in the card on a wide window.
        expect(find.byType(PartnerCantJoinBar), findsOneWidget);
        expect(
          find.byType(DabblerActionCardBody),
          size == wideWindow ? findsOneWidget : findsNothing,
        );
        expect(find.text('Book'), findsNothing);
      }
    });
  });

  group('squads', () {
    FakeSquadsRepo repo() => FakeSquadsRepo()
      ..squads = [
        for (var i = 1; i <= 4; i++) squad(id: 'sq$i', name: 'Squad $i'),
      ]
      ..members = {
        for (var i = 1; i <= 4; i++)
          'sq$i': [member(me, myProfile, role: 'captain')],
      };

    testWidgets('My squads: one, two and three cards a row', (t) async {
      await pumpSquads(t, const MySquadsScreen(), repo: repo());
      t.view.devicePixelRatio = 1;
      for (final (size, columns) in <(Size, int)>[
        (phoneWindow, 1),
        (mediumWindow, 2),
        (wideWindow, 3),
      ]) {
        await resize(t, size);
        final cards = find.byType(SquadCardTile);
        final top = t.getTopLeft(cards.first).dy;
        expect(
          <int>[
            for (var i = 0; i < 4; i++)
              if (t.getTopLeft(cards.at(i)).dy == top) i,
          ].length,
          columns,
        );
        expect(t.takeException(), isNull);
      }
    });

    testWidgets('the actions move into the card on a wide window', (t) async {
      await pumpSquads(
        t,
        const SquadDetailScreen(squadId: 'sq1'),
        repo: repo(),
      );
      t.view.devicePixelRatio = 1;
      await resize(t, mediumWindow);
      final action = find.byType(DabblerButton).first;
      final header = find.byKey(const ValueKey<String>('squad-header'));
      expect(t.getRect(action).top, greaterThan(t.getRect(header).top));
      expect(t.getSize(header).width, lessThanOrEqualTo(640));
      final count = find.byType(DabblerButton).evaluate().length;

      await resize(t, wideWindow);
      expect(find.byType(DabblerButton).evaluate().length, count);
      expect(find.byType(DabblerCard), findsWidgets);
    });
  });
}
