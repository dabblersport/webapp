// KAN-1091: Step 0 "Choose your sport" — the sports it offers and the flow
// Continue opens.

import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/create_play/presentation/providers/create_play_providers.dart';
import 'package:dabbler/features/create_play/presentation/screens/create_play_screen.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_create_entry.dart';
import 'package:dabbler/features/social/providers/post_providers.dart';
import 'package:dabbler/features/sports/presentation/providers/my_sports_provider.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';

const _football = Sport(
  id: 'f',
  nameEn: 'Football',
  nameAr: 'كرة القدم',
  sportKey: 'football',
  isChallengeSport: true,
);
const _padel = Sport(
  id: 'p',
  nameEn: 'Padel',
  nameAr: 'بادل',
  sportKey: 'padel',
  isChallengeSport: true,
);
const _running = Sport(
  id: 'r',
  nameEn: 'Running',
  nameAr: 'جري',
  sportKey: 'running',
  canSolo: true,
);
const _catalogue = <Sport>[_football, _padel, _running];

Future<List<(Sport, CreatePlayFlow)>> _pump(
  WidgetTester tester, {
  MySports mine = MySports.none,
  Locale locale = const Locale('en'),
  String? initialSportId,
  Size size = const Size(393, 852),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final chosen = <(Sport, CreatePlayFlow)>[];
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sportsProvider.overrideWith((ref) async => _catalogue),
        mySportsProvider.overrideWith((ref) async => mine),
        meetupsEnabledProvider.overrideWithValue(true),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: DabblerDesignSystemTheme.withTokens(renderThemeBase()),
        home: CreatePlayScreen(
          initialSportId: initialSportId,
          onContinue: (_, sport, flow) => chosen.add((sport, flow)),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return chosen;
}

void main() {
  group('createPlaySports', () {
    test("the viewer's sports, when they have any", () {
      final mine = MySports(const [_running, _football]);
      expect(createPlaySports(_catalogue, mine, meetupsEnabled: true), [
        _football,
        _running,
      ]);
    });

    test('every active sport when the viewer has none', () {
      expect(
        createPlaySports(_catalogue, MySports.none, meetupsEnabled: true),
        _catalogue,
      );
    });

    test('every active sport when none of theirs is creatable', () {
      const other = Sport(id: 'x', nameEn: 'Chess');
      expect(
        createPlaySports(
          _catalogue,
          MySports(const [other]),
          meetupsEnabled: true,
        ),
        _catalogue,
      );
    });

    test('a solo-only sport is left out while meetups are off', () {
      expect(
        createPlaySports(_catalogue, MySports.none, meetupsEnabled: false),
        [_football, _padel],
      );
    });
  });

  group('createPlayFlowFor', () {
    test('can_solo opens the meetup flow, anything else the game flow', () {
      expect(
        createPlayFlowFor(_running, meetupsEnabled: true),
        CreatePlayFlow.meetup,
      );
      expect(
        createPlayFlowFor(_padel, meetupsEnabled: true),
        CreatePlayFlow.game,
      );
    });
  });

  testWidgets('shows only the viewer\'s sports', (tester) async {
    await _pump(tester, mine: MySports(const [_padel, _running]));
    expect(find.text('Choose your sport'), findsOneWidget);
    expect(find.text('1/2'), findsOneWidget);
    expect(find.byKey(const ValueKey('create_play_sport_f')), findsNothing);
    expect(find.byKey(const ValueKey('create_play_sport_p')), findsOneWidget);
  });

  testWidgets('falls back to every active sport', (tester) async {
    await _pump(tester);
    expect(find.text('1/3'), findsOneWidget);
  });

  testWidgets('Continue on a team sport opens the game flow', (tester) async {
    final chosen = await _pump(tester);
    expect(find.text('Next: game setup'), findsOneWidget);
    await tester.tap(find.byKey(CreatePlayScreen.continueKey));
    await tester.pump();
    expect(chosen.single.$1.id, 'f');
    expect(chosen.single.$2, CreatePlayFlow.game);
  });

  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets(
      'swiping to a solo sport opens the meetup flow — ${locale.languageCode}',
      (tester) async {
        final chosen = await _pump(
          tester,
          mine: MySports(const [_football, _running]),
          locale: locale,
        );
        // RTL mirrors the swipe: the next sport is to the left in Arabic.
        final rtl = locale.languageCode == 'ar';
        await tester.fling(
          find.byType(PageView),
          Offset(rtl ? 300 : -300, 0),
          1000,
        );
        await tester.pumpAndSettle();
        expect(find.text('2/2'), findsOneWidget);
        expect(
          find.text(rtl ? 'الخطوة الجاية: إعداد اللقاء' : 'Next: meetup setup'),
          findsOneWidget,
        );
        await tester.tap(find.byKey(CreatePlayScreen.continueKey));
        await tester.pump();
        expect(chosen.single.$1.id, 'r');
        expect(chosen.single.$2, CreatePlayFlow.meetup);
        expect(tester.takeException(), isNull);
      },
    );
  }

  // KAN-1091 QA (D2): on desktop web a mouse drag on the centre card slides
  // the sports and never opens the composer.
  testWidgets('a mouse drag on the centre card slides, never continues', (
    tester,
  ) async {
    final chosen = await _pump(tester);
    final card = find.byKey(const ValueKey('create_play_sport_f'));
    final gesture = await tester.startGesture(
      tester.getCenter(card),
      kind: PointerDeviceKind.mouse,
    );
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(-30, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(chosen, isEmpty);
    expect(find.text('2/3'), findsOneWidget);
  });

  testWidgets(
    'a tap on a neighbour selects it; a tap on the centre continues',
    (tester) async {
      final chosen = await _pump(tester);
      final padel = find.byKey(const ValueKey('create_play_sport_p'));
      await tester.tapAt(tester.getTopLeft(padel) + const Offset(20, 100));
      await tester.pumpAndSettle();
      expect(chosen, isEmpty);
      expect(find.text('2/3'), findsOneWidget);
      await tester.tap(padel);
      await tester.pump();
      expect(chosen.single.$1.id, 'p');
    },
  );

  testWidgets('opens on initialSportId (a composer\'s Change)', (tester) async {
    await _pump(tester, initialSportId: 'r');
    expect(find.text('3/3'), findsOneWidget);
    expect(find.text('Continue · Running'), findsOneWidget);
  });

  testWidgets('the content is capped on a wide window', (tester) async {
    await _pump(tester, size: const Size(1280, 800));
    expect(
      tester.getSize(find.byKey(CreatePlayScreen.continueKey)).width,
      lessThanOrEqualTo(480),
    );
  });
}
