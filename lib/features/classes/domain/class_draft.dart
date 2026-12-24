import 'class_models.dart';
import 'class_zone.dart';

/// What the partner is creating.
enum ClassDraftType { single, course }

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

/// A validation problem of the composer, named per field.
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

/// The create-class form (KAN-1086). Mutable on purpose: the composer edits
/// one draft across its five steps.
class ClassDraft {
  ClassDraftType type = ClassDraftType.single;
  String? sportId;

  /// The chosen sport itself, so that the review draws its artwork without
  /// a second lookup (null until a sport is picked).
  ClassSport? sport;
  String title = '';
  ClassLevel? level;
  String description = '';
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

  /// Whether a full class takes a waitlist (frame 4D). On by default; the
  /// RPCs are sent `p_waitlist_when_full` only when it is off, so a create
  /// works on a backend that does not take the parameter yet.
  bool waitlistWhenFull = true;
  CourseBookingMode bookingMode = CourseBookingMode.both;
  double? priceAed;
  double? coursePriceAed;
  double? dropInPriceAed;

  bool get isCourse => type == ClassDraftType.course;

  static const int minTitle = 3;
  static const int maxTitle = 80;

  /// The start of a single class, as the class zone's wall clock.
  DateTime? get startAt {
    final d = date;
    final m = startMinutes;
    if (d == null || m == null) return null;
    return DateTime(d.year, d.month, d.day, m ~/ 60, m % 60);
  }

  /// The day of the last course session: walks the chosen weekdays from the
  /// start date. Sessions already in the past on the first day are skipped
  /// by the server, which this ignores.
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

  /// Problems of [step] (2 details, 3 schedule, 4 capacity and prices).
  List<ClassDraftError> errorsFor(int step, DateTime now) {
    final out = <ClassDraftError>[];
    switch (step) {
      case 2:
        if (sportId == null) out.add(ClassDraftError.sport);
        final t = title.trim().length;
        if (t < minTitle || t > maxTitle) out.add(ClassDraftError.title);
        if (pinLat == null || pinLng == null) {
          out.add(ClassDraftError.location);
        }
      case 3:
        if (date == null) out.add(ClassDraftError.date);
        if (startMinutes == null) out.add(ClassDraftError.time);
        if (isCourse) {
          if (weekdays.isEmpty) out.add(ClassDraftError.weekdays);
          if (sessionCount < 1 || sessionCount > 104) {
            out.add(ClassDraftError.sessions);
          }
          final d = date;
          if (d != null &&
              DateTime(
                d.year,
                d.month,
                d.day,
              ).isBefore(DateTime(now.year, now.month, now.day))) {
            out.add(ClassDraftError.startInPast);
          }
        } else {
          final s = startAt;
          if (s != null && !s.isAfter(now)) {
            out.add(ClassDraftError.startInPast);
          }
        }
      case 4:
        if (capacity < 1 || capacity > 500) out.add(ClassDraftError.capacity);
        if (!isCourse) {
          if (priceAed == null || priceAed! < 0) {
            out.add(ClassDraftError.price);
          }
        } else {
          if (bookingMode.allowsCourse &&
              (coursePriceAed == null || coursePriceAed! < 0)) {
            out.add(ClassDraftError.coursePrice);
          }
          if (bookingMode.allowsDropIn &&
              (dropInPriceAed == null || dropInPriceAed! < 0)) {
            out.add(ClassDraftError.dropInPrice);
          }
        }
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

  Map<String, dynamic> _common(String profileId, String requestId) => {
    'p_profile_id': profileId,
    'p_sport_id': sportId,
    'p_title': title.trim(),
    'p_level': level?.name,
    'p_description': description.trim().isEmpty ? null : description.trim(),
    'p_pin_lat': pinLat,
    'p_pin_lng': pinLng,
    'p_pin_label': placeLabel,
    'p_request_id': requestId,
  };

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
      if (!waitlistWhenFull) 'p_waitlist_when_full': false,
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
    if (!waitlistWhenFull) 'p_waitlist_when_full': false,
  };
}
