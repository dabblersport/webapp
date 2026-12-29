// Signing out and in as another user in the same run: the profile bootstrap
// runs again, so the next user has a persona and Home keeps its Create button.
import 'package:dabbler/core/auth/session_cleanup.dart';
import 'package:dabbler/data/models/profile/user_profile.dart';
import 'package:dabbler/features/auth_onboarding/presentation/providers/auth_profile_providers.dart'
    show currentUserIdProvider;
import 'package:dabbler/features/profile/domain/models/persona_rules.dart';
import 'package:dabbler/features/profile/presentation/controllers/organiser_profile_controller.dart';
import 'package:dabbler/features/profile/presentation/controllers/preferences_controller.dart';
import 'package:dabbler/features/profile/presentation/controllers/privacy_controller.dart';
import 'package:dabbler/features/profile/presentation/controllers/profile_controller.dart';
import 'package:dabbler/features/profile/presentation/controllers/settings_controller.dart';
import 'package:dabbler/features/profile/presentation/controllers/sports_profile_controller.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _personas = {'a': 'contributor', 'b': 'partner'};

class _Profile extends StateNotifier<ProfileState>
    implements ProfileController {
  _Profile() : super(const ProfileState());
  @override
  Future<void> loadProfile(
    String userId, {
    String? profileType,
    bool filterActive = true,
    String? profileId,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 1));
    if (!mounted || profileType != _personas[userId]) return;
    state = ProfileState(
      profile: UserProfile(
        id: 'p-$userId',
        userId: userId,
        displayName: userId,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
        personaType: _personas[userId],
      ),
    );
  }

  @override
  Future<void> refreshProfile() async {}
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Sports extends StateNotifier<SportsProfileState>
    implements SportsProfileController {
  _Sports() : super(const SportsProfileState());
  @override
  Future<void> loadSportsProfiles(String userId, {String? profileId}) async {}
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Organiser extends StateNotifier<OrganiserProfileState>
    implements OrganiserProfileController {
  _Organiser() : super(const OrganiserProfileState());
  @override
  Future<void> loadOrganiserProfiles(String u, {String? profileId}) async {}
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Settings extends StateNotifier<SettingsState>
    implements SettingsController {
  _Settings() : super(const SettingsState());
  @override
  Future<void> loadSettings(String userId) async {}
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Prefs extends StateNotifier<PreferencesState>
    implements PreferencesController {
  _Prefs() : super(const PreferencesState());
  @override
  Future<void> loadPreferences(String userId) async {}
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Privacy extends StateNotifier<PrivacyState>
    implements PrivacyController {
  _Privacy() : super(const PrivacyState());
  @override
  Future<void> loadPrivacySettings(String userId) async {}
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

final _reset = Provider<void Function()>(
  (ref) =>
      () => resetUserScopedProviders(ref),
);

void main() {
  late String? uid;
  late ProviderContainer c;

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    uid = 'a';
    c = ProviderContainer(
      overrides: [
        currentUserIdProvider.overrideWith((ref) => uid),
        profileControllerProvider.overrideWith((ref) => _Profile()),
        sportsProfileControllerProvider.overrideWith((ref) => _Sports()),
        organiserProfileControllerProvider.overrideWith((ref) => _Organiser()),
        settingsControllerProvider.overrideWith((ref) => _Settings()),
        preferencesControllerProvider.overrideWith((ref) => _Prefs()),
        privacyControllerProvider.overrideWith((ref) => _Privacy()),
      ],
    );
    addTearDown(c.dispose);
  });

  test('the next user gets their own persona, so Create shows', () async {
    // The shell watches the bootstrap for the whole run.
    c.listen(initializeProfileDataProvider, (_, _) {});
    await c.read(initializeProfileDataProvider.future);
    expect(c.read(activePersonaProvider)?.name, 'contributor');

    uid = null;
    c.read(_reset)();
    await c.read(initializeProfileDataProvider.future);
    expect(c.read(activePersonaProvider), isNull);

    uid = 'b';
    c.read(_reset)();
    await c.read(initializeProfileDataProvider.future);
    expect(c.read(activePersonaProvider)?.name, 'partner');
    expect(canCreateGameOrMeetup(c.read(activePersonaProvider)), isTrue);
  });

  test('a bootstrap cut short by sign-out does not seed a persona', () async {
    c.listen(initializeProfileDataProvider, (_, _) {});
    await Future<void>.delayed(Duration.zero);
    uid = null;
    c.read(_reset)();
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(c.read(activePersonaProvider), isNull);
  });
}
