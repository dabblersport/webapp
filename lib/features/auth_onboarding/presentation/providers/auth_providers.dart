import 'dart:async';

import 'package:dabbler_design_system/dabbler_design_system.dart'
    show DabblerMotion;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as supa;
import '../controllers/auth_controller.dart';
import '../controllers/register_controller.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/get_current_user_usecase.dart';
import 'package:dabbler/data/models/authentication/user.dart';
import 'package:dabbler/data/models/authentication/auth_session.dart';
import 'package:dabbler/core/services/auth_service.dart';
import 'package:dabbler/core/auth/session_cleanup.dart';
import 'package:dabbler/core/services/analytics/analytics_service.dart';

// Use the working AuthService instead of unimplemented repository
final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService();
});

// Router refresh notifier - notifies router when auth state changes
class RouterRefreshNotifier extends ChangeNotifier {
  static final _instance = RouterRefreshNotifier._internal();
  factory RouterRefreshNotifier() => _instance;
  RouterRefreshNotifier._internal();

  bool _needsPostLoginWelcome = false;

  bool get needsPostLoginWelcome => _needsPostLoginWelcome;

  /// KAN-602: while a sign-in screen is checking (or failed to check) the
  /// user's profile, the router must not move the user on: it would otherwise
  /// send them to Welcome / Home on the sign-in event alone, before we know
  /// whether the profile exists.
  bool _holdForProfileCheck = false;

  bool get holdForProfileCheck => _holdForProfileCheck;

  void holdForProfile() => _holdForProfileCheck = true;

  void releaseProfileHold() => _holdForProfileCheck = false;

  void requirePostLoginWelcome() {
    _needsPostLoginWelcome = true;
    notifyListeners();
  }

  /// KAN-1105: the words of a sign-up that just finished (persona, name, sport,
  /// intention), for [_signUpUserId]. A redirect to Welcome drops the route's
  /// extra, so the route reads these when it carries none. Only a finished
  /// sign-up sets them, so without them Welcome greets a returning user.
  Map<String, Object?>? _signUpWelcome;
  String? _signUpUserId;

  void rememberSignUpWelcome(String? userId, Map<String, Object?> data) {
    _signUpUserId = userId;
    _signUpWelcome = data;
  }

  Map<String, Object?>? signUpWelcomeFor(String? userId) =>
      _signUpUserId == userId ? _signUpWelcome : null;

  /// [notify] false: the caller navigates itself right after (Welcome ->
  /// Continue), so the router must not re-run the welcome redirect (-> Home)
  /// in between and undo the destination.
  void clearPostLoginWelcome({bool notify = true}) {
    _signUpWelcome = null;
    _signUpUserId = null;
    if (!_needsPostLoginWelcome) return;
    _needsPostLoginWelcome = false;
    if (notify) notifyListeners();
  }

  void notifyAuthStateChanged() {
    notifyListeners();
  }

  /// Deep link (e.g. `/sports/games/{id}`) captured while the user was logged
  /// out. The router replays it once the user lands on home after
  /// login/signup + onboarding. No notifyListeners —
  /// it's only consulted inside the redirect handler.
  String? _pendingDeepLink;
  DateTime? _pendingDeepLinkAt;

  /// How long a stashed shared link survives a cancelled or abandoned login (KAN-597). After this it is dropped, so a
  /// link tapped hours ago cannot hijack an unrelated later login.
  static const int pendingDeepLinkTtlMinutes = 30;
  static const Duration pendingDeepLinkTtl = Duration(
    minutes: pendingDeepLinkTtlMinutes,
  );

  /// Injectable clock for tests.
  DateTime Function() clock = DateTime.now;

  bool get _pendingExpired =>
      _pendingDeepLinkAt != null &&
      clock().difference(_pendingDeepLinkAt!) > pendingDeepLinkTtl;

  String? get pendingDeepLink {
    if (_pendingDeepLink != null && _pendingExpired) {
      _pendingDeepLink = null;
      _pendingDeepLinkAt = null;
    }
    return _pendingDeepLink;
  }

