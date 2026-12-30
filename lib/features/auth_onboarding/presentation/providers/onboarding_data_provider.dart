import 'package:dabbler/core/utils/constants.dart';
import 'package:dabbler/features/auth_onboarding/data/onboarding_intention_store.dart';
import 'package:dabbler/features/auth_onboarding/data/unified_onboarding_client.dart';
import 'package:dabbler/features/auth_onboarding/domain/models/onboarding_intention.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Holds temporary onboarding data during registration flow
/// Data is cleared after successful account creation
class RegistrationOnboardingData {
  final String? email;
  final String? phone;
  final String? displayName;
  final int? age;
  final String? gender;
  final String? intention; // persona_type: player, organiser, host, socialiser
  // KAN-650: what brings the person here. Separate from [intention] above
  // (the legacy persona) and carried only as the stable enum key.
  final OnboardingIntention? onboardingIntention;
  final String? preferredSport; // UUID from sports.id (= primary_sport)
  final List<String>? interests; // list of sport UUIDs
  final String? username;
  final String? country; // User's country from country picker
  final bool
  getUpdates; // Email marketing opt-in (cached, written to user_preferences after account creation)
  final String?
  preferredSportName; // Human-readable sport name for username suggestion engine

  RegistrationOnboardingData({
    this.email,
    this.phone,
    this.displayName,
    this.age,
    this.gender,
    this.intention,
    this.onboardingIntention,
    this.preferredSport,
    this.interests,
    this.username,
    this.country,
    this.getUpdates = true,
    this.preferredSportName,
  }) : assert(
         email != null || phone != null,
         'Either email or phone must be provided',
       );

  RegistrationOnboardingData copyWith({
    String? email,
    String? phone,
    String? displayName,
    int? age,
    String? gender,
    String? intention,
    OnboardingIntention? onboardingIntention,
    String? preferredSport,
    List<String>? interests,
    String? username,
    String? country,
    bool? getUpdates,
    String? preferredSportName,
    bool clearGender = false,
  }) {
    return RegistrationOnboardingData(
      email: email ?? this.email,
      phone: phone ?? this.phone,
      displayName: displayName ?? this.displayName,
      age: age ?? this.age,
      gender: clearGender ? null : (gender ?? this.gender),
      intention: intention ?? this.intention,
      onboardingIntention: onboardingIntention ?? this.onboardingIntention,
      preferredSport: preferredSport ?? this.preferredSport,
      interests: interests ?? this.interests,
      username: username ?? this.username,
      country: country ?? this.country,
      getUpdates: getUpdates ?? this.getUpdates,
      preferredSportName: preferredSportName ?? this.preferredSportName,
    );
  }

  /// Convert to Map for passing via GoRouter extra
  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'phone': phone,
      'displayName': displayName,
      'age': age,
      'gender': gender,
      'intention': intention,
      'onboardingIntention': onboardingIntention?.key,
      'preferredSport': preferredSport,
      'interests': interests,
      'username': username,
      'country': country,
      'getUpdates': getUpdates,
      'preferredSportName': preferredSportName,
    };
  }

  /// Create from Map for receiving via GoRouter extra
  static RegistrationOnboardingData fromMap(Map<String, dynamic> map) {
    return RegistrationOnboardingData(
      email: map['email'] as String?,
      phone: map['phone'] as String?,
      displayName: map['displayName'] as String?,
      age: map['age'] as int?,
      gender: map['gender'] as String?,
      intention: map['intention'] as String?,
      onboardingIntention: OnboardingIntention.fromKey(
        map['onboardingIntention'] as String?,
      ),
      preferredSport: map['preferredSport'] as String?,
      interests: map['interests'] != null
          ? List<String>.from(map['interests'] as List)
          : null,
      username: map['username'] as String?,
      country: map['country'] as String?,
      getUpdates: (map['getUpdates'] as bool?) ?? true,
      preferredSportName: map['preferredSportName'] as String?,
    );
  }

  /// Check if user info screen is complete
  /// Gender is optional, so it is not part of this check.
  bool get hasUserInfo => age != null && age! >= AppConstants.minAge;

  /// Check if intention is selected
  bool get hasIntention => intention != null;

  /// KAN-650: a single required choice; there is no default.
  bool get hasOnboardingIntention => onboardingIntention != null;

  /// KAN-650: the input for `rpc_onboard_unified_profile`, or null while
  /// anything it requires is missing. The persona is not an input: the
  /// server derives it from the intention.
  UnifiedOnboardingInput? toUnifiedInput() {
    final name = displayName;
    final user = username;
    final years = age;
    final chosen = onboardingIntention;
    if (name == null || user == null || years == null || chosen == null) {
      return null;
    }
    return UnifiedOnboardingInput(
      displayName: name,
      username: user,
      age: years,
      gender: gender,
      intention: chosen,
      preferredSport: preferredSport,
      interests: interests,
      country: country,
    );
  }

  /// Check if sports are selected
  bool get hasSports => preferredSport != null;

  /// Check if username is set
  bool get hasUsername => username != null && username!.isNotEmpty;

  /// Check if all onboarding data is complete (except password)
  bool get isComplete =>
      hasUserInfo && hasIntention && hasSports && hasUsername;
}

