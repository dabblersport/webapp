import 'package:dabbler/core/models/google_sign_in_failure.dart';
import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/l10n/app_localizations.dart';

/// Turns a caught error into words a person can read. Every screen, toast,
/// dialog, banner and form field that reports a failure goes through here (or
/// through a feature's own code-to-copy map), so exception text, addresses,
/// table names and error codes never reach the screen.
///
/// `test/core/errors/raw_error_guard_test.dart` fails when a caught error is
/// put into user-facing text any other way.

/// Words the app itself wrote for the user, thrown through a `catch` that
/// would otherwise have to treat every error as unreadable.
class UserFacingException implements Exception {
  const UserFacingException(this.message);

  /// Localized, ready to show.
  final String message;

  @override
  String toString() => message;
}

/// What a dropped, refused, missing or too slow connection looks like once a
/// lower layer has turned the original exception into text.
const List<String> _connectionMarks = <String>[
  'socketexception',
  'clientexception',
  'timeoutexception',
  'handshakeexception',
  'authretryablefetch',
  'connection reset',
  'connection refused',
  'connection closed',
  'connection abort',
  'connection failed',
  'connection timed out',
  'request timed out',
  'failed host lookup',
  'network is unreachable',
  'network request failed',
  'no network connection',
  'typeerror: failed to fetch',
  'xmlhttprequest error',
];

/// The device could not reach the server, or the server took too long. Reads
/// types first; text only for errors a lower layer already flattened.
bool isConnectionError(Object? error) {
  if (error == null) return false;
  if (error is Failure) {
    if (error.isNetwork || error.isTimeout) return true;
    final cause = error.cause;
    if (cause != null && !identical(cause, error)) {
      return isConnectionError(cause);
    }
    return _hasConnectionMark(error.message);
  }
  if (error is UserFacingException) return false;
  if (error is GoogleSignInFailure) return error.isNetwork;
  final code = classifyError(error);
  if (code == FailureCode.noInternet || code == FailureCode.timeout) {
    return true;
  }
  return _hasConnectionMark(error.toString());
}

bool _hasConnectionMark(String text) {
  final lower = text.toLowerCase().trim();
  return lower == 'failed to fetch' || _connectionMarks.any(lower.contains);
}

/// The message for [error]: the connection message for a connection problem,
/// the app's own words when the error carries them, else [fallback] (the
/// screen's short message), else the general one.
String errorText(AppLocalizations l10n, Object? error, {String? fallback}) =>
    errorDetail(l10n, error) ?? fallback ?? l10n.error_generic;

/// The line under a title that already says what failed ("Couldn't load
/// posts"): the connection message or the app's own words, else null.
String? errorDetail(AppLocalizations l10n, Object? error) {
  if (isConnectionError(error)) return l10n.error_connection;
  return _ownWords(error);
}

/// [errorText] for changing an email or a password and for the reset email:
/// keeps the refusals the user can act on, in the app's words.
String authErrorText(AppLocalizations l10n, Object error, {String? fallback}) {
  if (!isConnectionError(error) && error is! UserFacingException) {
    final lower = error.toString().toLowerCase();
    if (lower.contains('rate_limit') ||
        lower.contains('rate limit') ||
        lower.contains('too many') ||
        lower.contains('security purposes')) {
      return l10n.set_password_rate_limit;
    }
    if (lower.contains('same_password') ||
        lower.contains('should be different from the old')) {
      return l10n.acct_password_err_same;
    }
    if (lower.contains('weak_password') ||
        lower.contains('password should be at least')) {
      return l10n.acct_password_err_weak;
    }
    if (lower.contains('email_address_invalid') ||
        lower.contains('unable to validate email')) {
      return l10n.acct_email_invalid;
    }
    if (lower.contains('email_exists') ||
        lower.contains('user_already_exists') ||
        lower.contains('already been registered') ||
        lower.contains('already registered')) {
      return l10n.acct_email_taken;
    }
  }
  return errorText(l10n, error, fallback: fallback);
}

/// A sentence the app wrote: a [UserFacingException], or a validation failure
/// that no exception caused and that reads as a sentence, not as a code.
String? _ownWords(Object? error) {
  if (error is UserFacingException) return error.message;
  if (error is! ValidationFailure && error is! BusinessLogicFailure) {
    return null;
  }
  final failure = error! as Failure;
  final text = failure.message.trim();
  final readable =
      failure.cause == null &&
      text.contains(' ') &&
      !RegExp(
        r'[_{}\[\]<>=]|://|exception|error|null|column|relation|constraint',
        caseSensitive: false,
      ).hasMatch(text);
  return readable ? text : null;
}
