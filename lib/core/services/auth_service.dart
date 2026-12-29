import 'package:dabbler/utils/logger.dart';
import 'package:dabbler/core/services/active_profile_id_resolver.dart';
import 'package:dabbler/app/profile_existence_cache.dart';
import 'package:dabbler/core/sync/pending_settings_store.dart';
import 'package:dabbler/core/cache/offline_cache.dart';
import 'dart:convert';
import 'package:dabbler/core/errors/request_timeout.dart';
import 'package:dabbler/core/fp/failure.dart' show FailureCode, classifyError;
import 'package:dabbler/core/config/supabase_config.dart';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_web_auth_2/flutter_web_auth_2.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'default_avatar_service.dart';
import 'location_service.dart';
import 'profile_cache_service.dart';
import 'user_service.dart';
import '../config/environment.dart';
import '../../features/profile/data/datasources/profile_data_sources.dart';
import '../../services/notifications/push_notification_service.dart';
import '../../utils/constants/route_constants.dart';
import '../models/google_sign_in_failure.dart';
import '../models/google_sign_in_result.dart';
import '../utils/identifier_detector.dart';
import '../fp/result.dart';
import '../../features/auth_onboarding/data/unified_onboarding_client.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final SupabaseClient _supabase = Supabase.instance.client;
  bool _isUpdateUserProfileRpcUnavailable = false;

  // =====================================================
  // AUTHENTICATION METHODS
  // =====================================================

  // Normalize email to avoid hidden/invisible chars and casing issues
  String _normalizeEmail(String email) {
    // Remove zero-width and BOM chars, collapse/strip whitespace, and lowercase
    final noInvisible = email.replaceAll(RegExp(r"[\u200B-\u200D\uFEFF]"), "");
    final noSpaces = noInvisible.replaceAll(RegExp(r"\s+"), "");
    return noSpaces.trim().toLowerCase();
  }

  /// Sign up with email and password
  Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final normalizedEmail = _normalizeEmail(email);

      final response = await _supabase.auth.signUp(
        email: normalizedEmail,
        password: password,
      );

      return response;
    } catch (e) {
      throw Exception('Sign up failed: $e');
    }
  }

  /// Sign up with email and password (NO metadata - we use profiles table)
  Future<AuthResponse> signUpWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = _normalizeEmail(email);

    try {
      final response = await _supabase.auth.signUp(
        email: normalizedEmail,
        password: password,
        // NO metadata - we store everything in public.profiles
      );

      return response;
    } catch (e) {
      throw Exception(
        'Account creation failed. Please try again later or contact support.',
      );
    }
  }

  /// Create profile in public.profiles table (called after onboarding completes)
  Future<void> createProfile({
    required String userId,
    required String displayName,
    required String username,
    required int age,
    required String gender,
    required String intention,
    required String preferredSport,
    String? interests,
  }) async {
    try {
      // Map intention to profile_type
      final profileType = intention == 'organise' ? 'organiser' : 'player';

      // Check if profile already exists
      final existingProfile = await _supabase
          .from(SupabaseConfig.usersTable)
          .select('id')
          .eq('user_id', userId)
          .maybeSingle();

      if (existingProfile != null) {
        ProfileExistenceCache.instance.markHasProfile(userId);
        return;
      }

      // Update display_name in auth.users metadata
      await _supabase.auth.updateUser(
        UserAttributes(data: {'display_name': displayName}),
      );

      // Create profile with onboarding data
      final profileData = {
        'user_id': userId,
        'display_name': displayName,
        'username': username,
        'age': age,
        'gender': gender.toLowerCase(),
        'intention': intention.toLowerCase(),
        'profile_type': profileType,
        'preferred_sport': preferredSport.toLowerCase(),
        'interests': interests,
      };

      // Insert profile and get the created row with id, profile_type, and preferred_sport
      final insertedProfile = await _supabase
          .from(SupabaseConfig.usersTable)
          .insert(profileData)
          .select('id, profile_type, preferred_sport')
          .single();
      ProfileExistenceCache.instance.markHasProfile(userId);

      // Extract values from inserted profile
      final profileId = insertedProfile['id'] as String;
      final insertedProfileType = insertedProfile['profile_type'] as String;
      final primarySport =
          (insertedProfile['preferred_sport'] ?? preferredSport.toLowerCase())
              as String;

      await DefaultAvatarService(
        client: _supabase,
      ).ensureProfileAvatar(userId: userId, profileId: profileId);

      // Create child profile based on profile_type
      if (insertedProfileType == 'player') {
        // Create sport_profile for player
        try {
          // Use 'sport' column (actual database column name)
          // Primary key is (profile_id, sport)
          final sportProfileData = {
            'profile_id': profileId,
            'sport': primarySport.toLowerCase(),
            'skill_level': 1, // Beginner level
          };
          await _supabase
              .from(SupabaseConfig.sportProfilesTable)
              .insert(sportProfileData)
              .select()
              .single();
        } catch (e) {
          if (e is PostgrestException) {}
          // Don't rethrow - profile creation succeeded, sport profile is secondary
          // But log extensively so we can debug
        }
      } else if (insertedProfileType == 'organiser') {
        // Create organiser record for organiser/business profiles
        try {
          final organiserData = {
            'profile_id': profileId,
            'sport': primarySport.toLowerCase(),
            // Use DB defaults for: organiser_level (1), commission_type ('percent'),
            // commission_value (0), is_verified (false), is_active (true)
          };
          await _supabase
              .from(SupabaseConfig.organiserTable)
              .insert(organiserData)
              .select()
              .single();
        } catch (e) {
          if (e is PostgrestException) {}
          // Don't rethrow - profile creation succeeded, organiser profile is secondary
          // But log extensively so we can debug
        }
      } else {}
    } catch (e) {
      throw Exception('Failed to create user profile: ${e.toString()}');
    }
  }

  /// Sign in with email and password
  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final normalizedEmail = _normalizeEmail(email);

      final response = await _supabase.auth.signInWithPassword(
        email: normalizedEmail,
        password: password,
      );

      return response;
    } catch (e) {
      throw Exception('Sign in failed: $e');
    }
  }

  /// Send a 6-digit OTP code to the user's email (passwordless flow).
  Future<void> sendOtp({
    required String identifier,
    required IdentifierType type,
  }) async {
    if (type != IdentifierType.email) {
      throw Exception('Only email OTP is supported.');
    }
    try {
      final normalizedEmail = _normalizeEmail(identifier);
      await _supabase.auth.signInWithOtp(email: normalizedEmail);
    } catch (e) {
      throw Exception('Failed to send OTP: $e');
    }
  }

  /// Verify the email OTP code. No profile writes here — deferred to
  /// completeOnboarding().
  Future<AuthResponse> verifyOtp({
    required String identifier,
    required IdentifierType type,
    required String token,
  }) async {
    if (type != IdentifierType.email) {
      throw Exception('Only email OTP is supported.');
    }
    try {
      final normalizedEmail = _normalizeEmail(identifier);
      return await _supabase.auth.verifyOTP(
        email: normalizedEmail,
        token: token,
        type: OtpType.email,
      );
    } on AuthException catch (e) {
      throw Exception(_friendlyOtpError(e));
    } catch (e) {
      throw Exception('Something went wrong. Please try again.');
    }
  }

  /// Maps Supabase OTP auth errors to user-friendly messages.
  String _friendlyOtpError(AuthException e) {
    final msg = e.message.toLowerCase();
    if (msg.contains('expired') ||
        msg.contains('invalid') ||
        e.code == 'otp_expired') {
      return 'That code has expired or is incorrect. Please request a new one and try again.';
    }
    if (msg.contains('rate limit') || msg.contains('too many')) {
      return 'Too many attempts. Please wait a moment before trying again.';
    }
    return 'Verification failed. Please try again.';
  }

  /// Sign out user — orchestrated teardown per T-004. Order matters: the FCM
  /// token revoke needs `auth.uid()` to still resolve (RLS), so it must run
  /// before `supabase.auth.signOut()`; local caches are cleared before the
  /// Supabase sign-out too, so no UI can read stale cross-account data in
  /// the moment between cache-clear and session end. Every step is
  /// best-effort except the final Supabase sign-out: a failed token revoke
  /// or cache clear must never leave the user stuck signed in — the token
  /// revoke self-heals on next login.
  ///
  /// T-004's 2026-08-28 amendment requires every SharedPreferences/Hive/
  /// FlutterSecureStorage user in `lib/` (`grep -rln "SharedPreferences\|
  /// Hive\.\|FlutterSecureStorage" lib`, 19 files at time of writing) to be
  /// classified session-scoped vs preference-scoped, so a cache added later
  /// has something to check itself against. Classification below; wire any
  /// new session-scoped cache into this method.
  ///
  /// SESSION-SCOPED — wired here: [UserService], [ProfileCacheService],
  /// [LocationService] (GPS fix + area only — `location_prompt_preference`
  /// is a device permission-prompt cooldown, left alone, see preference
  /// list below), and `features/profile/data/datasources/
  /// profile_data_sources.dart`'s `ProfileLocalDataSourceImpl` — an
  /// in-memory, userId-keyed cache of profile/sports/stats data. Live: its
  /// Riverpod provider (`profileLocalDataSourceProvider`) is read in
  /// `settings_screen.dart:707-711` to clear the *current* user's entry on
  /// a persona switch. It was first classified DEAD here by only grepping
  /// for `ProfileLocalDataSourceImpl(`/`ProfileLocalDataSource(` and
  /// missing the provider name itself — corrected 2026-08-28. Converted to
  /// the same singleton pattern as the other three so this method can reach
  /// the identical instance Riverpod hands out and clear every user's
  /// entry on logout, not just the outgoing one's.
  ///
  /// SESSION-SCOPED — not wired here, tracked separately:
  /// - `lib/features/notifications/presentation/providers/
  ///   notification_center_badge_providers.dart` (`LastSeenActivityAtController`)
  ///   — a per-user "last seen notification" marker. Lives in
  ///   `lib/features/notifications/**`, owned by `notifications-specialist`,
  ///   not this agent's contract boundary — flagged to them rather than
  ///   edited here.
  /// - `lib/features/auth_onboarding/presentation/screens/
  ///   email_verification_screen.dart` (`pending_email_onboarding_data`) —
  ///   holds a *new, not-yet-verified* signup's chosen fields, not an
  ///   existing account's data. Already self-clears on successful
  ///   verification. Not wired here because doing so would mean this
  ///   `core/services` file importing a `presentation/screens` widget —
  ///   backwards layering. Residual risk is low and accepted.
  /// - `lib/features/profile/services/onboarding_controller.dart`
  ///   (`onboarding_progress`/`onboarding_session`/`onboarding_analytics`/
  ///   `ab_test_variant`) — onboarding-wizard progress, not namespaced by
  ///   user id. Low-severity (wizard step + A/B bucket, no PII); deferred
  ///   rather than wired for the same layering reason as above.
  /// - `lib/features/rewards/services/progress_tracking_service.dart` and
  ///   `rewards_analytics_service.dart` — already namespace every
  ///   SharedPreferences key with `$_currentUserId`
  ///   (`daily_goals_$_currentUserId` etc.), so a different signed-in user
  ///   cannot read a previous user's rewards data through these keys — no
  ///   cross-account leak today. Full purge on logout deferred: `PLAN.md`/
  ///   `T-010` explicitly carve the rewards slice out of this month's
  ///   Flutter capacity as largely-unreachable code.
  ///
  /// PREFERENCE-SCOPED — deliberately survive logout: [ThemeService],
  /// `core/providers/locale_provider.dart`,
  /// `core/services/mock_localization_service.dart` (legacy/duplicate
  /// language preference), `core/config/notification_preference.dart` (enum
  /// only, no storage of its own),
  /// `features/auth_onboarding/presentation/providers/
  /// selected_country_provider.dart` (region default, no PII — same class
  /// as locale, also used from Settings as a general app preference),
  /// `features/profile/presentation/providers/profile_providers.dart`
  /// (`last_active_profile_type` — the file's own doc comment says this is
  /// designed to survive logout so the user "returns to the same profile"),
  /// and the notification-prompt cooldown in
  /// `services/notifications/push_notification_service_mobile.dart`/
  /// `_web.dart` (separate from the FCM token itself, which *is* revoked
  /// above).
  ///
  /// DEAD — zero call sites outside their own file, verified by grep,
  /// nothing to clear: `core/services/cache_service.dart`'s generic
  /// `CacheService`. (`core/analytics/analytics_storage.dart` and
  /// `analytics_widgets.dart`, formerly listed here, were deleted under
  /// KAN-51 — the sink is server-authoritative via `rpc_track_event`, so
  /// local event batching had nothing to do.)
  Future<void> signOut() async {
    // KAN-1077: the router's profile answer belongs to the signed-in user.
    ProfileExistenceCache.instance.reset();
    ActiveProfileIdResolver.instance.clear();
    try {
      // Bounded (KAN-603): a dead network must not hold sign-out.
      await PushNotificationService.instance.revokeToken().timeout(
        kRequestTimeout,
      );
    } catch (_) {
      // Best-effort — see doc comment above.
    }

    try {
      // KAN-605: the on-device feed and listing cache goes first; it needs no
      // network, so an offline sign-out wipes it too.
      await OfflineCache.wipeAll();
      // KAN-608: edits still waiting for the server are discarded too.
      await const PendingSettingsStore().wipe();
    } catch (_) {
      // Best-effort — see doc comment above.
    }

    try {
      await UserService().clearUserData();
      await ProfileCacheService().clearAll();
      await LocationService().clearLocation();
      await ProfileLocalDataSourceImpl().clearCache();
    } catch (_) {
      // Best-effort — see doc comment above.
    }

    try {
      await _supabase.auth.signOut().timeout(kRequestTimeout);
    } catch (e) {
      // The session is removed on this device before the server call is made,
      // so when only the network failed (timeout or no internet, KAN-603) the
      // local sign-out is complete: report success.
      final FailureCode kind = classifyError(e);
      if (kind == FailureCode.timeout || kind == FailureCode.noInternet) {
        return;
      }
      throw Exception('Sign out failed: $e');
    }
  }

  /// Update user password
  Future<void> updatePassword(String newPassword) async {
    try {
      await _supabase.auth.updateUser(UserAttributes(password: newPassword));
    } catch (e) {
      throw Exception('Password update failed: $e');
    }
  }

  /// Send password reset email
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      // Build deep link that opens the app to reset password screen
      final redirect =
          '${RoutePaths.deepLinkPrefix}${RoutePaths.resetPassword}';
      await _supabase.auth.resetPasswordForEmail(email, redirectTo: redirect);
    } catch (e) {
      throw Exception('Password reset email failed: $e');
    }
  }

  /// Sign in with Google OAuth
  Future<bool> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        // On web, google_sign_in does not return an idToken via the popup flow.
        // Use Supabase's built-in OAuth redirect — it handles the full PKCE flow
        // and sets the session automatically on redirect back.
        await _supabase.auth.signInWithOAuth(
          OAuthProvider.google,
          redirectTo: Uri.base.origin,
          scopes: 'email profile openid',
        );
        // Returns true immediately; the page will redirect to Google and back.
        // The auth state listener picks up the session on return.
        return true;
      }

      if (defaultTargetPlatform == TargetPlatform.iOS) {
        // iOS does not have a configured GoogleService-Info.plist CLIENT_ID, so
        // the native google_sign_in plugin can't initialize (it raises a fatal
        // exception and crashes — this was the App Review crash on iPad).
        //
        // Run Supabase's hosted Google OAuth inside an
        // ASWebAuthenticationSession (via flutter_web_auth_2): the login UI
        // stays in-app and the `dabbler://app/` callback is captured by the
        // auth session itself. This avoids the external-Safari round trip and
        // the "Open Dabbler?" system prompt, which on device could fail to
        // relaunch the app ("app not found"). PKCE is enabled in main.dart, so
        // we build the authorize URL, run the session, then exchange the
        // returned authorization code for a Supabase session.
        final oauth = await _supabase.auth.getOAuthSignInUrl(
          provider: OAuthProvider.google,
          redirectTo: '${RoutePaths.deepLinkPrefix}/',
          scopes: 'email profile openid',
        );

        final String resultUrl;
        try {
          resultUrl = await FlutterWebAuth2.authenticate(
            url: oauth.url,
            callbackUrlScheme: Uri.parse(RoutePaths.deepLinkPrefix).scheme,
          );
        } on PlatformException catch (e) {
          // User dismissed the in-app auth sheet — treat as a no-op, not an
          // error, so callers reset their loading state without showing a
          // failure message.
          if (e.code == 'CANCELED') return false;
          rethrow;
        }

        final code = Uri.parse(resultUrl).queryParameters['code'];
        if (code == null || code.isEmpty) {
          throw Exception(
            'Google sign-in did not return an authorization code.',
          );
        }

        await _supabase.auth.exchangeCodeForSession(code);
        return true;
      }

      // Android native flow.
      //
      // serverClientId tells Credential Manager (Android) which Web OAuth client
      // to mint the idToken for — must match the Web client ID in Supabase.
      final webClientId = Environment.googleWebClientId;
      final googleSignIn = GoogleSignIn(
        scopes: const ['email', 'profile', 'openid'],
        serverClientId: webClientId.isNotEmpty ? webClientId : null,
      );

      // Each stage reports its own sanitized failure (KAN-570): a native
      // sign-in error, a missing id token and a refused exchange are different
      // causes with different fixes, and none may put provider text on screen.
      final GoogleSignInAccount? account;
      try {
        account = await googleSignIn.signIn();
      } catch (e) {
        throw GoogleSignInFailure.from(GoogleSignInStage.native, e);
      }
      if (account == null) return false;

      final String? idToken;
      final String? accessToken;
      try {
        final auth = await account.authentication;
        idToken = auth.idToken;
        accessToken = auth.accessToken;
      } catch (e) {
        throw GoogleSignInFailure.from(GoogleSignInStage.idToken, e);
      }
      if (idToken == null || idToken.isEmpty) {
        throw GoogleSignInFailure(
          GoogleSignInStage.idToken,
          webClientId.isEmpty ? 'no_server_client_id' : 'missing',
        );
      }

      try {
        await _supabase.auth.signInWithIdToken(
          provider: OAuthProvider.google,
          idToken: idToken,
          accessToken: accessToken,
        );
      } catch (e) {
        throw GoogleSignInFailure.from(GoogleSignInStage.exchange, e);
      }

      return true;
    } on GoogleSignInFailure {
      rethrow;
    } catch (e) {
      throw GoogleSignInFailure.from(GoogleSignInStage.unknown, e);
    }
  }

  /// Sign in with Apple.
  ///
  /// iOS: generates a raw nonce client-side, hashes it with SHA-256, asks Apple
  /// for an identity token bound to the hashed nonce, then exchanges the token
  /// with Supabase using `signInWithIdToken`. Supabase verifies the nonce
  /// against the hashed value Apple signed.
  /// Web and Android: Supabase's hosted Apple OAuth (see [signInWithAppleOAuth]).
  /// Returns false if the user cancelled the Apple sign-in sheet.
  Future<bool> signInWithApple() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) {
      return signInWithAppleOAuth(
        isWeb: kIsWeb,
        auth: _supabase.auth,
        authenticate: (url, scheme) =>
            FlutterWebAuth2.authenticate(url: url, callbackUrlScheme: scheme),
      );
    }

    final rawNonce = _generateRawNonce();
    final hashedNonce = sha256.convert(utf8.encode(rawNonce)).toString();

    final AuthorizationCredentialAppleID credential;
    try {
      credential = await SignInWithApple.getAppleIDCredential(
        scopes: const [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
        nonce: hashedNonce,
      );
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) return false;
      rethrow;
    }

    final idToken = credential.identityToken;
    if (idToken == null) {
      throw Exception('Apple Sign In returned no identity token.');
    }

    await _supabase.auth.signInWithIdToken(
      provider: OAuthProvider.apple,
      idToken: idToken,
      nonce: rawNonce,
    );
    return true;
  }

  /// Apple sign-in through Supabase's hosted OAuth, for web and Android.
  ///
  /// Web redirects the page and the auth state listener picks the session up on
  /// return. Android runs the flow in an in-app sheet and exchanges the PKCE
  /// code. [isWeb], [auth] and [authenticate] are injected so a test can drive
  /// either platform.
  @visibleForTesting
  static Future<bool> signInWithAppleOAuth({
    required bool isWeb,
    required GoTrueClient auth,
    required Future<String> Function(String url, String callbackUrlScheme)
    authenticate,
    String? webOrigin,
    Future<void> Function(
      OAuthProvider provider, {
      String? redirectTo,
      String? scopes,
    })?
    webSignIn,
  }) async {
    if (isWeb) {
      // signInWithOAuth is an extension method, so a test injects it here.
      await (webSignIn ?? auth.signInWithOAuth)(
        OAuthProvider.apple,
        redirectTo: webOrigin ?? Uri.base.origin,
        scopes: 'name email',
      );
      return true;
    }

    final oauth = await auth.getOAuthSignInUrl(
      provider: OAuthProvider.apple,
      redirectTo: '${RoutePaths.deepLinkPrefix}/',
      scopes: 'name email',
    );

    final String resultUrl;
    try {
      resultUrl = await authenticate(
        oauth.url,
        Uri.parse(RoutePaths.deepLinkPrefix).scheme,
      );
    } on PlatformException catch (e) {
      // User dismissed the in-app auth sheet: a no-op, not an error.
      if (e.code == 'CANCELED') return false;
      rethrow;
    }

    final code = Uri.parse(resultUrl).queryParameters['code'];
    if (code == null || code.isEmpty) {
      throw Exception('Apple sign-in did not return an authorization code.');
    }

    await auth.exchangeCodeForSession(code);
    return true;
  }

  String _generateRawNonce([int length = 32]) {
    const charset =
        '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-._';
    final random = Random.secure();
    return List.generate(
      length,
      (_) => charset[random.nextInt(charset.length)],
    ).join();
  }

  /// Handle Google sign-in flow and determine the correct path for the user
  /// This should be called AFTER OAuth completes (e.g., from auth state listener)
  Future<GoogleSignInResult> handleGoogleSignInFlow() =>
      _handleOAuthSignInFlow('google');

  /// Handle Apple sign-in flow — same routing as Google, checking the
  /// `apple` identity provider instead.
  Future<GoogleSignInResult> handleAppleSignInFlow() =>
      _handleOAuthSignInFlow('apple');

  Future<GoogleSignInResult> _handleOAuthSignInFlow(String provider) async {
    final providerLabel = provider == 'apple' ? 'Apple' : 'Google';
    try {
      // Get the authenticated user (should be set after OAuth completes)
      final user = _supabase.auth.currentUser;
      if (user == null) {
        return GoogleSignInResultError(
          message: 'Please complete $providerLabel sign-in and try again.',
        );
      }

      // Step 3: Derive provider flags
      final email = user.email;
      if (email == null || email.isEmpty) {
        return GoogleSignInResultError(
          message: '$providerLabel account does not have an email address.',
        );
      }

      final phone = user.phone;
      final hasPhone = phone != null && phone.isNotEmpty;
      final phoneValue =
          phone ?? ''; // Extract non-null value for use in branches

      // Check if user signed in with this provider before
      final identities = user.identities;
      final hasGoogleProvider =
          (identities != null &&
              identities.isNotEmpty &&
              identities.any((identity) => identity.provider == provider)) ||
          (user.appMetadata['provider'] == provider);

      // Step 4: Query profile store by user_id (since profiles don't store email)
      final profile = await getUserProfile(fields: ['id', 'user_id']);
      final hasProfile = profile != null;

      if (hasProfile) {}

      // Step 5: Apply branching logic
      if (!hasProfile && !hasPhone) {
        // User A: New email, no phone - needs full onboarding flow
        return GoogleSignInResultGoToOnboarding(email: email);
      } else if (!hasProfile && hasPhone) {
        // User B: New email, has phone
        return GoogleSignInResultGoToPhoneOtp(phone: phoneValue, email: email);
      } else if (hasProfile && hasGoogleProvider) {
        // User C: Existing profile, already used Google
        return const GoogleSignInResultGoToHome();
      } else if (hasProfile && !hasGoogleProvider) {
        // User D: Existing profile, but not created via Google
        return GoogleSignInResultRequirePassword(email: email);
      } else {
        // Fallback: Should not reach here, but handle gracefully
        return const GoogleSignInResultError(
          message: 'Unable to determine sign-in path. Please contact support.',
        );
      }
    } catch (e, st) {
      Logger.error('$providerLabel sign-in failed', e, st);
      return GoogleSignInResultError(
        message: '$providerLabel sign-in failed',
        cause: e,
      );
    }
  }

  /// Get profile by email (helper for Google flow)
  /// Note: Profiles don't store email, so we need to check auth.users first
  Future<Map<String, dynamic>?> getProfileByEmail(String email) async {
    try {
      // Since profiles don't store email, we need to:
      // 1. Check if a user exists with this email in auth.users
      // 2. If yes, get their user_id and query profiles by user_id

      // For now, we'll use the current user if their email matches
      final user = _supabase.auth.currentUser;
      if (user != null && user.email?.toLowerCase() == email.toLowerCase()) {
        return await getUserProfile();
      }

      // If we need to query by email, we'd need an RPC function
      // For now, return null if not the current user
      return null;
    } catch (e) {
      return null;
    }
  }

  // =====================================================
  // USER STATUS METHODS
  // =====================================================

  /// Get current authenticated user
  User? getCurrentUser() {
    final user = _supabase.auth.currentUser;
    return user;
  }

  /// Check if user is authenticated
  bool isAuthenticated() {
    final authenticated = _supabase.auth.currentUser != null;
    return authenticated;
  }

  /// Get current user ID
  String? getCurrentUserId() {
    final userId = _supabase.auth.currentUser?.id;
    return userId;
  }

  /// Get current user email
  String? getCurrentUserEmail() {
    final email = _supabase.auth.currentUser?.email;
    return email;
  }

  // =====================================================
  // USER VALIDATION METHODS
  // =====================================================

  /// Check if a user exists by email in auth.users
  /// Uses a unified database function to query auth.users table
  Future<bool> checkUserExistsByEmail(String email) async {
    final normalizedEmail = _normalizeEmail(email);
    return _checkUserExistsByIdentifier(normalizedEmail);
  }

  /// Internal method to check if a user exists by email in auth.users
  /// Uses a database function that checks both email and phone columns
  Future<bool> _checkUserExistsByIdentifier(String identifier) async {
    try {
      // Call the unified database function to check auth.users
      final response = await _supabase.rpc(
        'check_user_exists_by_identifier',
        params: {'identifier': identifier},
      );

      final exists = response as bool;

      return exists;
    } catch (e) {
      // On error, return false to allow flow to continue to onboarding
      return false;
    }
  }

  // =====================================================
  // USER PROFILE METHODS
  // =====================================================

  /// Get user profile from database.
  /// For multi-profile users (player + organiser), returns the profile
  /// matching [personaType] if provided, otherwise the most recently updated
  /// active profile.
  Future<Map<String, dynamic>?> getUserProfile({
    List<String>? fields,
    String? personaType,
  }) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) {
        return null;
      }

      final selectFields = (fields == null || fields.isEmpty)
          ? '*'
          : fields.join(',');

      var query = _supabase
          .from(SupabaseConfig.usersTable)
          .select(selectFields)
          .eq('user_id', user.id)
          .eq('is_active', true);

      if (personaType != null) {
        query = query.eq('persona_type', personaType);
      }

      // Use .limit(1) instead of .maybeSingle() to avoid crashes when
      // a user has multiple active profiles (player + organiser).
      final response = await query
          .order('updated_at', ascending: false)
          .limit(1);

      if ((response as List).isEmpty) {
        return null;
      }

      return Map<String, dynamic>.from(response.first);
    } catch (e) {
      return null;
    }
  }

  static const bool _qaFailProfileLookup = bool.fromEnvironment(
    'QA_FAIL_PROFILE_LOOKUP',
  );

  /// KAN-602: the profile lookup with three honest outcomes. Unlike
  /// [getUserProfile], a failed check is never reported as "no profile":
  /// only a query that succeeded and returned no row is
  /// [ProfileLookupConfirmedNoProfile]. Any thrown error, timeout or lost
  /// connection (and a missing signed-in user, which cannot be checked) is
  /// [ProfileLookupCouldNotCheck].
  Future<ProfileLookupResult> lookupUserProfile({
    List<String>? fields,
    String? personaType,
  }) {
    return classifyProfileQuery(() async {
      // QA switch: `--dart-define=QA_FAIL_PROFILE_LOOKUP=true` makes the check
      // fail after sign-in succeeded, so the could-not-check path can be driven
      // in a running build without a network conditioner. Ignored in release.
      if (_qaFailProfileLookup && !kReleaseMode) {
        throw StateError('QA_FAIL_PROFILE_LOOKUP');
      }
      final user = _supabase.auth.currentUser;
      // No signed-in user: nothing to look up, and that is not an absence.
      if (user == null) throw StateError('no signed-in user');

      final selectFields = (fields == null || fields.isEmpty)
          ? '*'
          : fields.join(',');

      var query = _supabase
          .from(SupabaseConfig.usersTable)
          .select(selectFields)
          .eq('user_id', user.id)
          .eq('is_active', true);

      if (personaType != null) {
        query = query.eq('persona_type', personaType);
      }

      final response = await query
          .order('updated_at', ascending: false)
          .limit(1);
      return response as List<dynamic>;
    });
  }

  /// Turns a profile query into the three outcomes: rows -> found, a
  /// completed query with no rows -> confirmed no profile, any throw (socket,
  /// timeout, server) -> could not check.
  @visibleForTesting
  static Future<ProfileLookupResult> classifyProfileQuery(
    Future<List<dynamic>> Function() query,
  ) async {
    try {
      final rows = await query();
      if (rows.isEmpty) return const ProfileLookupConfirmedNoProfile();
      return ProfileLookupFound(Map<String, dynamic>.from(rows.first as Map));
    } catch (_) {
      return const ProfileLookupCouldNotCheck();
    }
  }

  /// Ensure a stub profile exists for the current authenticated user
  /// Creates a minimal profile with onboard=FALSE if none exists
  Future<void> ensureStubProfileForCurrentUser() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) {
        return;
      }

      // Check if profile already exists
      final existingProfile = await _supabase
          .from(SupabaseConfig.usersTable)
          .select('id, onboard')
          .eq('user_id', user.id)
          .maybeSingle();

      if (existingProfile != null) {
        return;
      }

      // Create stub profile with minimal data and onboard=FALSE
      final emailPart = user.email?.split('@').first;
      final displayName =
          user.userMetadata?['display_name'] as String? ??
          emailPart ??
          'Player';

      // Ensure display name meets minimum length requirement (2 chars)
      final safeDisplayName = displayName.length >= 2
          ? displayName.substring(
              0,
              displayName.length > 50 ? 50 : displayName.length,
            )
          : 'Player';

      final stubProfileData = {
        'user_id': user.id,
        'display_name': safeDisplayName,
        'username':
            '', // Empty string to satisfy NOT NULL constraint, will be updated during onboarding
        'profile_type':
            'personal', // ALWAYS personal for new profiles (structural type, not persona)
        'onboard': false, // Explicitly set to FALSE
        'is_active': true,
        'is_player':
            false, // Will be set to true during onboarding if persona is 'player'
        'skill_level': 1, // Default skill level
      };

      final insertedProfile = await _supabase
          .from(SupabaseConfig.usersTable)
          .insert(stubProfileData)
          .select('id')
          .single();

      await DefaultAvatarService(client: _supabase).ensureProfileAvatar(
        userId: user.id,
        profileId: insertedProfile['id'] as String,
      );
    } catch (e) {
      // Don't throw - this is called after auth, we don't want to break the flow
      // The profile will be created during onboarding completion if needed
    }
  }

  /// Complete onboarding by updating profile with all user data and setting onboard=TRUE
  /// Creates sport_profiles for ALL personas and persona-specific tables
  /// Tables: auth.users → profiles (persona_type) → sport_profiles → [player|organiser|host]
  /// Persona mapping: player→player table, organiser→organiser table, host→host table, socialiser→no table
  /// Resolves a country value (either a name like "United Arab Emirates" or
  /// already an ISO code like "AE") to the ref_countries ISO code.
  Future<String?> _resolveCountryCode(String? country) async {
    if (country == null || country.isEmpty) return null;
    // Already a 2-letter ISO code
    if (country.length == 2) return country.toUpperCase();
    try {
      final rows = await _supabase
          .from(SupabaseConfig.refCountriesTable)
          .select('code')
          .eq('name_en', country)
          .limit(1);
      if (rows.isNotEmpty) return rows.first['code'] as String?;
    } catch (_) {}
    return null;
  }

  Future<void> completeOnboarding({
    required String displayName,
    required String username,
    required int age,
    required String gender,
    required String intention,
    required String preferredSport, // UUID from sports.id
    List<String>? interests, // list of sport UUIDs
    String? country,
    String? city,
    String? password, // Required for email users, null for phone/Google users
  }) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      // Persona type is already mapped in intent_selection_screen:
      // compete → player, organise → organiser, host → host, socialise → socialiser
      // Database validates persona_type in triggers when inserting into persona tables
      final personaType = intention; // Already mapped to final values in UI

      // Map persona_type to profile_type (structural container type)
      // player → personal, organiser → business, host → venue, socialiser → personal
      final String profileType;
      switch (personaType) {
        case 'player':
          profileType = 'personal';
          break;
        case 'organiser':
          profileType = 'business';
          break;
        case 'host':
        case 'partner':
          profileType = 'venue';
          break;
        case 'socialiser':
          profileType = 'personal';
          break;
        default:
          profileType = 'personal'; // Fallback
      }

      // Update password if provided (for email users)
      if (password != null && password.isNotEmpty) {
        await _supabase.auth.updateUser(UserAttributes(password: password));
      }

      // Normalize country name → ISO code (e.g. "United Arab Emirates" → "AE")
      final countryCode = await _resolveCountryCode(country);

      // Update auth.users metadata with key profile fields
      final userMetadata = {
        'display_name': displayName,
        'preferred_sport': preferredSport, // UUID
        'primary_sport': preferredSport, // UUID
        if (username.isNotEmpty) 'username': username,
      };

      await _supabase.auth.updateUser(UserAttributes(data: userMetadata));

      // Check if profile exists (shouldn't exist since we removed stub creation)
      final existingProfile = await _supabase
          .from(SupabaseConfig.usersTable)
          .select('id, profile_type, persona_type, avatar_url')
          .eq('user_id', user.id)
          .maybeSingle();

      String profileId;
      if (existingProfile != null) {
        // Update existing profile (rare case - user went through onboarding twice)
        profileId = existingProfile['id'] as String;

        final updateData = {
          'display_name': displayName,
          'username': username,
          'age': age,
          'gender': gender.toLowerCase(),
          'profile_type':
              profileType, // Mapped from persona: player→personal, organiser→business, host→venue
          'persona_type':
              personaType, // User's chosen role: player, organiser, host, socialiser
          'intention':
              intention, // Original intention value (compete, organise, host, socialise)
          'preferred_sport': preferredSport, // UUID from sports.id
          'primary_sport': preferredSport, // UUID from sports.id
          'interests': interests, // list of sport UUIDs (uuid[])
          'country': countryCode, // ISO code e.g. "AE"
          'city': city, // User's detected city from IP
          'is_player':
              personaType == 'player', // Only true if persona is player
          'skill_level': 1, // Default beginner skill level
          'onboard': true, // Mark onboarding as complete
        };

        await _supabase
            .from(SupabaseConfig.usersTable)
            .update(updateData)
            .eq('user_id', user.id);

        await DefaultAvatarService(client: _supabase).ensureProfileAvatar(
          userId: user.id,
          profileId: profileId,
          currentAvatarUrl: existingProfile['avatar_url'] as String?,
        );
      } else {
        // Create new profile (fallback if stub wasn't created)

        final profileData = {
          'user_id': user.id,
          'display_name': displayName,
          'username': username,
          'age': age,
          'gender': gender.toLowerCase(),
          'profile_type':
              profileType, // Mapped from persona: player→personal, organiser→business, host→venue
          'persona_type':
              personaType, // User's chosen role: player, organiser, host, socialiser
          'intention':
              intention, // Original intention value (compete, organise, host, socialise)
          'preferred_sport': preferredSport, // UUID from sports.id
          'primary_sport': preferredSport, // UUID from sports.id
          'interests': interests, // list of sport UUIDs (uuid[])
          'country': countryCode, // ISO code e.g. "AE"
          'city': city, // User's detected city from IP
          'is_player':
              personaType == 'player', // Only true if persona is player
          'skill_level': 1, // Default beginner skill level
          'onboard': true,
          'is_active': true,
        };

        final insertedProfile = await _supabase
            .from(SupabaseConfig.usersTable)
            .insert(profileData)
            .select('id')
            .single();

        profileId = insertedProfile['id'] as String;

        await DefaultAvatarService(
          client: _supabase,
        ).ensureProfileAvatar(userId: user.id, profileId: profileId);
      }

      // 1️⃣ Get sport record from sports table using UUID (preferredSport is already a UUID)
      final sportRecord = await _supabase
          .from(SupabaseConfig.sportsTable)
          .select('id, sport_key')
          .eq('id', preferredSport)
          .maybeSingle();

      if (sportRecord == null) {
        throw Exception(
          'Sport with ID "$preferredSport" not found in sports table. Please ensure the sport exists.',
        );
      }

      final sportId = sportRecord['id'] as String;
      final sportKey = sportRecord['sport_key'] as String;

      // 2️⃣ Create sport_profiles for ALL personas (player, organiser, host, socialiser)
      try {
        final sportProfileData = {
          'profile_id': profileId,
          'sport': sportKey, // text sport_key for legacy column
          'sport_id': sportId, // UUID
          'skill_level': 1, // Beginner level
        };

        // Check if sport_profile already exists
        final existingSportProfile = await _supabase
            .from(SupabaseConfig.sportProfilesTable)
            .select('profile_id')
            .eq('profile_id', profileId)
            .eq('sport_id', sportId)
            .maybeSingle();

        if (existingSportProfile == null) {
          await _supabase
              .from(SupabaseConfig.sportProfilesTable)
              .insert(sportProfileData);
        }
      } catch (e) {
        // Log but don't fail - sport profile is important but not critical
        debugPrint('Warning: Failed to create sport_profile: $e');
      }

      // 3️⃣ Create persona-specific profile based on persona_type
      if (personaType == 'player') {
        // Create player table for players
        try {
          final playerProfileData = {
            'profile_id': profileId,
            // DB will use defaults for: player_level (1), player_xp_total (0),
            // total_games_played (0), is_suspended (false), etc.
          };

          // Check if player_profile already exists
          final existingPlayerProfile = await _supabase
              .from(SupabaseConfig.playerTable)
              .select('id')
              .eq('profile_id', profileId)
              .maybeSingle();

          if (existingPlayerProfile == null) {
            await _supabase
                .from(SupabaseConfig.playerTable)
                .insert(playerProfileData);
          }
        } catch (e) {
          // Log but don't fail completely
          debugPrint('Warning: Failed to create player record: $e');
        }
      } else if (personaType == 'organiser') {
        // Create organiser table for organisers
        try {
          final organiserProfileData = {
            'profile_id': profileId,
            'sport': sportKey, // text sport_key for organiser table
            // DB will use defaults for: organiser_level (1), commission_type ('percent'),
            // commission_value (0), is_verified (false), is_active (true)
          };

          // Check if organiser_profile already exists
          final existingOrganiserProfile = await _supabase
              .from(SupabaseConfig.organiserTable)
              .select('id')
              .eq('profile_id', profileId)
              .eq('sport', sportKey)
              .maybeSingle();

          if (existingOrganiserProfile == null) {
            await _supabase
                .from(SupabaseConfig.organiserTable)
                .insert(organiserProfileData);
          }
        } catch (e) {
          // Log but don't fail completely
          debugPrint('Warning: Failed to create organiser record: $e');
        }
      } else if (personaType == 'host' || personaType == 'partner') {
        // Create host_profiles table for hosts
        try {
          final hostProfileData = {
            'profile_id': profileId,
            // DB will use defaults for: host_level (1), host_status ('pending'),
            // venues_managed (0), total_bookings (0), is_suspended (false), etc.
          };

          // Check if host_profile already exists
          final existingHostProfile = await _supabase
              .from(SupabaseConfig.hostTable)
              .select('id')
              .eq('profile_id', profileId)
              .maybeSingle();

          if (existingHostProfile == null) {
            await _supabase
                .from(SupabaseConfig.hostTable)
                .insert(hostProfileData);
          }
        } catch (e) {
          // Log but don't fail completely
          debugPrint('Warning: Failed to create host record: $e');
        }
      }
      // Note: 'socialiser' persona type does NOT create a persona-specific table
      // They only get: auth.users + profiles + sport_profiles

      // 4️⃣ Assign default tier (membership level)
      try {
        // Get the default tier from tiers table (uses 'code' as identifier)
        final defaultTier = await _supabase
            .from(SupabaseConfig.tiersTable)
            .select('code')
            .eq('is_default', true)
            .maybeSingle();

        if (defaultTier != null) {
          final tierCode = defaultTier['code'] as String;

          // Check if tier assignment already exists
          final existingTierAssignment = await _supabase
              .from(SupabaseConfig.profileTiersTable)
              .select('profile_id')
              .eq('profile_id', profileId)
              .maybeSingle();

          if (existingTierAssignment == null) {
            // Assign default tier to profile
            await _supabase.from(SupabaseConfig.profileTiersTable).insert({
              'profile_id': profileId,
              'tier_code':
                  tierCode, // Using tier_code since tiers table uses 'code' as PK
              'is_active': true,
            });
          }
        } else {
          debugPrint('Warning: No default tier found in tiers table');
        }
      } catch (e) {
        // Log but don't fail - tier assignment is important but not critical for onboarding
        debugPrint('Warning: Failed to assign default tier: $e');
      }
    } catch (e) {
      throw Exception('Failed to complete onboarding: ${e.toString()}');
    }
  }

  /// Create the profile, persona-extension row, and (for players) the
  /// sport_profiles row in one transaction via `rpc_onboard_profile`
  /// (T-037/KAN-48) — plus the avatar, which is a separate storage call
  /// outside that transaction. Returns the profileId.
  Future<String> createProfileStep({
    required String displayName,
    required String username,
    required int age,
    String? gender,
    required String intention,
    required String preferredSport,
    List<String>? interests,
    String? country,
    String? city,
    String? password,
  }) async {
    final user = _supabase.auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    final personaType = intention;

    if (password != null && password.isNotEmpty) {
      await _supabase.auth.updateUser(UserAttributes(password: password));
    }

    await _supabase.auth.updateUser(
      UserAttributes(
        data: {
          'display_name': displayName,
          if (username.isNotEmpty) 'username': username,
        },
      ),
    );

    // Normalize country name → ISO code (e.g. "United Arab Emirates" → "AE")
    // The profiles.country FK targets ref_countries.code, not name_en.
    final countryCode = await _resolveCountryCode(country);

    // Use SECURITY DEFINER RPC to avoid PostgREST citext type-inference issues
    // and bypass legacy-field triggers (profile_type / is_player / intention)
    final profileId =
        await _supabase.rpc(
              SupabaseConfig.rpcOnboardProfileFn,
              params: {
                'p_user_id': user.id,
                'p_display_name': displayName,
                'p_username': username,
                'p_age': age,
                'p_gender': gender,
                'p_persona_type': personaType,
                if (preferredSport.isNotEmpty)
                  'p_preferred_sport': preferredSport,
                if (interests != null && interests.isNotEmpty)
                  'p_interests': interests,
                if (countryCode != null) 'p_country': countryCode,
                if (city != null) 'p_city': city,
              },
            )
            as String;
    // KAN-1105: the router may still remember "no profile" for this user.
    ProfileExistenceCache.instance.markHasProfile(user.id);

    await DefaultAvatarService(
      client: _supabase,
    ).ensureProfileAvatar(userId: user.id, profileId: profileId);

    return profileId;
  }

  /// KAN-650: creates the account's profile through the unified RPC. Returns
  /// the server's profile id or a typed refusal. It does not set `onboard`,
  /// call the legacy onboarding RPC or insert extension/tier rows; a retry
  /// passes the same [input], so the intention key is unchanged.
  Future<Result<String, UnifiedOnboardingFailure>> onboardUnifiedProfile(
    UnifiedOnboardingInput input,
  ) async {
    final userId = _supabase.auth.currentUser?.id;
    final result = await UnifiedOnboardingClient(
      _supabase,
      resolveCountryCode: _resolveCountryCode,
    ).onboard(input);
    // KAN-1105: the router may still remember "no profile" for this user.
    if (result.isSuccess && userId != null) {
      ProfileExistenceCache.instance.markHasProfile(userId);
    }
    return result;
  }

  /// KAN-648: the auth-metadata half of onboarding, run before the unified
  /// RPC exactly as the legacy path runs it. Throws if the user is signed out.
  Future<void> syncOnboardingAuthMetadata({
    required String displayName,
    required String username,
  }) async {
    if (_supabase.auth.currentUser == null) {
      throw Exception('User not authenticated');
    }
    await _supabase.auth.updateUser(
      UserAttributes(
        data: {
          'display_name': displayName,
          if (username.isNotEmpty) 'username': username,
        },
      ),
    );
  }

  /// KAN-648: the avatar step for a profile the unified RPC returned. It is
  /// idempotent, so a retry with the same [profileId] is safe.
  Future<void> ensureOnboardingAvatar(String profileId) async {
    final user = _supabase.auth.currentUser;
    if (user == null) throw Exception('User not authenticated');
    await DefaultAvatarService(
      client: _supabase,
    ).ensureProfileAvatar(userId: user.id, profileId: profileId);
  }

  /// Check if username already exists — uses RPC to avoid btrim(uuid) when
  /// PostgREST infers uuid type for UUID-formatted strings against citext column.
  Future<bool> checkUsernameExists(String username) async {
    try {
      final response = await _supabase.rpc(
        'rpc_username_availability',
        params: {'p_username': username.trim()},
      );
      final row = (response is List)
          ? (response.isNotEmpty
                ? response.first as Map<String, dynamic>
                : null)
          : response as Map<String, dynamic>?;
      if (row == null) return false;
      return !(row['available'] as bool? ?? true);
    } catch (e) {
      return false;
    }
  }

  /// Batch fetch profiles by IDs with field selection
  Future<List<Map<String, dynamic>>> getProfilesByIds(
    List<String> userIds, {
    List<String>? fields,
  }) async {
    if (userIds.isEmpty) return [];
    final selectFields = (fields == null || fields.isEmpty)
        ? '*'
        : fields.join(',');
    try {
      final rows = await _supabase
          .from(SupabaseConfig.usersTable)
          .select(selectFields)
          .inFilter('user_id', userIds);
      return (rows as List).cast<Map<String, dynamic>>();
    } catch (e) {
      return [];
    }
  }

  /// Update user profile
  Future<Map<String, dynamic>> updateUserProfile({
    String? displayName,
    String? username,
    String? bio,
    String? avatarUrl,
    String? profileId,
    String? phone,
    DateTime? dateOfBirth,
    int? age,
    String? gender,
    String? nationality,
    String? skillLevel,
    List<String>? sports,
    String? interests,
    String? intent,
    String? location,
    String? timezone,
    String? language,
  }) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      bool isMissingUpdateProfileRpc(Object error) {
        if (error is! PostgrestException) {
          final message = error.toString().toLowerCase();
          return message.contains('pgrst202') &&
              message.contains('update_user_profile');
        }

        final message = error.message.toLowerCase();
        return error.code == 'PGRST202' ||
            (message.contains('could not find the function') &&
                message.contains('update_user_profile'));
      }

      final hasNonAvatarChanges =
          displayName != null ||
          username != null ||
          bio != null ||
          phone != null ||
          dateOfBirth != null ||
          age != null ||
          gender != null ||
          nationality != null ||
          skillLevel != null ||
          sports != null ||
          interests != null ||
          intent != null ||
          location != null ||
          timezone != null ||
          language != null;

      if (!hasNonAvatarChanges && avatarUrl != null) {
        final trimmed = avatarUrl.trim();
        var avatarQuery = _supabase
            .from(SupabaseConfig.usersTable)
            .update({
              'avatar_url': trimmed.isEmpty ? null : trimmed,
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('user_id', user.id);
        if (profileId != null) {
          avatarQuery = avatarQuery.eq('id', profileId);
        }
        await avatarQuery;

        return await _fetchSingleProfileRow(
          userId: user.id,
          profileId: profileId,
        );
      }

      if (!_isUpdateUserProfileRpcUnavailable) {
        try {
          final response = await _supabase.rpc(
            'update_user_profile',
            params: {
              'user_display_name': displayName,
              'user_username': username,
              'user_bio': bio,
              'user_phone': phone,
              'user_date_of_birth': dateOfBirth?.toIso8601String(),
              'user_age': age,
              'user_gender': gender,
              'user_nationality': nationality,
              'user_skill_level': skillLevel,
              'user_sports': sports,
              'user_interests': interests,
              'user_intent': intent,
              'user_location': location,
              'user_timezone': timezone,
              'user_language': language,
            },
          );

          if (avatarUrl != null) {
            final trimmed = avatarUrl.trim();
            var avatarQuery = _supabase
                .from(SupabaseConfig.usersTable)
                .update({
                  'avatar_url': trimmed.isEmpty ? null : trimmed,
                  'updated_at': DateTime.now().toIso8601String(),
                })
                .eq('user_id', user.id);
            if (profileId != null) {
              avatarQuery = avatarQuery.eq('id', profileId);
            }
            await avatarQuery;
          }

          return response;
        } catch (e) {
          if (!isMissingUpdateProfileRpc(e)) {
            rethrow;
          }

          _isUpdateUserProfileRpcUnavailable = true;
        }
      }

      final Map<String, dynamic> updates = {
        'updated_at': DateTime.now().toIso8601String(),
      };

      if (displayName != null) {
        final trimmedName = displayName.trim();
        if (trimmedName.isEmpty) {
          throw Exception(
            'Display name cannot be empty - database constraint will fail',
          );
        }
        if (trimmedName.length < 2) {
          throw Exception('Display name must be at least 2 characters long');
        }
        if (trimmedName.length > 50) {
          throw Exception('Display name must be 50 characters or less');
        }
        updates['display_name'] = trimmedName;
      }

      if (bio != null) {
        updates['bio'] = bio.trim().isEmpty ? null : bio.trim();
      }
      if (avatarUrl != null) {
        updates['avatar_url'] = avatarUrl.trim().isEmpty
            ? null
            : avatarUrl.trim();
      }
      if (phone != null) {
        updates['phone'] = phone.trim().isEmpty ? null : phone.trim();
      }
      if (age != null) updates['age'] = age;
      if (gender != null && gender.trim().isNotEmpty) {
        updates['gender'] = gender.trim();
      }
      if (skillLevel != null) {
        updates['skill_level'] = skillLevel.trim().isEmpty
            ? null
            : skillLevel.trim();
      }
      if (sports != null) updates['sports'] = sports;
      if (interests != null) {
        updates['interests'] = interests.trim().isEmpty
            ? null
            : interests.trim();
      }
      if (intent != null && intent.trim().isNotEmpty) {
        updates['intent'] = intent.trim();
      }
      if (timezone != null) {
        updates['timezone'] = timezone.trim().isEmpty ? null : timezone.trim();
      }
      if (language != null) {
        updates['language'] = language.trim().isEmpty ? null : language.trim();
      }

      if (updates.length <= 1) {
        return await _fetchSingleProfileRow(
          userId: user.id,
          profileId: profileId,
        );
      }

      try {
        var updateQuery = _supabase
            .from(SupabaseConfig.usersTable)
            .update(updates)
            .eq('user_id', user.id);
        if (profileId != null) {
          updateQuery = updateQuery.eq('id', profileId);
        }
        await updateQuery;

        return await _fetchSingleProfileRow(
          userId: user.id,
          profileId: profileId,
        );
      } on PostgrestException catch (e2) {
        final isMissingColumn =
            e2.code == '42703' ||
            e2.message.toLowerCase().contains('column') &&
                e2.message.toLowerCase().contains('does not exist');
        if (!isMissingColumn) rethrow;

        final Map<String, dynamic> altUpdates = {};
        if (updates.containsKey('name')) {
          altUpdates['full_name'] = updates['name'];
        }
        if (updates.containsKey('sports')) {
          altUpdates['preferred_sports'] = updates['sports'];
        }
        if (updates.containsKey('age')) altUpdates['age'] = updates['age'];
        if (updates.containsKey('gender')) {
          altUpdates['gender'] = updates['gender'];
        }
        if (updates.containsKey('intent')) {
          altUpdates['intent'] = updates['intent'];
        }
        if (updates.containsKey('avatar_url')) {
          altUpdates['avatar_url'] = updates['avatar_url'];
        }

        try {
          final lower = e2.message.toLowerCase();
          final startIdx = lower.indexOf('column ');
          final endIdx = lower.indexOf(' does not exist');
          if (startIdx != -1 && endIdx != -1 && endIdx > startIdx + 7) {
            final rawCol = e2.message.substring(startIdx + 7, endIdx).trim();
            final missingCol = rawCol
                .replaceAll('u.', '')
                .replaceAll('public.', '')
                .replaceAll('profiles.', '')
                .trim();
            altUpdates.remove(missingCol);
            if (missingCol == 'name') altUpdates.remove('name');
            if (missingCol == 'sports') altUpdates.remove('sports');
          }
        } catch (_) {
          /* ignore parsing issues */
        }

        if (altUpdates.isEmpty) rethrow;

        var altUpdateQuery = _supabase
            .from(SupabaseConfig.usersTable)
            .update(altUpdates)
            .eq('user_id', user.id);
        if (profileId != null) {
          altUpdateQuery = altUpdateQuery.eq('id', profileId);
        }
        await altUpdateQuery;

        return await _fetchSingleProfileRow(
          userId: user.id,
          profileId: profileId,
        );
      }
    } catch (e) {
      throw Exception('Profile update failed: $e');
    }
  }

  Future<Map<String, dynamic>> _fetchSingleProfileRow({
    required String userId,
    String? profileId,
  }) async {
    if (profileId != null) {
      final row = await _supabase
          .from(SupabaseConfig.usersTable)
          .select()
          .eq('user_id', userId)
          .eq('id', profileId)
          .maybeSingle();
      if (row != null) {
        return row;
      }
    }

    final rows = await _supabase
        .from(SupabaseConfig.usersTable)
        .select()
        .eq('user_id', userId)
        .order('updated_at', ascending: false)
        .limit(1);

    if (rows.isEmpty) {
      throw Exception('No profile found for user');
    }

    return rows.first;
  }

  // =====================================================
  // SESSION MANAGEMENT
  // =====================================================

  /// Get current session
  Session? getCurrentSession() {
    final session = _supabase.auth.currentSession;
    return session;
  }

  /// Check if session is expired
  bool isSessionExpired() {
    final session = _supabase.auth.currentSession;
    if (session == null) return true;

    final now = DateTime.now();
    final expiresAt = DateTime.fromMillisecondsSinceEpoch(
      (session.expiresAt ?? 0) * 1000,
    );
    final expired = now.isAfter(expiresAt);

    return expired;
  }

  /// Refresh session
  Future<AuthResponse?> refreshSession() async {
    try {
      final response = await _supabase.auth.refreshSession();

      return response;
    } catch (e) {
      return null;
    }
  }
}

/// KAN-602: the outcome of [AuthService.lookupUserProfile].
sealed class ProfileLookupResult {
  const ProfileLookupResult();
}

/// The profile row exists.
class ProfileLookupFound extends ProfileLookupResult {
  const ProfileLookupFound(this.profile);
  final Map<String, dynamic> profile;
}

/// The query succeeded and there is no profile: a genuinely new user.
class ProfileLookupConfirmedNoProfile extends ProfileLookupResult {
  const ProfileLookupConfirmedNoProfile();
}

/// The lookup failed (offline, timeout, server error). Says nothing about
/// whether a profile exists, so it must never route to onboarding.
class ProfileLookupCouldNotCheck extends ProfileLookupResult {
  const ProfileLookupCouldNotCheck();
}
