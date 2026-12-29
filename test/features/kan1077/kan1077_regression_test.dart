// KAN-1077: QA re-check leftovers after KAN-1074/1075.
// D4  — the profile bootstrap re-reads the row by id (the user-id load can be
//       a stale on-device copy that predates a follow).
// D7  — a recent language pick on this device beats a stale account copy,
//       and is stored before the switch shows.
// D8  — the hero tile shows a dash, not 0, while the posts count loads.
// Manage Sports — Following re-syncs from the server list.
// English leftovers — "Dubai" in Arabic; game title fallback.

import 'package:dabbler/core/providers/locale_provider.dart';
import 'package:dabbler/data/models/profile/user_profile.dart';
import 'package:dabbler/data/models/social/post.dart';
import 'package:dabbler/features/auth_onboarding/presentation/providers/auth_profile_providers.dart'
    show currentUserIdProvider;
import 'package:dabbler/features/games/presentation/controllers/game_view_controller.dart';
import 'package:dabbler/features/profile/domain/services/sport_selection.dart';
import 'package:dabbler/features/profile/presentation/controllers/organiser_profile_controller.dart';
import 'package:dabbler/features/profile/presentation/controllers/preferences_controller.dart';
import 'package:dabbler/features/profile/presentation/controllers/privacy_controller.dart';
import 'package:dabbler/features/profile/presentation/controllers/profile_controller.dart';
import 'package:dabbler/features/profile/presentation/controllers/settings_controller.dart';
import 'package:dabbler/features/profile/presentation/controllers/sports_profile_controller.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/own_profile_stats.dart';
import 'package:dabbler/features/social/domain/posted_from.dart';
import 'package:dabbler/l10n/app_localizations_ar.dart';
import 'package:dabbler/l10n/app_localizations_en.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../profile/profile_render_support.dart';

UserProfile _profile({List<String>? interests}) => UserProfile(
  id: 'p1',
  userId: 'u1',
  displayName: 'Gym fan',
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
  interests: interests,
  personaType: 'player',
);

