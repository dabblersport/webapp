// Edit profile: the primary sport must be one of My sports on the server. A
// sport that is only followed joins them before the profile is saved, the
// primary cannot be unticked, and a refusal never shows the raw error.
import 'dart:convert';

import 'package:dabbler/core/utils/birth_date_limits.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile_edit/profile_edit_fields.dart';
import 'package:dabbler/features/profile/presentation/screens/profile_edit_screen.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile_edit/profile_edit_sports.dart';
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

import '../../support/render_mode.dart';
import 'settings_test_overrides.dart' show signInFakeUser;

/// Every write, as `METHOD path-end`, with its body.
final _writes = <(String, Map<String, dynamic>)>[];
var _persona = 'contributor';
var _refuseAdd = false;
String? _followAnswer;
int? _age;

http.Response _json(Object? body, http.Request r, [int status = 200]) =>
    http.Response(
      jsonEncode(body),
      status,
      request: r,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

Future<http.Response> _serve(http.Request r) async {
  final end = r.url.pathSegments.last;
  if (r.method != 'GET') {
    _writes.add((
      '${r.method} $end',
      r.body.isEmpty ? {} : jsonDecode(r.body) as Map<String, dynamic>,
    ));
    if (end == 'rpc_add_my_sport') {
      return _refuseAdd
          ? _json({'code': '42501', 'message': 'secret server words'}, r, 403)
          : _json('added', r);
    }
    if (end == 'rpc_unfollow_sport' && _followAnswer != null) {
      return _json(_followAnswer, r);
    }
    if (end == 'update_user_profile') return _json({'id': 'p1'}, r);
    if (r.url.path.contains('/rpc/')) return _json('unchanged', r);
    return _json([
      {'id': 'p1', 'user_id': 'u1'},
    ], r);
  }
  final single = (r.headers['Accept'] ?? r.headers['accept'] ?? '').contains(
    'vnd.pgrst.object',
  );
  final rows = switch (end) {
    'sports' => [
      for (final (id, key, name) in [
        ('s1', 'football', 'Football'),
        ('s2', 'padel', 'Padel'),
      ])
        {
          'id': id,
          'sport_key': key,
          'name_en': name,
          'category': 'team',
          'is_active': true,
        },
    ],
    'profiles' => [
      {
        'id': 'p1',
        'user_id': 'u1',
        'persona_type': _persona,
        'display_name': 'Sam Player',
        'username': 'sam',
        'interests': ['s1', 's2'],
        'primary_sport': 's1',
        'is_active': true,
        'age': _age,
      },
    ],
    'sport_profiles' => [
      {'profile_id': 'p1', 'sport': 'football', 'skill_level': 5},
    ],
    _ => <Map<String, Object?>>[],
  };
  return _json(single ? rows.firstOrNull : rows, r);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

final _en = lookupAppLocalizations(const Locale('en'));

Future<void> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(393, 3200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    initialLocation: '/edit',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const SizedBox(),
        routes: [
          GoRoute(path: 'edit', builder: (_, _) => const ProfileEditScreen()),
        ],
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: DabblerDesignSystemTheme.withFonts(
          DabblerDesignSystemTheme.withTokens(renderThemeBase()),
          locale: const Locale('en'),
        ),
        builder: (_, child) => DabblerToastProvider(child: child!),
      ),
    ),
  );
  await _settle(tester);
}

Future<void> _choosePadelAndSave(WidgetTester tester) async {
  tester
      .widget<DabblerSelect<String>>(
        find.byWidgetPredicate(
          (w) => w is DabblerSelect<String> && w.label == 'Primary Sport',
        ),
      )
      .onChanged!('s2');
  await tester.pump();
  await tester.tap(find.text(_en.game_save_changes));
  await _settle(tester);
}

Future<void> _untickPadel(WidgetTester tester) async {
  final section = tester.widget<ProfileEditInterestsSection>(
    find.byType(ProfileEditInterestsSection),
  );
  final MapEntry(:key, :value) = section.sportsByCategory.entries.first;
  section.onOpenCategory(key, value);
  await _settle(tester);
  await tester.tap(find.text('Padel').last);
  await _settle(tester);
  Navigator.of(
    tester.element(find.byType(ProfileEditCategorySportsSheet)),
  ).pop();
  await _settle(tester);
}

