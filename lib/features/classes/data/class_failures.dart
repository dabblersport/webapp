import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;
import 'package:dabbler/core/fp/failure.dart';

/// Maps the messages the class RPCs raise to typed [Failure]s; the message
/// is kept in `code` so the screen picks its copy. Anything else falls back
/// to [Failure.from].
class ClassFailures {
  const ClassFailures._();

  /// KAN-1153: the player is younger than the class allows; the exception's
  /// DETAIL is the age, kept in `details[minAgeCode]`.
  static const String minAgeCode = 'under_min_age';

  /// Every message the KAN-1082 RPCs raise, and its category.
  static const Map<String, FailureCode> codes = {
    'not_authenticated': FailureCode.unauthenticated,
    'profile_not_owned': FailureCode.forbidden,
    'not_partner': FailureCode.forbidden,
    'not_player': FailureCode.forbidden,
    'not_owner': FailureCode.forbidden,
    'sport_not_active': FailureCode.validation,
    'invalid_level': FailureCode.validation,
    'location_venue_space_or_pin': FailureCode.validation,
    'venue_space_not_found': FailureCode.validation,
    'start_in_past': FailureCode.validation,
    'price_is_on_course': FailureCode.validation,
    'reason_too_long': FailureCode.validation,
    'capacity_below_booked': FailureCode.conflict,
    'cancelled': FailureCode.conflict,
    'started': FailureCode.conflict,
    'own_class': FailureCode.conflict,
    'course_only': FailureCode.conflict,
    'drop_in_only': FailureCode.conflict,
    'no_future_sessions': FailureCode.conflict,
    'too_late_to_leave': FailureCode.conflict,
    'not_booked': FailureCode.notFound,
    'not_on_waitlist': FailureCode.notFound,
    'not_found': FailureCode.notFound,
    'class_full': FailureCode.capacityFull,
    'frozen': FailureCode.forbidden,
    'banned': FailureCode.forbidden,
    'blocked': FailureCode.forbidden,
    minAgeCode: FailureCode.forbidden,
  };

  static Failure from(Object error, [StackTrace? st]) {
    final text = _message(error);
    final minAge = error is PostgrestException
        ? int.tryParse('${error.details}'.trim())
        : null;
    if (text != null && codes.containsKey(text)) {
      return Failure(
        category: codes[text]!,
        message: text,
        code: text,
        details: text == minAgeCode && minAge != null
            ? <String, dynamic>{minAgeCode: minAge}
            : null,
        cause: error,
        stackTrace: st,
      );
    }
    return Failure.from(error, st);
  }

  /// The raised message: a PostgrestException's `message`, else the text.
  static String? _message(Object error) {
    try {
      final m = (error as dynamic).message;
      if (m is String) return m.trim();
    } catch (_) {
      // Not an exception with a message.
    }
    final s = error.toString();
    for (final k in codes.keys) {
      if (s.contains(': $k') || s.endsWith(k)) return k;
    }
    return null;
  }
}
