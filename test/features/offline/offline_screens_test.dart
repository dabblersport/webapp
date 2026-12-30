// KAN-1135: real screens against a backend that cannot be reached, then back.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/core/services/connectivity_service.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/games/presentation/screens/join_game/game_detail_screen.dart';
import 'package:dabbler/features/profile/presentation/screens/settings/privacy_settings_screen.dart';
import 'package:dabbler/features/profile/presentation/screens/settings/profile_sports_screen.dart';
import 'package:dabbler/data/models/social/comment.dart';
import 'package:dabbler/data/models/social/post.dart';
import 'package:dabbler/data/models/social/post_enums.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/profile/presentation/screens/profile/profile_screen.dart';
import 'package:dabbler/features/profile/presentation/screens/profile/user_profile_screen.dart';
import 'package:dabbler/features/social/presentation/screens/post_detail_screen.dart';
import 'package:dabbler/features/social/providers/post_providers.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide LocalStorage;
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../helpers/supabase_test_client.dart';
import '../../support/render_mode.dart';

const String _shotsDir = String.fromEnvironment('OFFLINE_SHOTS_DIR');
const String _football = '3f0c2a11-7d1e-4b57-9a40-0d6a4f3c1b22';
const String _unknown = '9b1deb4d-3b7d-4bad-9bdd-2b0d7b3dcb6d';

bool _online = false;
bool _followsFail = false;
final Post _post = Post(
  id: 'p1',
  authorProfileId: 'prof-a',
  authorUserId: 'user-a',
  authorDisplayName: 'Sam',
  kind: PostKind.original,
  visibility: PostVisibility.public,
  body: 'Who is in on Sunday?',
  createdAt: DateTime(2026, 8, 16, 20),
  updatedAt: DateTime(2026, 8, 16, 20),
);

final List<String> _asked = <String>[];

