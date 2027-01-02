import 'class_models.dart';
import 'class_zone.dart';

/// What the partner is creating.
enum ClassDraftType { single, course }

/// Where the class happens: a listed venue space or a dropped pin
/// (Creation design, class flow 3).
enum ClassPlaceKind { venue, pin }

/// Optional level (`classes.level`).
enum ClassLevel {
  beginner,
  intermediate,
  advanced;

  static ClassLevel? parse(Object? v) {
    for (final l in values) {
      if (l.name == v) return l;
    }
    return null;
  }
}

/// A validation problem of the flow, named per field.
enum ClassDraftError {
  sport,
  title,
  location,
  date,
  time,
  startInPast,
  weekdays,
  sessions,
  capacity,
  price,
  coursePrice,
  dropInPrice,
}

/// The steps of the creation flow (Creation design, KAN-1093): step 0 the
/// sport carousel, then class flow 2-7.
abstract final class ClassStep {
  static const int sport = 0;
  static const int type = 1;
  static const int place = 2;
  static const int schedule = 3;
  static const int price = 4;
  static const int name = 5;
  static const int review = 6;

  /// How many steps the progress shows.
  static const int count = 7;
}

/// The create-class form (KAN-1086, KAN-1093). Mutable on purpose: the flow
/// edits one draft across its seven steps.
class ClassDraft {
  ClassDraftType type = ClassDraftType.single;
  String? sportId;

  /// The chosen sport itself, so that labels and artwork need no second
  /// lookup (null until a sport is picked).
  ClassSport? sport;
  String title = '';
  ClassLevel? level;
  String description = '';

  /// Venue or pin; null until the partner picks one.
  ClassPlaceKind? placeKind;

  /// The listed venue space (`p_venue_space_id`), venue only.
  String? venueSpaceId;

  /// Where the chosen venue is, when its row says: the map under it only.
  double? venueLat;
  double? venueLng;
  String? placeLabel;
  double? pinLat;
  double? pinLng;

  /// Single class: the day; course: the start date.
  DateTime? date;

  /// Minutes after midnight.
  int? startMinutes;
  int durationMinutes = 60;

  /// ISO weekdays, 1 = Monday.
  final Set<int> weekdays = <int>{};
  int sessionCount = 8;
  int capacity = 12;

  /// Whether a full class takes a waitlist (`p_waitlist_when_full`). On by
  /// default, as the design's toggle.
  bool waitlistWhenFull = true;
  CourseBookingMode bookingMode = CourseBookingMode.both;
  double? priceAed;
  double? coursePriceAed;

  /// The one-session price the partner set by hand; null follows the course
  /// price divided by the sessions ([suggestedSessionPrice]).
  double? sessionPriceOverride;

  /// "Add if you like" (class flow 6): `p_min_age` (1 to 99, KAN-1153),
  /// `p_what_to_bring`, `p_coach_bio`.
  int? minAge;
  String whatToBring = '';
  String coachBio = '';

  bool get isCourse => type == ClassDraftType.course;

  static const int minTitle = 3;
  static const int maxTitle = 80;
  static const int maxSessions = 104;
  static const int maxCapacity = 500;

  /// The step of the session price's − and + (AED).
  static const double sessionPriceStep = 5;

  /// The course price over the sessions, rounded to a whole dirham: "AED 400
  /// ÷ 8 sessions" is 50. Null until the course has a price.
  double? get suggestedSessionPrice {
    final c = coursePriceAed;
    if (c == null || sessionCount < 1) return null;
    return (c / sessionCount).roundToDouble();
  }

  /// The one-session price the course is published with.
  double? get dropInPriceAed => sessionPriceOverride ?? suggestedSessionPrice;

  /// Whether the session price differs from [suggestedSessionPrice] ("Was
  /// AED 50. Reset").
  bool get sessionPriceChanged =>
      sessionPriceOverride != null &&
      sessionPriceOverride != suggestedSessionPrice;

  void resetSessionPrice() => sessionPriceOverride = null;

  /// Moves the session price by [delta], never below zero.
  void stepSessionPrice(double delta) {
    final current = dropInPriceAed;
    if (current == null) return;
    final next = current + delta;
    sessionPriceOverride = next < 0 ? 0 : next;
  }

  /// The start of a single class, as the class zone's wall clock.
  DateTime? get startAt {
    final d = date;
    final m = startMinutes;
    if (d == null || m == null) return null;
    return DateTime(d.year, d.month, d.day, m ~/ 60, m % 60);
  }

  /// The day of the last course session: walks the chosen weekdays from the
  /// start date. A first session earlier today is refused by [errorsFor]
  /// (the server would skip it).
  DateTime? lastSession() {
    final d = date;
    if (d == null || weekdays.isEmpty || sessionCount < 1) return null;
    var day = DateTime(d.year, d.month, d.day);
    var n = 0;
    DateTime? last;
    for (var guard = 0; guard < 800 && n < sessionCount; guard++) {
      if (weekdays.contains(day.weekday)) {
        n++;
        last = day;
      }
      day = DateTime(day.year, day.month, day.day + 1);
    }
    return last;
  }

