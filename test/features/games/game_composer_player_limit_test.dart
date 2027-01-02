// KAN-1152: the player count follows the chosen format, with up to half as many
// extra players. The database is a fake HTTP client; no network.
import 'dart:convert';

import 'package:dabbler/features/games/presentation/screens/game_composer_screen.dart';
import 'package:dabbler/features/games/presentation/widgets/game_composer_formats.dart';
import 'package:dabbler/features/profile/domain/models/persona_rules.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/connectivity_overrides.dart';
import '../../support/render_mode.dart';

/// The edited game's saved counts.
int? _savedMin;
int _savedMax = 6;

Map<String, dynamic> _variant(String key, String name, int? required) => {
  'id': 'v-$key',
  'variant_key': key,
  'name_en': name,
  'required_players': required,
  'players_per_side': null,
};

http.Client _fakeDb() => MockClient((http.Request req) async {
  http.Response json(Object body) => http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    200,
    request: req,
    headers: const <String, String>{
      'content-type': 'application/json; charset=utf-8',
    },
  );
  final String path = req.url.path;
  if (path.endsWith('/sports')) {
    return json([
      {'id': 's-padel', 'sport_key': 'padel', 'name_en': 'Padel'},
    ]);
  }
  if (path.endsWith('/sport_variants')) {
    return json([
      _variant('singles', 'Singles', 2),
      _variant('doubles', 'Doubles', 4),
      _variant('solo', 'Solo', 1),
    ]);
  }
  if (path.endsWith('/v_game_card')) {
    return json({
      'id': 'g-1',
      'sport_id': 's-padel',
      'sport_name_en': 'Padel',
      'sport_variant_id': 'v-doubles',
      'variant_key': 'doubles',
      'variant_name_en': 'Doubles',
      'required_players': 4,
      'start_at': '2026-11-02T18:30:00',
      'end_at': '2026-11-02T19:30:00',
      'rules': {
        'duration_minutes': 60,
        'max_players': _savedMax,
        if (_savedMin != null) 'min_players': _savedMin,
      },
      'capacity': _savedMax,
      'price_aed': 0,
    });
  }
  return json(<Object>[]);
});

