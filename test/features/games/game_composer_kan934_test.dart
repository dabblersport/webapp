// KAN-934: the create-game composer sends the chosen actor, refuses price 0 at
// a paid venue space, and shows words, never a raw server code. KAN-1150: every
// open format is offered, and the venue list shows all the sport's spaces, the
// chosen format's first. The database is a fake HTTP client: no network, no live
// data, nothing is written anywhere.
import 'dart:convert';

import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/core/widgets/composer_drawer_kit.dart';
import 'package:dabbler/features/games/presentation/screens/game_composer_screen.dart';
import 'package:dabbler/features/games/presentation/widgets/game_composer_formats.dart';
import 'package:dabbler/features/games/presentation/widgets/game_composer_parts.dart';
import 'package:dabbler/features/games/presentation/widgets/game_composer_sheets.dart';
import 'package:dabbler/features/profile/domain/models/persona_rules.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/connectivity_overrides.dart';
import '../../support/render_mode.dart';

/// Each RPC the composer called: function name -> body.
final List<(String, Map<String, dynamic>)> _rpcs =
    <(String, Map<String, dynamic>)>[];

/// The chosen space's joining rule; swapped per test.
String _joiningRule = 'free';

/// When set, the create RPCs fail with this server message.
String? _failWith;

/// KAN-1149: the first format was deleted while the form was open.
bool _formatGone = false;
const Map<String, dynamic> _futsal = {
  'id': 'v-futsal',
  'variant_key': 'football_standard',
  'name_en': '5-a-side',
  'required_players': 10,
  'players_per_side': 5,
};

/// KAN-1150: the spaces read fails / the sport has no space at all.
bool _spacesFail = false;
bool _hasSpaces = true;

Map<String, dynamic> _space(String n, String venue, List<String>? keys) => {
  'id': 'vs-$n',
  'name_en': 'Pitch $n',
  'sport_id': 's-football',
  'sport_variant_keys': keys,
  'joining_rule': _joiningRule,
  'venue': {'id': 'ven-$n', 'name_en': venue, 'area': 'Marina'},
};

http.Client _fakeDb() => MockClient((http.Request req) async {
  http.Response json(Object body, [int status = 200]) => http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    status,
    request: req,
    headers: const <String, String>{
      'content-type': 'application/json; charset=utf-8',
    },
  );
  final String path = req.url.path;
  if (path.endsWith('/rpc/check_and_bump_cooldown')) {
    return json(<Object>[
      <String, Object>{
        'allowed': true,
        'remaining': 4,
        'reset_at': '2026-12-01T00:00:00Z',
      },
    ]);
  }
  if (path.contains('/rpc/')) {
    final String name = path.split('/rpc/').last;
    _rpcs.add((name, jsonDecode(req.body) as Map<String, dynamic>));
    if (_failWith != null && name.startsWith('rpc_create_game')) {
      return json(<String, Object?>{
        'code': 'P0001',
        'message': _failWith!,
        'details': null,
        'hint': null,
      }, 400);
    }
    return json('new-id');
  }
  if (path.endsWith('/sports')) {
    return json(<Map<String, dynamic>>[
      {
        'id': 's-football',
        'sport_key': 'football',
        'name_en': 'Football',
        'emoji': '⚽',
        'color_code': null,
      },
    ]);
  }
  if (path.endsWith('/sport_variants')) {
    if (_formatGone) return json(<Object>[_futsal]);
    return json(<Map<String, dynamic>>[
      {
        'id': 'v-standard',
        'variant_key': 'football_standard',
        'name_en': 'Standard',
        'required_players': 14,
        'players_per_side': 7,
      },
      {
        'id': 'v-street',
        'variant_key': 'football_street',
        'name_en': 'Street',
        'required_players': 10,
        'players_per_side': 5,
      },
    ]);
  }
  if (path.endsWith('/venue_spaces')) {
    if (_spacesFail) return json({'message': 'boom'}, 400);
    return json(<Map<String, dynamic>>[
      if (_hasSpaces) ...[
        _space('1', 'Dome', ['football_standard']),
        _space('2', 'Arena', null),
        // Carries a format that is not offered.
        _space('3', 'Bowl', ['football_old']),
      ],
    ]);
  }
  return json(<Object>[]);
});