Future<http.Response> _backend(http.Request r) async {
  final table = r.url.pathSegments.last;
  _asked.add(table);
  if (!_online || _followsFail && table == SupabaseConfig.profileFollowsTable) {
    throw http.ClientException(
      'ClientException with SocketException: Failed host lookup',
      r.url,
    );
  }
  final one = (r.headers['Accept'] ?? r.headers['accept'] ?? '').contains(
    'object',
  );
  List<Map<String, dynamic>> rows = const [];
  if (table == SupabaseConfig.vGameCardTable) {
    rows = [
      {
        'id': 'g1',
        'title': 'Sunday Kickabout',
        'start_at': '2027-08-30T10:00:00Z',
        'end_at': '2027-08-30T11:00:00Z',
        'capacity': 10,
        'roster_count': 8,
      },
    ];
  } else if (table == SupabaseConfig.usersTable) {
    rows = [
      {
        'id': 'prof',
        'user_id': 'u1',
        'display_name': 'Sam',
        'username': 'sam',
        'persona_type': 'player',
        'is_active': true,
        'created_at': '2026-01-01T00:00:00Z',
        'updated_at': '2026-01-01T00:00:00Z',
        'profile_type': 'player',
        'interests': [_football, _unknown],
      },
    ];
  } else if (table == SupabaseConfig.sportProfilesTable) {
    rows = [
      {'sport': 'football', 'skill_level': 5},
    ];
  }
  return one && rows.isNotEmpty
      ? jsonObjectResponse(rows.first, request: r)
      : http.Response(
          jsonEncode(rows),
          200,
          headers: {'content-type': 'application/json'},
          request: r,
        );
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

const Key _shot = Key('shot');

Future<void> _shoot(WidgetTester tester, String name) async {
  if (_shotsDir.isEmpty) return;
  await tester.runAsync(() async {
    final RenderRepaintBoundary b =
        tester.renderObject(find.byKey(_shot)) as RenderRepaintBoundary;
    final ui.Image image = await b.toImage();
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    Directory(_shotsDir).createSync(recursive: true);
    File('$_shotsDir/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await sb.Supabase.initialize(
      url: 'https://test.supabase.co',
      anonKey: 'test-anon-key',
      httpClient: MockClient(_backend),
      debug: false,
      authOptions: const FlutterAuthClientOptions(
        localStorage: EmptyLocalStorage(),
        detectSessionInUri: false,
        autoRefreshToken: false,
      ),
    );
    await Supabase.instance.client.auth.setInitialSession(
      fakeSessionJson(userId: 'u1'),
    );
    await loadRenderFonts();
  });
  setUp(() {
    _online = false;
    _asked.clear();
  });

  Future<ConnectivityNotifier> pump(
    WidgetTester tester,
    Widget screen,
    Locale locale,
    Size size, {
    List<Override> overrides = const [],
  }) async {
    final link = ConnectivityNotifier(
      changes: const Stream<List<ConnectivityResult>>.empty(),
      check: () async => const [ConnectivityResult.mobile],
    );
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          connectivityProvider.overrideWith((ref) => link),
          sportsProvider.overrideWith(
            (ref) async => [
              const Sport(
                id: _football,
                nameEn: 'Football',
                sportKey: 'football',
              ),
            ],
          ),
          ...overrides,
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          builder: (context, child) => DabblerToastProvider(
            child: RepaintBoundary(key: _shot, child: child),
          ),
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: DabblerDesignSystemTheme.withFonts(
            DabblerDesignSystemTheme.withTokens(renderThemeBase()),
            locale: locale,
          ),
          home: screen,
        ),
      ),
    );
    await _settle(tester);
    return link;
  }

  Future<void> comeBack(WidgetTester tester, ConnectivityNotifier link) async {
    link.reportFailure(http.ClientException('Failed host lookup'));
    await _settle(tester);
    _online = true;
    link.reportSuccess();
    await _settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 90));
  }

  for (final locale in const [Locale('en'), Locale('ar')]) {
    for (final size in const [Size(390, 844), Size(1440, 900)]) {
      final l = lookupAppLocalizations(locale);
      final at = '${locale.languageCode}-${size.width.toInt()}';

      testWidgets('game page [$at]', (tester) async {
        final link = await pump(
          tester,
          GameDetailScreen(gameId: 'g-$at'),
          locale,
          size,
        );
        expect(find.text(l.game_load_failed), findsOneWidget);
        expect(find.text(l.error_connection), findsOneWidget);
        expect(find.text(l.feed_retry), findsOneWidget);
        expect(find.text(l.gd_go_back), findsNothing);
        await _shoot(tester, 'game-$at');
        final before = _asked
            .where((t) => t == SupabaseConfig.vGameCardTable)
            .length;
        await comeBack(tester, link);
        expect(find.text(l.error_connection), findsNothing);
        expect(find.textContaining('Sunday Kickabout'), findsWidgets);
        expect(
          _asked.where((t) => t == SupabaseConfig.vGameCardTable).length,
          before + 1,
        );
        await close(tester);
      });

      testWidgets('sports preferences [$at]', (tester) async {
        final link = await pump(
          tester,
          const ProfileSportsScreen(),
          locale,
          size,
        );
        expect(find.text(l.sports_prefs_load_failed), findsOneWidget);
        expect(find.text(l.error_connection), findsOneWidget);
        expect(find.text(l.feed_retry), findsOneWidget);
        await _shoot(tester, 'sports-$at');
        await comeBack(tester, link);
        expect(find.text(l.sports_prefs_load_failed), findsNothing);
        // The stored sport id is a name now, and its card is found: enabled.
        expect(find.textContaining(_football), findsNothing);
        expect(find.textContaining(_unknown), findsNothing);
        expect(find.text(l.game_sport), findsOneWidget);
        expect(
          tester
              .widgetList<DabblerToggle>(find.byType(DabblerToggle))
              .where((t) => t.checked)
              .length,
          greaterThanOrEqualTo(1),
        );
        await _shoot(tester, 'sports-back-$at');
        await close(tester);
      });

      testWidgets('privacy settings [$at]', (tester) async {
        final link = await pump(
          tester,
          const PrivacySettingsScreen(),
          locale,
          size,
        );
        expect(find.text(l.settings_load_failed), findsOneWidget);
        expect(find.text(l.error_connection), findsOneWidget);
        // Never the defaults, as if they were the user's.
        expect(find.text(l.priv_preset_public), findsNothing);
        await _shoot(tester, 'privacy-$at');
        await comeBack(tester, link);
        expect(find.text(l.settings_load_failed), findsNothing);
        expect(find.text(l.priv_preset_public), findsOneWidget);
        await close(tester);
      });

      testWidgets('another profile [$at]', (tester) async {
        final link = await pump(
          tester,
          const UserProfileScreen(userId: 'u2', profileId: 'p2'),
          locale,
          size,
        );
        expect(find.text(l.error_connection), findsWidgets);
        expect(find.text(l.feed_retry), findsWidgets);
        expect(find.text(l.user_profile_error_not_found_title), findsNothing);
        expect(find.text('0'), findsNothing);
        await _shoot(tester, 'visitor-$at');
        await comeBack(tester, link);
        await close(tester);
      });

      testWidgets('own profile [$at]', (tester) async {
        final link = await pump(tester, const ProfileScreen(), locale, size);
        await _settle(tester);
        await _shoot(tester, 'own-$at');
        expect(find.text('0'), findsNothing);
        expect(find.text(l.error_connection), findsWidgets);
        expect(find.text(l.feed_retry), findsWidgets);
        // The profile comes back while its counts still fail: a dash, not a 0.
        _followsFail = true;
        await comeBack(tester, link);
        await _shoot(tester, 'own-back-$at');
        expect(find.text(l.error_connection), findsNothing);
        expect(find.text('—'), findsNWidgets(2));
        expect(find.text(l.feed_retry), findsNWidgets(2));
        _followsFail = false;
        await comeBack(tester, link);
        expect(find.text('—'), findsNothing);
        await _shoot(tester, 'own-loaded-$at');
        await close(tester);
      });

      testWidgets('replies of a post [$at]', (tester) async {
        var reads = 0;
        final link = await pump(
          tester,
          const PostDetailScreen(postId: 'p1'),
          locale,
          size,
          overrides: [
            postDetailProvider.overrideWith((ref, id) async => _post),
            postCommentsProvider.overrideWith((ref, id) async {
              reads++;
              if (!_online) throw http.ClientException('Failed host lookup');
              return const <PostComment>[];
            }),
            myProfileIdProvider.overrideWith((ref) async => 'prof'),
          ],
        );
        expect(find.text(l.post_detail_replies_failed), findsOneWidget);
        expect(find.text(l.error_connection), findsOneWidget);
        await _shoot(tester, 'post-$at');
        await tester.ensureVisible(find.text(l.feed_retry));
        await tester.tap(find.text(l.feed_retry));
        await _settle(tester);
        expect(reads, 2);
        await comeBack(tester, link);
        expect(reads, 3);
        expect(find.text(l.post_detail_replies_failed), findsNothing);
        await close(tester);
      });
    }
  }
}
