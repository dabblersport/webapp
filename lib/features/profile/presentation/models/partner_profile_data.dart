import 'package:dabbler/core/utils/instant.dart';

/// KAN-1115: what `rpc_partner_profile` returns, the one read behind the
/// Partner profile for its owner and for a visitor.
class PartnerProfileData {
  const PartnerProfileData({
    required this.counts,
    this.venues = const <PartnerVenue>[],
    this.classes = const <PartnerClassRow>[],
    this.upcoming = const <PartnerSession>[],
    this.upcomingHasMore = false,
  });

  /// Cancelled and unpublished classes, which the read returns to the owner,
  /// are left out: no frame draws them.
  factory PartnerProfileData.fromJson(Map<String, dynamic> j) =>
      PartnerProfileData(
        counts: PartnerCounts.fromJson(_map(j['counts'])),
        venues: <PartnerVenue>[
          for (final Map<String, dynamic> v in _rows(j['venues']))
            PartnerVenue.fromJson(v),
        ],
        classes: <PartnerClassRow>[
          for (final Map<String, dynamic> c in _rows(j['classes']))
            if (c['status'] != 'cancelled' && c['is_published'] != false)
              PartnerClassRow.fromJson(c),
        ],
        upcoming: <PartnerSession>[
          for (final Map<String, dynamic> s in _rows(j['upcoming']))
            PartnerSession.fromJson(s),
        ],
        upcomingHasMore: j['upcoming_has_more'] == true,
      );

  final PartnerCounts counts;

  /// The approved venues, then (owner only) the ones in review.
  final List<PartnerVenue> venues;
  final List<PartnerClassRow> classes;
  final List<PartnerSession> upcoming;

  /// There are later sessions than the ones in [upcoming].
  final bool upcomingHasMore;
}

class PartnerCounts {
  const PartnerCounts({
    this.venues = 0,
    this.classesTotal = 0,
    this.classes = 0,
    this.courses = 0,
    this.peopleBooked = 0,
  });

  /// A missing figure throws, so the page shows its error, never a zero.
  factory PartnerCounts.fromJson(Map<String, dynamic> j) => PartnerCounts(
    venues: (j['venues'] as num).toInt(),
    classesTotal: (j['classes_total'] as num).toInt(),
    classes: (j['classes'] as num).toInt(),
    courses: (j['courses'] as num).toInt(),
    peopleBooked: (j['people_booked'] as num).toInt(),
  );

  /// Approved venues; one in review is not counted.
  final int venues;
  final int classesTotal;
  final int classes;
  final int courses;
  final int peopleBooked;

  bool get isEmpty => venues == 0 && classesTotal == 0;
}

/// A name in both languages.
class PartnerName {
  const PartnerName(this.en, [this.ar]);
  final String en;
  final String? ar;

  String of({required bool arabic}) {
    final String? a = ar?.trim();
    return arabic && a != null && a.isNotEmpty ? a : en;
  }
}

class PartnerVenue {
  const PartnerVenue({
    required this.id,
    required this.name,
    this.inReview = false,
    this.area,
    this.sports = const <PartnerName>[],
    this.rating,
  });

  /// Google's rating is in the read but is never this row's rating.
  factory PartnerVenue.fromJson(Map<String, dynamic> j) {
    final num? rating = j['rating'] as num?;
    final int ratings = (j['rating_count'] as num?)?.toInt() ?? 0;
    return PartnerVenue(
      id: j['id'] as String,
      name: PartnerName(_text(j['name_en']) ?? '', _text(j['name_ar'])),
      inReview: j['in_review'] == true,
      area: _text(j['area']),
      sports: <PartnerName>[
        for (final Map<String, dynamic> s in _rows(j['sports']))
          PartnerName(_text(s['name_en']) ?? '', _text(s['name_ar'])),
      ],
      rating: rating == null || rating <= 0 || ratings <= 0
          ? null
          : rating.toDouble(),
    );
  }

  /// The venue's id, or the submission's while it is [inReview].
  final String id;
  final PartnerName name;
  final bool inReview;
  final String? area;
  final List<PartnerName> sports;

  /// Dabbler's own rating; null while nobody has rated it.
  final double? rating;
}

enum PartnerClassStatus { open, full, ongoing, ended }

/// A single class, or a course standing on its next (else last) session.
class PartnerClassRow {
  const PartnerClassRow({
    required this.classId,
    required this.title,
    required this.startAt,
    required this.status,
    required this.capacity,
    required this.booked,
    this.courseId,
    this.place,
    this.daysOfWeek = const <int>[],
    this.startTime,
  });

  factory PartnerClassRow.fromJson(Map<String, dynamic> j) => PartnerClassRow(
    classId: j['class_id'] as String,
    courseId: j['course_id'] as String?,
    title: _text(j['title']) ?? '',
    startAt: DateTime.parse(j['start_at'] as String),
    status: PartnerClassStatus.values.byName(j['status'] as String),
    capacity: (j['capacity'] as num).toInt(),
    booked: (j['booked_count'] as num).toInt(),
    place: _place(j),
    daysOfWeek: <int>[
      for (final Object? d in (j['days_of_week'] as List<dynamic>? ?? []))
        (d! as num).toInt(),
    ],
    startTime: _text(j['start_time']),
  );

  final String classId;

  /// Set for a course.
  final String? courseId;
  final String title;
  final DateTime startAt;
  final PartnerClassStatus status;
  final int capacity;
  final int booked;
  final PartnerName? place;

  /// The course's ISO weekdays, and its `HH:MM` class-zone start.
  final List<int> daysOfWeek;
  final String? startTime;

  bool get isCourse => courseId != null;
}

/// One coming session of a class or a course.
class PartnerSession {
  const PartnerSession({
    required this.classId,
    required this.title,
    required this.startAt,
    required this.endAt,
    required this.capacity,
    required this.booked,
    this.place,
  });

  factory PartnerSession.fromJson(Map<String, dynamic> j) => PartnerSession(
    classId: j['class_id'] as String,
    title: _text(j['title']) ?? '',
    startAt: DateTime.parse(j['start_at'] as String),
    endAt: parseInstantLocal(j['end_at']),
    capacity: (j['capacity'] as num).toInt(),
    booked: (j['booked_count'] as num).toInt(),
    place: _place(j),
  );

  final String classId;
  final String title;
  final DateTime startAt;
  final DateTime? endAt;
  final int capacity;
  final int booked;
  final PartnerName? place;
}

Map<String, dynamic> _map(Object? v) => Map<String, dynamic>.from(v! as Map);

List<Map<String, dynamic>> _rows(Object? v) => <Map<String, dynamic>>[
  for (final Object? r in (v as List<dynamic>? ?? const <dynamic>[])) _map(r),
];

String? _text(Object? v) {
  final String t = v is String ? v.trim() : '';
  return t.isEmpty ? null : t;
}

PartnerName? _place(Map<String, dynamic> j) {
  final String? en = _text(j['place_label']);
  final String? ar = _text(j['place_label_ar']);
  return en == null && ar == null ? null : PartnerName(en ?? ar!, ar);
}