Future<void> _settle(WidgetTester tester, [int frames = 8]) async {
  for (var i = 0; i < frames; i++) {
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await _settle(tester);
}

Future<void> _pump(WidgetTester tester, PersonaType persona) async {
  tester.view.physicalSize = const Size(393, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  const locale = Locale('en');
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        onlineConnectivity(),
        activePersonaProvider.overrideWithValue(persona),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        builder: (context, child) => DabblerToastProvider(child: child!),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: DabblerDesignSystemTheme.withFonts(
          DabblerDesignSystemTheme.withTokens(renderThemeBase()),
          locale: locale,
        ),
        home: Builder(
          builder: (context) => ColoredBox(
            color: DabblerColors.of(context).bgSecondary,
            child: DabblerSheet(
              onClose: () {},
              detent: DabblerSheetDetent.content,
              contentMaxFraction: DabblerSheet.contentMaxFractionFull,
              pageBackground: true,
              showCloseButton: false,
              title: 'Create game',
              child: const GameComposerScreen(),
            ),
          ),
        ),
      ),
    ),
  );
  await _settle(tester);
}

Future<void> _pickFormat(WidgetTester tester, AppLocalizations l) async {
  await _tap(tester, find.text('Football'));
  await _tap(tester, find.text(l.game_select_format));
}

/// Sport -> Standard -> the venue -> date + time, then the price.
Future<void> _fill(
  WidgetTester tester,
  AppLocalizations l, {
  required String price,
  String format = 'Standard',
  String space = 'Dome · Pitch 1',
}) async {
  await _pickFormat(tester, l);
  await _tap(tester, find.text(format));
  await _tap(tester, find.text(l.composer_confirm));
  await _tap(tester, find.text(l.composer_select));
  await _tap(tester, find.text(space));
  await _tap(tester, find.text(l.composer_confirm));
  await _tap(tester, find.text(l.game_date));
  final DateTime now = DateTime.now();
  final DateTime day = DateTime(now.year, now.month, now.day + 1);
  if (day.month != now.month) {
    await tester.tap(find.bySemanticsLabel(RegExp('Next')).first);
    await _settle(tester);
  }
  final Finder dayCells = find.descendant(
    of: find.byType(DabblerCalendar),
    matching: find.text('${day.day}'),
  );
  await tester.tap(day.day <= 15 ? dayCells.first : dayCells.last);
  await _settle(tester);
  await _tap(tester, find.text(l.composer_continue_time));
  await _tap(tester, find.text(l.composer_confirm));
  await tester.enterText(
    find
        .descendant(
          of: find.byType(GamePriceField),
          matching: find.byType(EditableText),
        )
        .first,
    price,
  );
  await _settle(tester, 2);
}

final Finder _submit = find.byKey(
  const ValueKey<String>('game-composer-submit'),
);

List<(String, Map<String, dynamic>)> get _creates =>
    _rpcs.where((r) => r.$1 != SupabaseConfig.rpcTrackEventFn).toList();