class _Profile extends StateNotifier<ProfileState>
    implements ProfileController {
  _Profile() : super(const ProfileState());
  int refreshes = 0;
  @override
  Future<void> loadProfile(
    String userId, {
    String? profileType,
    bool filterActive = true,
    String? profileId,
  }) async {
    // The user-id load answers from the stale cached copy: no Gym yet.
    state = ProfileState(profile: _profile(interests: const ['fb']));
  }

  @override
  Future<void> refreshProfile() async {
    refreshes++;
    state = ProfileState(profile: _profile(interests: const ['fb', 'gym']));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Sports extends StateNotifier<SportsProfileState>
    implements SportsProfileController {
  _Sports() : super(const SportsProfileState());
  @override
  Future<void> loadSportsProfiles(String userId, {String? profileId}) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Organiser extends StateNotifier<OrganiserProfileState>
    implements OrganiserProfileController {
  _Organiser() : super(const OrganiserProfileState());
  @override
  Future<void> loadOrganiserProfiles(
    String userId, {
    String? profileId,
  }) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Settings extends StateNotifier<SettingsState>
    implements SettingsController {
  _Settings() : super(const SettingsState());
  @override
  Future<void> loadSettings(String userId) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Prefs extends StateNotifier<PreferencesState>
    implements PreferencesController {
  _Prefs() : super(const PreferencesState());
  @override
  Future<void> loadPreferences(String userId) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Privacy extends StateNotifier<PrivacyState>
    implements PrivacyController {
  _Privacy() : super(const PrivacyState());
  @override
  Future<void> loadPrivacySettings(String userId) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Post _post({String? city, String? area}) => Post.fromJson({
  'id': 'x',
  'author_user_id': 'u1',
  'author_profile_id': 'p1',
  'kind': 'moment',
  'visibility': 'public',
  'created_at': '2026-12-01T00:00:00Z',
  'updated_at': '2026-12-01T00:00:00Z',
  'posted_from_city': city,
  'posted_from_area': area,
});

void main() {
  group('D4 bootstrap', () {
    test('re-reads the profile by id, so a new follow (Gym) shows', () async {
      SharedPreferences.setMockInitialValues({});
      final profile = _Profile();
      final c = ProviderContainer(
        overrides: [
          currentUserIdProvider.overrideWithValue('u1'),
          profileControllerProvider.overrideWith((ref) => profile),
          sportsProfileControllerProvider.overrideWith((ref) => _Sports()),
          organiserProfileControllerProvider.overrideWith(
            (ref) => _Organiser(),
          ),
          settingsControllerProvider.overrideWith((ref) => _Settings()),
          preferencesControllerProvider.overrideWith((ref) => _Prefs()),
          privacyControllerProvider.overrideWith((ref) => _Privacy()),
        ],
      );
      addTearDown(c.dispose);
      expect(await c.read(initializeProfileDataProvider.future), isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(profile.refreshes, 1);
      expect(c.read(profileControllerProvider).profile!.interests, [
        'fb',
        'gym',
      ]);
    });
  });

  group('D7 language pick', () {
    Future<LocaleNotifier> pick(String lang) async {
      final n = LocaleNotifier();
      try {
        await n.setLocale(Locale(lang));
      } catch (_) {
        // No Supabase in tests: the account write is best-effort.
      }
      return n;
    }

    for (final (from, to) in [('ar', 'en'), ('en', 'ar')]) {
      test('$from→$to survives a stale "$from" account copy', () async {
        SharedPreferences.setMockInitialValues({'mock_language': from});
        LocaleNotifier.debugSetPreloaded(from);
        final n = await pick(to);
        // Stored before/at the switch: a reload preloads it.
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('mock_language'), to);
        await LocaleNotifier.preload();
        final reloaded = LocaleNotifier();
        expect(reloaded.state.languageCode, to);
        // The stale cached profile / server row arrives later.
        await reloaded.hydrateFromLanguage(from, profileId: 'p1');
        expect(reloaded.state.languageCode, to);
        n.dispose();
        reloaded.dispose();
      });
    }

    test(
      'the account agreeing clears the pick; then it is the truth',
      () async {
        SharedPreferences.setMockInitialValues({'mock_language': 'ar'});
        LocaleNotifier.debugSetPreloaded('ar');
        final n = await pick('en');
        await n.hydrateFromLanguage('en', profileId: 'p1');
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('language_picked'), isNull);
        await n.hydrateFromLanguage('ar', profileId: 'p1');
        expect(n.state.languageCode, 'ar');
        n.dispose();
      },
    );

    test('a pick older than a day no longer overrides', () async {
      SharedPreferences.setMockInitialValues({
        'mock_language': 'en',
        'language_picked': 'en',
        'language_picked_at': DateTime.now()
            .subtract(const Duration(days: 2))
            .millisecondsSinceEpoch,
      });
      LocaleNotifier.debugSetPreloaded('en');
      final n = LocaleNotifier();
      await n.hydrateFromLanguage('ar', profileId: 'p1');
      expect(n.state.languageCode, 'ar');
      n.dispose();
    });
  });

  group('D8 hero tile while posts load', () {
    setUpAll(loadProfileFonts);
    for (final locale in const [Locale('en'), Locale('ar')]) {
      testWidgets('[${locale.languageCode}] dash, never 0', (tester) async {
        await pumpProfileScreen(
          tester,
          const Scaffold(
            body: SingleChildScrollView(
              child: OwnProfileStats(posts: null, sportsCount: 1),
            ),
          ),
          locale,
        );
        expect(find.text('—'), findsOneWidget);
        expect(find.text('0'), findsNothing);
      });
    }
  });

  group('Manage Sports following', () {
    test('a stale untick is replaced by the server list', () {
      final s = SportSelection(const ['fb']);
      s.syncFromServer(const ['fb', 'gym']);
      expect(s.isTicked('gym'), isTrue);
      s.syncFromServer(const ['gym']);
      expect(s.isTicked('fb'), isFalse);
    });

    test('a write in flight in the sheet keeps its own state', () {
      final s = SportSelection(const ['fb', 'gym']);
      s.startRemove('gym');
      s.startAdd('tennis');
      s.finish('tennis', removing: false, ok: true);
      s.syncFromServer(const ['fb', 'gym']);
      expect(s.isTicked('gym'), isFalse);
      expect(s.isTicked('tennis'), isFalse);
    });
  });

  group('English leftovers', () {
    final ar = AppLocalizationsAr();
    final en = AppLocalizationsEn();
    test('a stored "Dubai" reads دبي in Arabic, Dubai in English', () {
      expect(
        postedFromHeaderLabel(
          _post(city: 'Dubai', area: 'Marina'),
          legacyCity: ar.post_legacy_city,
        ),
        'Marina, دبي',
      );
      expect(
        postedFromHeaderLabel(
          _post(city: 'Dubai'),
          legacyCity: en.post_legacy_city,
        ),
        'Dubai',
      );
      expect(localizedKnownCity('dubai', dubai: ar.post_legacy_city), 'دبي');
      expect(
        localizedKnownCity('Sharjah', dubai: ar.post_legacy_city),
        'Sharjah',
      );
    });

    test('a game with no title carries no English fallback', () {
      final g = GameView.fromJson({
        'id': 'g1',
        'start_at': '2026-12-20T10:00:00Z',
      });
      expect(g.title, isEmpty);
      expect(ar.gd_untitled_game, 'مباراة');
    });
  });
}