Future<void> _settle(WidgetTester tester, [int frames = 8]) async {
  for (var i = 0; i < frames; i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _pump(WidgetTester tester, {String? editGameId}) async {
  const locale = Locale('en');
  tester.view.physicalSize = const Size(393, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        onlineConnectivity(),
        activePersonaProvider.overrideWithValue(PersonaType.player),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        builder: (context, child) => DabblerToastProvider(child: child!),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: DabblerDesignSystemTheme.withFonts(
          DabblerDesignSystemTheme.withTokens(renderThemeBase()),
          locale: locale,
        ),
        routerConfig: GoRouter(
          initialLocation: '/c',
          routes: <RouteBase>[
            GoRoute(
              path: '/',
              builder: (context, state) => const SizedBox.shrink(),
              routes: <RouteBase>[
                GoRoute(
                  path: 'c',
                  builder: (context, state) => Builder(
                    builder: (context) => ColoredBox(
                      color: DabblerColors.of(context).bgSecondary,
                      child: DabblerSheet(
                        onClose: () => Navigator.of(context).maybePop(),
                        detent: DabblerSheetDetent.content,
                        contentMaxFraction: DabblerSheet.contentMaxFractionFull,
                        pageBackground: true,
                        showCloseButton: false,
                        title: 'Game',
                        child: GameComposerScreen(editGameId: editGameId),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  await _settle(tester);
}

final _l = lookupAppLocalizations(const Locale('en'));

/// The Players row's two pills: 0 is the minimum, 1 the maximum.
DabblerStepperPill _pill(WidgetTester tester, int i) =>
    tester.widget(find.byType(DabblerStepperPill).at(i));

(int, int) _counts(WidgetTester tester) =>
    (_pill(tester, 0).value, _pill(tester, 1).value);

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await _settle(tester);
}

/// Taps one pill button ('add' or 'minus') [times] times.
Future<void> _step(WidgetTester tester, int i, String icon, int times) async {
  final button = find.descendant(
    of: find.byType(DabblerStepperPill).at(i),
    matching: find.byWidgetPredicate((w) => w is DabblerIcon && w.name == icon),
  );
  for (var n = 0; n < times; n++) {
    await _tap(tester, button);
  }
}

bool _enabled(WidgetTester tester, int i, String icon) {
  final colors = DabblerColors.of(
    tester.element(find.byType(DabblerStepperPill).at(i)),
  );
  final glyph = tester.widget<DabblerIcon>(
    find.descendant(
      of: find.byType(DabblerStepperPill).at(i),
      matching: find.byWidgetPredicate(
        (w) => w is DabblerIcon && w.name == icon,
      ),
    ),
  );
  return glyph.color != colors.textTertiary;
}

Future<void> _choose(WidgetTester tester, String from, String format) async {
  await _tap(tester, find.text(from));
  await _tap(tester, find.text(format).last);
  await _tap(tester, find.text(_l.composer_confirm));
}

void main() {
  group('maxPlayersForFormat', () {
    test('half as many extra, rounded down', () {
      expect(
        {
          for (final n in [2, 3, 4, 6, 10, 14, 22]) n: maxPlayersForFormat(n),
        },
        {2: 3, 3: 4, 4: 6, 6: 9, 10: 15, 14: 21, 22: 33},
      );
    });

    test('no format and one-person formats have no limit of their own', () {
      expect(maxPlayersForFormat(null), kNoFormatPlayerLimit);
      expect(maxPlayersForFormat(1), kNoFormatPlayerLimit);
    });
  });

  setUpAll(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await Supabase.initialize(
      url: 'https://test.supabase.co',
      anonKey: 'test-anon-key',
      httpClient: _fakeDb(),
      authOptions: const FlutterAuthClientOptions(
        localStorage: EmptyLocalStorage(),
        autoRefreshToken: false,
      ),
    );
    await loadRenderFonts();
  });

  setUp(() {
    _savedMin = null;
    _savedMax = 6;
  });

  testWidgets('the maximum stops at the format limit and above the minimum', (
    tester,
  ) async {
    await _pump(tester);
    await _tap(tester, find.text('Padel'));
    await _choose(tester, _l.game_select_format, 'Doubles');
    expect(_counts(tester), (4, 4));
    expect(_enabled(tester, 0, 'add'), isFalse);
    expect(_enabled(tester, 1, 'minus'), isFalse);

    await _step(tester, 1, 'add', 3);
    expect(_counts(tester), (4, 6));
    expect(_enabled(tester, 1, 'add'), isFalse);

    await _step(tester, 0, 'add', 3);
    expect(_counts(tester), (6, 6));
    await _step(tester, 0, 'minus', 1);
    await _step(tester, 1, 'minus', 2);
    expect(_counts(tester), (5, 5));

    // Another format starts again from its own number.
    await _choose(tester, 'Doubles', 'Singles');
    expect(_counts(tester), (2, 2));
    await _step(tester, 1, 'add', 2);
    expect(_counts(tester), (2, 3));
  });

  testWidgets('a one-person format is not limited', (tester) async {
    await _pump(tester);
    await _tap(tester, find.text('Padel'));
    await _choose(tester, _l.game_select_format, 'Solo');
    expect(_counts(tester), (1, 1));
    await _step(tester, 1, 'add', 5);
    expect(_counts(tester), (1, 6));
    expect(_enabled(tester, 1, 'add'), isTrue);
  });

  testWidgets('an edited game above the limit keeps its maximum, and it can '
      'only go down', (tester) async {
    _savedMin = 4;
    _savedMax = 8;
    await _pump(tester, editGameId: 'g-1');
    expect(_counts(tester), (4, 8));
    expect(_enabled(tester, 1, 'add'), isFalse);
    await _step(tester, 1, 'minus', 1);
    expect(_counts(tester), (4, 7));
    expect(_enabled(tester, 1, 'add'), isFalse);
    await _step(tester, 1, 'minus', 2);
    await _step(tester, 1, 'add', 3);
    expect(_counts(tester), (4, 6));
  });

  testWidgets('a saved minimum above the maximum does not break the row', (
    tester,
  ) async {
    _savedMin = 9;
    _savedMax = 5;
    await _pump(tester, editGameId: 'g-1');
    expect(_counts(tester), (9, 5));
    await _step(tester, 0, 'minus', 1);
    expect(_counts(tester), (5, 5));
    expect(tester.takeException(), isNull);
  });
}