int _indexOf(String write) => _writes.indexWhere((w) => w.$1 == write);

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://test.supabase.co',
      anonKey: 'test-anon-key',
      httpClient: MockClient(_serve),
      authOptions: const FlutterAuthClientOptions(
        localStorage: EmptyLocalStorage(),
        autoRefreshToken: false,
      ),
    );
    await signInFakeUser();
  });

  setUp(() {
    _writes.clear();
    _persona = 'contributor';
    _refuseAdd = false;
    _followAnswer = null;
    _age = null;
  });

  testWidgets('a followed sport joins My sports before it is saved as the '
      'primary', (tester) async {
    await _open(tester);
    await _choosePadelAndSave(tester);
    final add = _indexOf('POST rpc_add_my_sport');
    final save = _writes.indexWhere((w) => w.$2['primary_sport'] == 's2');
    expect(add, 0);
    expect(save, greaterThan(add));
    // The level was not chosen, so none is claimed.
    expect(_writes[add].$2, {'p_profile_id': 'p1', 'p_sport_id': 's2'});
    expect(find.byType(ProfileEditScreen), findsNothing);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('a refusal saves nothing and shows no raw error', (tester) async {
    _refuseAdd = true;
    await _open(tester);
    await _choosePadelAndSave(tester);
    expect(_writes.map((w) => w.$1), ['POST rpc_add_my_sport']);
    expect(find.text(_en.profile_edit_save_failed), findsOneWidget);
    expect(find.textContaining('secret server words'), findsNothing);
    expect(find.byType(ProfileEditScreen), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('a partner has no My sports, so none is added', (tester) async {
    _persona = 'partner';
    await _open(tester);
    await _choosePadelAndSave(tester);
    expect(_indexOf('POST rpc_add_my_sport'), -1);
    expect(_writes.any((w) => w.$2['primary_sport'] == 's2'), isTrue);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('a refused change to the other sports says so and stays', (
    tester,
  ) async {
    _followAnswer = 'blocked_in_my_sports';
    await _open(tester);
    await _untickPadel(tester);
    await tester.tap(find.text(_en.game_save_changes));
    await _settle(tester);
    expect(_indexOf('POST rpc_unfollow_sport'), isNot(-1));
    expect(find.text(_en.profile_edit_save_failed), findsOneWidget);
    expect(find.text(_en.profile_edit_saved), findsNothing);
    expect(find.byType(ProfileEditScreen), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));

    // Trying again once the server takes it.
    _followAnswer = 'unfollowed';
    await tester.tap(find.text(_en.game_save_changes));
    await _settle(tester);
    expect(find.byType(ProfileEditScreen), findsNothing);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('someone younger than the limit can open and save, and their '
      'age stays as it was', (tester) async {
    _age = 12;
    await _open(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('12'), findsOneWidget);
    await tester.tap(find.text(_en.game_save_changes));
    await _settle(tester);
    final update = _writes[_indexOf('POST update_user_profile')].$2;
    expect(update['user_age'] ?? update['p_age'] ?? update, 12);
    expect(find.byType(ProfileEditScreen), findsNothing);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('the birth date limits are the shared ones', (tester) async {
    await _open(tester);
    final field = tester.widget<ProfileEditDobField>(
      find.byType(ProfileEditDobField),
    );
    final now = DateTime.now();
    expect(field.maximum, BirthDateLimits.latest(now));
    expect(field.minimum, BirthDateLimits.earliest(now));
  });

  testWidgets('the primary sport cannot be unticked', (tester) async {
    await _open(tester);
    final section = tester.widget<ProfileEditInterestsSection>(
      find.byType(ProfileEditInterestsSection),
    );
    final MapEntry(:key, :value) = section.sportsByCategory.entries.first;
    section.onOpenCategory(key, value);
    await _settle(tester);
    await tester.tap(find.text('Football').last);
    await _settle(tester);
    expect(find.text(_en.manage_sports_remove_primary), findsOneWidget);
    expect(
      tester
          .widget<ProfileEditInterestsSection>(
            find.byType(ProfileEditInterestsSection, skipOffstage: false),
          )
          .selectedIds,
      {'s1', 's2'},
    );
    await tester.pump(const Duration(seconds: 10));
  });
}