/// StateNotifier to manage onboarding data
class OnboardingDataNotifier
    extends StateNotifier<RegistrationOnboardingData?> {
  OnboardingDataNotifier({
    OnboardingIntentionStore store = const OnboardingIntentionStore(),
  }) : _store = store,
       super(null);

  final OnboardingIntentionStore _store;

  // KAN-650: a choice made before sign-in has no state to live in yet. It is
  // held here and carried into whichever auth continuation starts the state.
  OnboardingIntention? _pendingIntention;

  /// The chosen intention, whether or not auth has started the state yet.
  OnboardingIntention? get onboardingIntention =>
      state?.onboardingIntention ?? _pendingIntention;

  /// Initialize with email
  void initWithEmail(String email) {
    state = RegistrationOnboardingData(
      email: email,
      onboardingIntention: onboardingIntention,
    );
  }

  /// Initialize with phone
  void initWithPhone(String phone) {
    state = RegistrationOnboardingData(
      phone: phone,
      onboardingIntention: onboardingIntention,
    );
  }

  /// KAN-650: records the single required choice and keeps it for an
  /// interrupted onboarding. Independent of the legacy persona.
  void setOnboardingIntention(OnboardingIntention value) {
    _pendingIntention = value;
    if (state != null) {
      state = state!.copyWith(onboardingIntention: value);
    }
    _store.save(value);
  }

  /// KAN-650: brings back a stored choice after the app was restarted.
  Future<void> restoreOnboardingIntention() async {
    if (onboardingIntention != null) return;
    final stored = await _store.load();
    if (stored == null) return;
    _pendingIntention = stored;
    if (state != null) state = state!.copyWith(onboardingIntention: stored);
  }

  /// Update user info (Screen 1)
  void setUserInfo({String? displayName, required int age, String? gender}) {
    if (state == null) return;
    state = state!.copyWith(
      displayName: displayName,
      age: age,
      gender: gender,
      clearGender: gender == null,
    );
  }

  /// Update intention (Screen 2)
  void setIntention(String intention) {
    if (state == null) return;
    state = state!.copyWith(intention: intention);
  }

  /// Update sports (Screen 3)
  void setSports({
    required String preferredSport,
    List<String>? interests,
    String? preferredSportName,
  }) {
    if (state == null) return;
    state = state!.copyWith(
      preferredSport: preferredSport,
      interests: interests,
      preferredSportName: preferredSportName,
    );
  }

  /// Update username (Screen 4)
  void setUsername(String username) {
    if (state == null) return;
    state = state!.copyWith(username: username);
  }

  /// Store display name + username before navigating to progress screen
  void setIdentity({required String displayName, required String username}) {
    if (state == null) return;
    state = state!.copyWith(displayName: displayName, username: username);
  }

  /// Update email marketing opt-in
  void setGetUpdates(bool value) {
    if (state == null) return;
    state = state!.copyWith(getUpdates: value);
  }

  /// Clear all data (after successful registration or cancellation)
  void clear() {
    _pendingIntention = null;
    _store.clear();
    state = null;
  }

  /// Load from map (when navigating back or restoring state)
  void loadFromMap(Map<String, dynamic> map) {
    state = RegistrationOnboardingData.fromMap(map);
  }
}

/// Provider for onboarding data
final onboardingDataProvider =
    StateNotifierProvider<OnboardingDataNotifier, RegistrationOnboardingData?>(
      (ref) => OnboardingDataNotifier(),
    );
