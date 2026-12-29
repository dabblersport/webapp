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
    this.myPaid,
    this.myStatus = ClassMyStatus.none,
    this.myWaitlistPosition,
    required this.status,
    this.sessionIndex,
    this.sessionCount,
    this.level,
    this.levelSent = false,
    this.priceAed,
    this.priceSent = false,
    this.partnerName,
    this.partnerAvatarUrl,
    this.partnerProfileId,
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

  /// `my_paid`: whether the viewer's own booking is paid; null without one.
  final bool? myPaid;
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

  /// Whether the row carries `price_aed` at all (a free class sends 0).
  final bool priceSent;

  /// The host: `partner_name`, `partner_avatar_url`.
  final String? partnerName;
  final String? partnerAvatarUrl;
  final String? partnerProfileId;

  bool get isCourse => courseId != null;

  /// True while `rpc_my_classes` does not yet send the level, price or host
  /// (KAN-1093 D3): the card then reads them from the class itself.
  bool get needsDetail => !levelSent || !priceSent || partnerName == null;

  /// This row with the level, price and host the row lacks taken from
  /// [d], the class's own detail.
  MyClassRow withDetail(ClassDetail d) => MyClassRow(
    classId: classId,
    courseId: courseId,
    title: title,
    courseTitle: courseTitle,
    sport: sport,
    startAt: startAt,
    endAt: endAt,
    placeLabel: placeLabel,
    capacity: capacity,
    bookedCount: bookedCount,
    paidCount: paidCount,
    myPaid: myPaid,
    myStatus: myStatus,
    myWaitlistPosition: myWaitlistPosition ?? d.myWaitlistPosition,
    status: status,
    sessionIndex: sessionIndex,
    sessionCount: sessionCount,
    level: levelSent ? level : d.level,
    levelSent: true,
    priceAed: priceSent ? priceAed : d.priceAed,
    priceSent: true,
    partnerName: partnerName ?? d.partnerName,
    partnerAvatarUrl: partnerAvatarUrl ?? d.partnerAvatarUrl,
    partnerProfileId: partnerProfileId ?? d.partnerProfileId,
  );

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
    myPaid: j['my_paid'] as bool?,
    myStatus: ClassMyStatus.parse(j['my_status']),
    myWaitlistPosition: (j['my_waitlist_position'] as num?)?.toInt(),
    status: j['status'] as String? ?? 'open',
    sessionIndex: (j['session_index'] as num?)?.toInt(),
    sessionCount: (j['session_count'] as num?)?.toInt(),
    level: _str(j['level']),
    levelSent: j.containsKey('level'),
    priceAed: _num(j['price_aed']),
    priceSent: j.containsKey('price_aed'),
    partnerName: _str(j['partner_name']),
    partnerAvatarUrl: _str(j['partner_avatar_url']),
    partnerProfileId: _str(j['partner_profile_id']),
  );
}