  bool get hasPendingDeepLink => pendingDeepLink != null;

  void setPendingDeepLink(String location) {
    _pendingDeepLink = location;
    _pendingDeepLinkAt = clock();
  }

  String? consumePendingDeepLink() {
    final link = pendingDeepLink;
    _pendingDeepLink = null;
    _pendingDeepLinkAt = null;
    return link;
  }
}

// Global instance for easier access
final routerRefreshNotifier = RouterRefreshNotifier();

final routerRefreshProvider = Provider<RouterRefreshNotifier>((ref) {
  return routerRefreshNotifier;
});

// Simple auth state provider that works with AuthService
final simpleAuthProvider =
    StateNotifierProvider<SimpleAuthNotifier, SimpleAuthState>((ref) {
      return SimpleAuthNotifier(ref, ref.read(authServiceProvider));
    });

// Simple auth state
class SimpleAuthState {
  final bool isAuthenticated;
  final bool isLoading;
  final bool isGuest;

  /// The caught error, never shown as it is.
  final Object? error;

  const SimpleAuthState({
    this.isAuthenticated = false,
    this.isLoading = false,
    this.isGuest = false,
    this.error,
  });

  SimpleAuthState copyWith({
    bool? isAuthenticated,
    bool? isLoading,
    bool? isGuest,
    Object? error,
  }) {
    return SimpleAuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isLoading: isLoading ?? this.isLoading,
      isGuest: isGuest ?? this.isGuest,
      error: error ?? this.error,
    );
  }
}

// Simple auth notifier that works with AuthService
class SimpleAuthNotifier extends StateNotifier<SimpleAuthState> {
  final Ref _ref;
  final AuthService _authService;
  StreamSubscription<supa.AuthState>? _authSubscription;
  bool _isCheckingAuth = false;

  SimpleAuthNotifier(this._ref, this._authService)
    : super(const SimpleAuthState()) {
    _setupAuthListener();
    Future.microtask(() async {
      await _checkAuthState();
    });
  }

