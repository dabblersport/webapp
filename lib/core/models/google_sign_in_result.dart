import 'package:dabbler/core/errors/error_text.dart';

/// Result of Google sign-in flow, indicating which path the user should take
sealed class GoogleSignInResult {
  const GoogleSignInResult();
}

/// New Google user with email only - needs full onboarding flow
class GoogleSignInResultGoToOnboarding extends GoogleSignInResult {
  final String email;

  const GoogleSignInResultGoToOnboarding({required this.email});
}

/// New Google user with email only - needs username onboarding (deprecated - use GoToOnboarding)
class GoogleSignInResultGoToSetUsername extends GoogleSignInResult {
  final String email;
  final String suggestedUsername;

  const GoogleSignInResultGoToSetUsername({
    required this.email,
    required this.suggestedUsername,
  });
}

/// New Google user with email + phone - needs phone OTP verification
class GoogleSignInResultGoToPhoneOtp extends GoogleSignInResult {
  final String phone;
  final String email;

  const GoogleSignInResultGoToPhoneOtp({
    required this.phone,
    required this.email,
  });
}

/// Existing user who previously logged in with Google - direct login
class GoogleSignInResultGoToHome extends GoogleSignInResult {
  const GoogleSignInResultGoToHome();
}

/// Existing user with non-Google account - requires password
class GoogleSignInResultRequirePassword extends GoogleSignInResult {
  final String email;

  const GoogleSignInResultRequirePassword({required this.email});
}

/// Error occurred during Google sign-in flow
class GoogleSignInResultError extends GoogleSignInResult {
  final String message;

  /// What was caught, when an exception ended the flow. [message] is then only
  /// for the log.
  final Object? cause;

  const GoogleSignInResultError({required this.message, this.cause});

  /// What the screen gives `errorText`: the caught error, or the app's own
  /// sentence when nothing was thrown.
  Object get error => cause ?? UserFacingException(message);
}
