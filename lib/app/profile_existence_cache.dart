// KAN-1077 item 8: the router's "does this user have a profile?" check ran a
// `profiles` query on EVERY redirect (~1,200 in 50 minutes for one session),
// which saturated the database. The answer is remembered per auth user for
// the session: a "yes" until sign-out or a user change; a "no" (or a failed
// read) is asked again at most once per [retryAfter].

import 'package:dabbler_design_system/dabbler_design_system.dart'
    show DabblerMotion;

class ProfileExistenceCache {
  ProfileExistenceCache({DateTime Function()? now, Duration? retryAfter})
    : _now = now ?? DateTime.now,
      retryAfter = retryAfter ?? DabblerMotion.pollInterval;

  /// The app's one cache.
  static final ProfileExistenceCache instance = ProfileExistenceCache();

  final DateTime Function() _now;

  /// How long a "no profile" answer stands before the query runs again.
  final Duration retryAfter;

  String? _userId;
  bool? _has;
  DateTime? _askedAt;

  /// Whether [userId] has a profile; [query] runs at most once per user for
  /// a "yes" and at most once per [retryAfter] otherwise. A failed query
  /// rethrows (the caller continues its normal flow) and is not remembered
  /// as an answer, but still counts toward the cooldown.
  Future<bool> hasProfile(String userId, Future<bool> Function() query) async {
    if (_userId != userId) reset();
    if (_has == true) return true;
    final at = _askedAt;
    if (_has == false && at != null && _now().difference(at) < retryAfter) {
      return false;
    }
    _userId = userId;
    _askedAt = _now();
    final has = await query();
    if (_userId == userId) {
      // KAN-1105: the profile was created while this query was in flight; its
      // late "no" is out of date.
      if (_has == true) return true;
      _has = has;
    }
    return has;
  }

  /// A profile was just created for [userId]. Wins over an earlier "no" and
  /// over one still in flight.
  void markHasProfile(String userId) {
    _userId = userId;
    _has = true;
    _askedAt = _now();
  }

  /// Sign-out, user change or account deletion.
  void reset() {
    _userId = null;
    _has = null;
    _askedAt = null;
  }
}