  /// The first course session on or after the start date.
  DateTime? firstSession() {
    final d = date;
    if (d == null || weekdays.isEmpty) return null;
    for (var i = 0; i < 7; i++) {
      final day = DateTime(d.year, d.month, d.day + i);
      if (weekdays.contains(day.weekday)) return day;
    }
    return null;
  }

  bool get hasPlace => switch (placeKind) {
    ClassPlaceKind.venue => venueSpaceId != null,
    ClassPlaceKind.pin => pinLat != null && pinLng != null,
    null => false,
  };

  /// Problems of [step] (see [ClassStep]).
  List<ClassDraftError> errorsFor(int step, DateTime now) {
    final out = <ClassDraftError>[];
    switch (step) {
      case ClassStep.sport:
        if (sportId == null) out.add(ClassDraftError.sport);
      case ClassStep.place:
        if (!hasPlace) out.add(ClassDraftError.location);
      case ClassStep.schedule:
        if (date == null) out.add(ClassDraftError.date);
        if (startMinutes == null) out.add(ClassDraftError.time);
        if (isCourse) {
          if (weekdays.isEmpty) out.add(ClassDraftError.weekdays);
          if (sessionCount < 1 || sessionCount > maxSessions) {
            out.add(ClassDraftError.sessions);
          }
          final d = date;
          final m = startMinutes;
          final first = firstSession();
          if (d != null &&
              DateTime(
                d.year,
                d.month,
                d.day,
              ).isBefore(DateTime(now.year, now.month, now.day))) {
            out.add(ClassDraftError.startInPast);
          } else if (first != null &&
              m != null &&
              !DateTime(
                first.year,
                first.month,
                first.day,
                m ~/ 60,
                m % 60,
              ).isAfter(now)) {
            // KAN-1123: a first session earlier today. The server would drop
            // it without a word and move the whole course on.
            out.add(ClassDraftError.startInPast);
          }
        } else {
          final s = startAt;
          if (s != null && !s.isAfter(now)) {
            out.add(ClassDraftError.startInPast);
          }
        }
      case ClassStep.price:
        if (capacity < 1 || capacity > maxCapacity) {
          out.add(ClassDraftError.capacity);
        }
        if (!isCourse) {
          if (priceAed == null || priceAed! < 0) {
            out.add(ClassDraftError.price);
          }
        } else if (coursePriceAed == null || coursePriceAed! < 0) {
          // Both prices come from the one course price (class flow 5).
          out.add(ClassDraftError.coursePrice);
        }
      case ClassStep.name:
        final t = title.trim().length;
        if (t < minTitle || t > maxTitle) out.add(ClassDraftError.title);
    }
    return out;
  }

  String _hhmm(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:'
      '${(minutes % 60).toString().padLeft(2, '0')}';

  String _ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  static String? _opt(String s) => s.trim().isEmpty ? null : s.trim();

  Map<String, dynamic> _common(String profileId, String requestId) {
    final venue = placeKind == ClassPlaceKind.venue;
    return {
      'p_profile_id': profileId,
      'p_sport_id': sportId,
      'p_title': title.trim(),
      'p_level': level?.name,
      'p_description': _opt(description),
      'p_venue_space_id': venue ? venueSpaceId : null,
      'p_pin_lat': venue ? null : pinLat,
      'p_pin_lng': venue ? null : pinLng,
      'p_pin_label': venue ? null : placeLabel,
      'p_request_id': requestId,
      'p_min_age': ?minAge,
      'p_what_to_bring': _opt(whatToBring),
      'p_coach_bio': _opt(coachBio),
    };
  }

  /// The `rpc_create_class` parameters.
  Map<String, dynamic> classParams(String profileId, String requestId) {
    final s = ClassZone.current.toUtc(startAt!);
    final e = s.add(Duration(minutes: durationMinutes));
    return {
      ..._common(profileId, requestId),
      'p_start_at': s.toIso8601String(),
      'p_end_at': e.toIso8601String(),
      'p_capacity': capacity,
      'p_price_aed': priceAed,
      'p_waitlist_when_full': waitlistWhenFull,
    };
  }

  /// The `rpc_create_course` parameters.
  Map<String, dynamic> courseParams(String profileId, String requestId) => {
    ..._common(profileId, requestId),
    'p_days_of_week': (weekdays.toList()..sort()),
    'p_start_time': _hhmm(startMinutes!),
    'p_duration_minutes': durationMinutes,
    'p_start_date': _ymd(date!),
    'p_session_count': sessionCount,
    'p_capacity': capacity,
    'p_booking_mode': bookingMode.wire,
    'p_course_price_aed': bookingMode.allowsCourse ? coursePriceAed : null,
    'p_drop_in_price_aed': bookingMode.allowsDropIn ? dropInPriceAed : null,
    'p_waitlist_when_full': waitlistWhenFull,
  };
}
