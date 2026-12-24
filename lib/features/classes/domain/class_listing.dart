part of 'class_models.dart';

/// One row of `rpc_list_classes`.
class ClassListing {
  const ClassListing({
    required this.classId,
    this.courseId,
    required this.title,
    this.courseTitle,
    this.sessionIndex,
    this.sessionCount,
    required this.sport,
    this.level,
    this.partnerName,
    this.placeLabel,
    required this.startAt,
    required this.endAt,
    required this.capacity,
    required this.spotsLeft,
    this.bookingMode,
    this.priceAed,
    this.coursePriceAed,
    this.dropInPriceAed,
    this.myStatus = ClassMyStatus.none,
    this.myWaitlistPosition,
    this.partnerAvatarUrl,
  });

  final String classId;
  final String? courseId;
  final String title;
  final String? courseTitle;
  final int? sessionIndex;
  final int? sessionCount;
  final ClassSport sport;
  final String? level;
  final String? partnerName;
  final String? placeLabel;
  final DateTime startAt;
  final DateTime endAt;
  final int capacity;
  final int spotsLeft;
  final CourseBookingMode? bookingMode;
  final double? priceAed;
  final double? coursePriceAed;
  final double? dropInPriceAed;
  final ClassMyStatus myStatus;
  final int? myWaitlistPosition;

  /// The host's avatar: a URL, a storage path or a `ds:` portrait reference.
  final String? partnerAvatarUrl;

  bool get isCourse => courseId != null;
  bool get isFull => spotsLeft <= 0;

  /// The per-session price shown on the card: the class price, else the
  /// course's drop-in price, else the course price.
  double? get shownPrice => priceAed ?? dropInPriceAed ?? coursePriceAed;

  static ClassListing fromJson(Map<String, dynamic> j) => ClassListing(
    classId: j['class_id'] as String,
    courseId: _str(j['course_id']),
    title: j['title'] as String? ?? '',
    courseTitle: _str(j['course_title']),
    sessionIndex: (j['session_index'] as num?)?.toInt(),
    sessionCount: (j['session_count'] as num?)?.toInt(),
    sport: ClassSport.fromRow(j),
    level: _str(j['level']),
    partnerName: _str(j['partner_name']),
    placeLabel: _str(j['place_label']),
    startAt: _date(j['start_at']) ?? ClassZone.current.now(),
    endAt: _date(j['end_at']) ?? ClassZone.current.now(),
    capacity: _int(j['capacity']),
    spotsLeft: _int(j['spots_left']),
    bookingMode: CourseBookingMode.parse(j['booking_mode']),
    priceAed: _num(j['price_aed']),
    coursePriceAed: _num(j['course_price_aed']),
    dropInPriceAed: _num(j['drop_in_price_aed']),
    myStatus: ClassMyStatus.parse(j['my_status']),
    myWaitlistPosition: (j['my_waitlist_position'] as num?)?.toInt(),
    partnerAvatarUrl: _str(j['partner_avatar_url']),
  );
}

/// A booked player shown on the detail's Players card.
class ClassPlayer {
  const ClassPlayer({
    required this.profileId,
    this.displayName,
    this.avatarUrl,
  });

  final String profileId;
  final String? displayName;
  final String? avatarUrl;

  static ClassPlayer fromJson(Map<String, dynamic> j) => ClassPlayer(
    profileId: j['profile_id'] as String? ?? '',
    displayName: _str(j['display_name']),
    avatarUrl: _str(j['avatar_url']),
  );
}

List<ClassPlayer> _players(Object? v) => <ClassPlayer>[
  for (final p in (v is List ? v : const <Object?>[]))
    if (p is Map) ClassPlayer.fromJson(Map<String, dynamic>.from(p)),
];