  Future<void> _checkAuthState() async {
    if (_isCheckingAuth) {
      return;
    }
    _isCheckingAuth = true;
    state = state.copyWith(isLoading: true, error: null);

    try {
      final isAuthenticated = _authService.isAuthenticated();

      // Also check if we have a current user for additional verification
      final currentUser = _authService.getCurrentUser();

      // Double check - if we have a user but isAuthenticated is false, something's wrong
      final finalAuthState = isAuthenticated && currentUser != null;

      final previousState = state.isAuthenticated;
      state = state.copyWith(
        isAuthenticated: finalAuthState,
        isLoading: false,
        isGuest: false, // Clear guest mode when checking auth
        error: null,
      );

      // Only notify router if auth state actually changed
      if (previousState != finalAuthState) {
        routerRefreshNotifier.notifyAuthStateChanged();
      } else {}
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        isAuthenticated: false,
        error: e,
      );
    }
    _isCheckingAuth = false;
  }

  void _setupAuthListener() {
    _authSubscription?.cancel();
    _authSubscription = supa.Supabase.instance.client.auth.onAuthStateChange.listen((
      data,
    ) async {
      final event = data.event;

      // Show welcome after each explicit login.
      // Do NOT trigger this on initialSession to avoid showing welcome on app restart.
      if (event == supa.AuthChangeEvent.signedIn) {
        // Clear any cached data from a previous account so a new user's
        // session never shows the previous user's profile/settings.
        resetUserScopedProviders(_ref);
        routerRefreshNotifier.requirePostLoginWelcome();
        final userId = data.session?.user.id;
        if (userId != null) {
          AnalyticsService.setUser(userId);
        }
        AnalyticsService.trackEvent('session_started');
      }

      if (event == supa.AuthChangeEvent.signedOut) {
        final wasAuthenticated = state.isAuthenticated;
        state = const SimpleAuthState();
        // Wipe all user-scoped provider caches on logout.
        resetUserScopedProviders(_ref);
        routerRefreshNotifier.clearPostLoginWelcome();
        AnalyticsService.reset();
        if (wasAuthenticated) {
          routerRefreshNotifier.notifyAuthStateChanged();
        }
        return;
      }

      // For signedIn/tokenRefreshed/userUpdated/initialSession ensure state reflects persisted session
      await _checkAuthState();

      // If the restored session is missing (e.g. app resumed) try a refresh once
      if (!state.isAuthenticated &&
          event == supa.AuthChangeEvent.initialSession) {
        await _authService.refreshSession();
        await _checkAuthState();
      }
    });
  }

  // Initialize auth state when needed
  Future<void> initialize() async {
    await _checkAuthState();
  }

  // Set guest mode
  Future<void> setGuestMode() async {
    state = state.copyWith(
      isAuthenticated: false,
      isGuest: true,
      isLoading: false,
      error: null,
    );

    // Notify router of auth state change
    RouterRefreshNotifier().notifyAuthStateChanged();
  }

  // Sign in as guest
  Future<void> signInAsGuest() async {
    try {
      // Set guest mode without authentication
      await setGuestMode();
    } catch (e) {
      state = state.copyWith(error: e);
    }
  }

  Future<void> signOut() async {
    try {
      await _authService.signOut();
      state = const SimpleAuthState();

      // Notify router of auth state change
      routerRefreshNotifier.notifyAuthStateChanged();
    } catch (e) {
      state = state.copyWith(error: e);
    }
  }

  Future<void> refreshAuthState() async {
    await _checkAuthState();
  }

  // Handle successful login - force a state refresh
  Future<void> handleSuccessfulLogin() async {
    // Add a small delay to ensure Supabase session is fully established
    await Future.delayed(DabblerMotion.delayFrame);

    await _checkAuthState();

    // If still not authenticated after the check, there might be a session issue
    if (!state.isAuthenticated) {
      await Future.delayed(DabblerMotion.delayRetry);
      await _checkAuthState();

      // Final check - if still not authenticated, something is seriously wrong
      if (!state.isAuthenticated) {}
    } else {}
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}

// Repository providers - keeping for compatibility but using working implementation
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  throw UnimplementedError('AuthRepository not implemented');
});

// Use case providers
final getCurrentUserUseCaseProvider = Provider<GetCurrentUserUseCase>((ref) {
  final repository = ref.read(authRepositoryProvider);
  return GetCurrentUserUseCase(repository);
});

// Controller providers
final authControllerProvider = StateNotifierProvider<AuthController, AuthState>(
  (ref) {
    final getCurrentUser = ref.read(getCurrentUserUseCaseProvider);
    return AuthController(getCurrentUser: getCurrentUser);
  },
);

final registerControllerProvider =
    StateNotifierProvider<RegisterController, RegisterFormState>((ref) {
      throw UnimplementedError('RegisterUseCase not implemented');
      // return RegisterController(registerUseCase);
    });

// Convenience providers - now using the working simple auth provider
final isAuthenticatedProvider = Provider<bool>((ref) {
  final authState = ref.watch(simpleAuthProvider);
  return authState.isAuthenticated;
});

final isGuestProvider = Provider<bool>((ref) {
  final authState = ref.watch(simpleAuthProvider);
  return authState.isGuest;
});

final guestSignInProvider = Provider<Future<void> Function()>((ref) {
  final authNotifier = ref.read(simpleAuthProvider.notifier);
  return () => authNotifier.signInAsGuest();
});

final currentUserProvider = Provider<User?>((ref) {
  // For now, return null since we're using simple auth
  return null;
});

final authSessionProvider = Provider<AuthSession?>((ref) {
  // For now, return null since we're using simple auth
  return null;
});

final authLoadingProvider = Provider<bool>((ref) {
  final authState = ref.watch(simpleAuthProvider);
  return authState.isLoading;
});

final authErrorProvider = Provider<Object?>((ref) {
  final authState = ref.watch(simpleAuthProvider);
  return authState.error;
});