void main() {
  late AppLocalizations l;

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
    l = lookupAppLocalizations(const Locale('en'));
  });

  setUp(() {
    _rpcs.clear();
    _joiningRule = 'free';
    _failWith = null;
    _formatGone = false;
    _spacesFail = false;
    _hasSpaces = true;
  });

  group('actor (p_actor_type)', () {
    testWidgets('a player creates as player, with no Create as row', (
      tester,
    ) async {
      await _pump(tester, PersonaType.player);
      await _fill(tester, l, price: '0');
      await _tap(tester, _submit);
      expect(_creates.single.$1, SupabaseConfig.rpcCreateGameFn);
      expect(_creates.single.$2['p_actor_type'], 'player');
    });

    testWidgets('an organiser creates as organiser', (tester) async {
      await _pump(tester, PersonaType.organiser);
      await _fill(tester, l, price: '0');
      await _tap(tester, _submit);
      expect(_creates.single.$2['p_actor_type'], 'organiser');
    });

    testWidgets('a contributor creates as player, with no choice', (
      tester,
    ) async {
      await _pump(tester, PersonaType.contributor);
      expect(
        find.byKey(const ValueKey<String>('game-composer-actor')),
        findsNothing,
      );
      await _fill(tester, l, price: '0');
      await _tap(tester, _submit);
      expect(_creates.single.$2['p_actor_type'], 'player');
    });

    test('actorFor: player when the persona can play, else organiser', () {
      expect(gameComposerActorFor(PersonaType.player), 'player');
      expect(gameComposerActorFor(PersonaType.organiser), 'organiser');
      expect(gameComposerActorFor(PersonaType.contributor), 'player');
      expect(gameComposerActorFor(null), 'player');
    });
  });

  group('price at a paid venue space (rule: above 0)', () {
    testWidgets('price 0 at a paid space: nothing sent, EN message shown', (
      tester,
    ) async {
      _joiningRule = 'paid';
      await _pump(tester, PersonaType.player);
      await _fill(tester, l, price: '0');
      await _tap(tester, _submit);
      expect(_creates, isEmpty);
      expect(find.text(l.game_err_paid_space_price), findsWidgets);
    });

    testWidgets('a price above 0 at a paid space is sent', (tester) async {
      _joiningRule = 'paid';
      await _pump(tester, PersonaType.player);
      await _fill(tester, l, price: '40');
      await _tap(tester, _submit);
      expect(_creates.single.$2['p_price_aed'], 40);
    });

    testWidgets('price 0 at a free space is allowed', (tester) async {
      await _pump(tester, PersonaType.player);
      await _fill(tester, l, price: '0');
      await _tap(tester, _submit);
      expect(_creates.single.$2['p_price_aed'], 0);
    });

    test('the message is Arabic in Arabic', () {
      final ar = lookupAppLocalizations(const Locale('ar'));
      const e = GameComposerError(GameComposerErrorCode.paidSpacePrice);
      expect(RegExp(r'[؀-ۿ]').hasMatch(e.text(ar, 'ar')), isTrue);
      expect(e.text(l, 'en'), l.game_err_paid_space_price);
    });
  });

  group('formats and their venues (KAN-1150)', () {
    Future<void> openVenues(WidgetTester tester, String format) async {
      await _pump(tester, PersonaType.player);
      await _pickFormat(tester, l);
      await _tap(tester, find.text(format));
      await _tap(tester, find.text(l.composer_confirm));
      await _tap(tester, find.text(l.composer_select));
    }

    final Finder rows = find.byType(GameSheetOptionRow);

    testWidgets('a format no space carries is offered, in size order', (
      tester,
    ) async {
      await _pump(tester, PersonaType.player);
      await _pickFormat(tester, l);
      expect(
        tester.getTopLeft(find.text('Street')).dy,
        lessThan(tester.getTopLeft(find.text('Standard')).dy),
      );
    });

    testWidgets('a format some spaces carry still lists all of them', (
      tester,
    ) async {
      await openVenues(tester, 'Standard');
      expect(rows, findsNWidgets(3));
      expect(
        find.descendant(of: rows.first, matching: find.text('Dome · Pitch 1')),
        findsOneWidget,
      );
    });

    test('spacesForFormat: the format first, each group in its order', () {
      final spaces = [
        _space('1', 'A', null),
        _space('2', 'B', ['x']),
        _space('3', 'C', ['y']),
        _space('4', 'D', ['y', 'x']),
      ];
      List<Object?> ids(List<Map<String, dynamic>> l) => [
        for (final s in l) s['id'],
      ];
      expect(ids(spacesForFormat(spaces, 'x')), [
        'vs-2',
        'vs-4',
        'vs-1',
        'vs-3',
      ]);
      // KAN-1151: once venues have formats recorded, only the tagged ones.
      expect(ids(spacesForFormat(spaces, 'x', formatsRecorded: true)), [
        'vs-2',
        'vs-4',
      ]);
      expect(spacesForFormat(spaces, 'z', formatsRecorded: true), isEmpty);
    });

    testWidgets('a format no space carries lists all the spaces', (
      tester,
    ) async {
      await openVenues(tester, 'Street');
      expect(rows, findsNWidgets(3));
    });

    testWidgets('a search with no hit does not widen the list', (tester) async {
      await openVenues(tester, 'Standard');
      await tester.enterText(
        find.descendant(
          of: find.byType(ComposerSearchField),
          matching: find.byType(EditableText),
        ),
        'Nowhere',
      );
      await _settle(tester);
      expect(rows, findsNothing);
      expect(find.text(l.game_no_matches), findsOneWidget);
    });

    for (final format in ['Standard', 'Street']) {
      testWidgets('a failed read is an error, not a list: $format', (
        tester,
      ) async {
        _spacesFail = true;
        await openVenues(tester, format);
        expect(rows, findsNothing);
        expect(find.text(l.listing_load_venues_failed), findsOneWidget);
        expect(find.text(l.composer_no_venues), findsNothing);
      });
    }

    testWidgets('a sport with no space keeps its empty state', (tester) async {
      _hasSpaces = false;
      await openVenues(tester, 'Street');
      expect(find.text(l.composer_no_venues), findsOneWidget);
    });

    testWidgets('changing the format clears the venue and resets the count', (
      tester,
    ) async {
      await openVenues(tester, 'Street');
      await _tap(tester, find.text('Arena · Pitch 2'));
      await _tap(tester, find.text(l.composer_confirm));
      expect(find.text('Arena · Pitch 2'), findsOneWidget);
      await _tap(tester, find.text('Street'));
      await _tap(tester, find.text('Standard'));
      await _tap(tester, find.text(l.composer_confirm));
      expect(find.text('Arena · Pitch 2'), findsNothing);
      await _tap(tester, find.text(l.composer_select));
      expect(rows, findsNWidgets(3));
      await _tap(tester, find.text('Dome · Pitch 1'));
      await _tap(tester, find.text(l.composer_confirm));
      expect(find.text('Dome · Pitch 1'), findsOneWidget);
    });

    testWidgets('a game at a space of another format sends its own count', (
      tester,
    ) async {
      await _pump(tester, PersonaType.player);
      await _fill(
        tester,
        l,
        price: '0',
        format: 'Street',
        space: 'Bowl · Pitch 3',
      );
      await _tap(tester, _submit);
      final body = _creates.single.$2;
      expect(body['p_sport_variant_id'], 'v-street');
      expect(body['p_venue_space_id'], 'vs-3');
      expect(body['p_max_players'], 10);
    });
  });

  for (final code in <String>[
    'persona_not_allowed',
    'no_profile_of_requested_type',
  ]) {
    testWidgets('$code shows the refusal copy, never the code', (tester) async {
      _failWith = code;
      await _pump(tester, PersonaType.player);
      await _fill(tester, l, price: '0');
      await _tap(tester, _submit);
      expect(_creates, hasLength(1));
      expect(find.text(l.game_err_create_refused), findsWidgets);
      expect(find.textContaining(code), findsNothing);
    });
  }

  testWidgets('a deleted format is dropped and the list is read again', (
    tester,
  ) async {
    _failWith = 'invalid_sport_variant';
    await _pump(tester, PersonaType.player);
    await _fill(tester, l, price: '0');
    _formatGone = true;
    await _tap(tester, _submit);
    expect(find.text(l.game_error_invalid_format), findsWidgets);
    expect(find.text('Standard'), findsNothing);
    await _tap(tester, find.text(l.game_select_format));
    expect(find.text('5-a-side'), findsOneWidget);
    expect(find.text('Standard'), findsNothing);
  });

  testWidgets('an unknown server code shows the generic sentence', (
    tester,
  ) async {
    _failWith = 'some_new_server_code';
    await _pump(tester, PersonaType.player);
    await _fill(tester, l, price: '0');
    await _tap(tester, _submit);
    expect(find.text(l.game_error_generic), findsWidgets);
    expect(find.textContaining('some_new_server_code'), findsNothing);
  });
}
