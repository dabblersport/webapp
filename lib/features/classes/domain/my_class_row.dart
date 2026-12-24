part of 'class_models.dart';

/// One row of `rpc_my_classes`.
class MyClassRow {
  const MyClassRow({
    required this.classId,
    this.courseId,
    required this.title,
    this.courseTitle,
    required this.sport,
    required this.startAt,
    required this.endAt,
    this.placeLabel,
    required this.capacity,
    required this.bookedCount,
    this.paidCount,
    this.myStatus = ClassMyStatus.none,
    this.myWaitlistPosition,
    required this.status,
    this.sessionIndex,
    this.sessionCount,
    this.level,
    this.levelSent = false,
    this.priceAed,
    this.partnerName,
    this.partnerAvatarUrl,
  });

  final String classId;
  final String? courseId;
  final String title;
  final String? courseTitle;
  final ClassSport sport;
  final DateTime startAt;
  final DateTime endAt;
  final String? placeLabel;
  final int capacity;
  final int bookedCount;
  final int? paidCount;
  final ClassMyStatus myStatus;
  final int? myWaitlistPosition;

  /// `cancelled` | `ended` | `ongoing` | `full` | `open`.
  final String status;
  final int? sessionIndex;
  final int? sessionCount;

  /// `level`; null for all levels.
  final String? level;

  /// Whether the row carries `level` at all (a backend before KAN-1093
  /// does not): only then does a null level read "All levels".
  final bool levelSent;

  /// `price_aed`: the class's price, a course session's drop-in price.
  final double? priceAed;

  /// The host: `partner_name`, `partner_avatar_url`.
  final String? partnerName;
  final String? partnerAvatarUrl;

  bool get isCourse => courseId != null;

  static MyClassRow fromJson(Map<String, dynamic> j) => MyClassRow(
    classId: j['class_id'] as String,
    courseId: _str(j['course_id']),
    title: j['title'] as String? ?? '',
    courseTitle: _str(j['course_title']),
    sport: ClassSport.fromRow(j),
    startAt: _date(j['start_at']) ?? ClassZone.current.now(),
    endAt: _date(j['end_at']) ?? ClassZone.current.now(),
    placeLabel: _str(j['place_label']),
    capacity: _int(j['capacity']),
    bookedCount: _int(j['booked_count']),
    paidCount: (j['paid_count'] as num?)?.toInt(),
    myStatus: ClassMyStatus.parse(j['my_status']),
    myWaitlistPosition: (j['my_waitlist_position'] as num?)?.toInt(),
    status: j['status'] as String? ?? 'open',
    sessionIndex: (j['session_index'] as num?)?.toInt(),
    sessionCount: (j['session_count'] as num?)?.toInt(),
    level: _str(j['level']),
    levelSent: j.containsKey('level'),
    priceAed: _num(j['price_aed']),
    partnerName: _str(j['partner_name']),
    partnerAvatarUrl: _str(j['partner_avatar_url']),
  );
}
