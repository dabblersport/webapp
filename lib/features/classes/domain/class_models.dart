/// Classes and courses (KAN-1082 backend, KAN-1086/1087 app). Plain value
/// types read from the `rpc_*` JSON; the server is the authority on every
/// rule, these only carry what the screens show.
library;

import 'class_zone.dart';

part 'class_listing.dart';
part 'my_class_row.dart';

/// A timestamp as the class zone's wall clock (see [ClassZone]).
DateTime? _date(Object? v) {
  final d = v is String ? DateTime.tryParse(v) : null;
  return d == null ? null : ClassZone.current.wall(d);
}

double? _num(Object? v) => v is num ? v.toDouble() : null;
int _int(Object? v, [int fallback = 0]) => v is num ? v.toInt() : fallback;
String? _str(Object? v) => v is String && v.isNotEmpty ? v : null;

/// The viewer's place in a class, from `my_status`.
enum ClassMyStatus {
  none,
  booked,
  waitlisted;

  static ClassMyStatus parse(Object? v) => switch (v) {
    'booked' => booked,
    'waitlisted' => waitlisted,
    _ => none,
  };
}

/// How a course may be booked (`courses.booking_mode`).
enum CourseBookingMode {
  courseOnly('course_only'),
  dropInOnly('drop_in_only'),
  both('both');

  const CourseBookingMode(this.wire);
  final String wire;

  bool get allowsCourse => this != dropInOnly;
  bool get allowsDropIn => this != courseOnly;

  static CourseBookingMode? parse(Object? v) {
    for (final m in values) {
      if (m.wire == v) return m;
    }
    return null;
  }
}

/// The sport fields every class row carries.
class ClassSport {
  const ClassSport({
    required this.id,
    required this.nameEn,
    this.nameAr,
    this.shortNameEn,
    this.shortNameAr,
    this.emoji,
  });

  final String id;
  final String nameEn;
  final String? nameAr;

  /// The sport's short name on a chip, when the row sends one (KAN-1154).
  final String? shortNameEn;
  final String? shortNameAr;
  final String? emoji;

  String name(bool arabic) => arabic ? (nameAr ?? nameEn) : nameEn;

  static ClassSport fromRow(Map<String, dynamic> j) => ClassSport(
    id: j['sport_id'] as String? ?? j['id'] as String? ?? '',
    nameEn: j['sport_name_en'] as String? ?? j['name_en'] as String? ?? '',
    nameAr: _str(j['sport_name_ar'] ?? j['name_ar']),
    shortNameEn: _str(j['sport_short_name_en'] ?? j['short_name_en']),
    shortNameAr: _str(j['sport_short_name_ar'] ?? j['short_name_ar']),
    emoji: _str(j['sport_emoji'] ?? j['emoji']),
  );
}

/// "Add if you like" (Creation design, class flow 6) and the venue space a
/// class or course is held at, as `kan1082_class_json` / `rpc_get_course`
/// send them.
class ClassExtras {
  const ClassExtras({
    this.venueSpaceId,
    this.minAge,
    this.whatToBring,
    this.coachBio,
  });

  final String? venueSpaceId;

  /// The youngest age that can book (KAN-1153), 1 to 99; null for none.
  final int? minAge;
  final String? whatToBring;
  final String? coachBio;

  static ClassExtras fromJson(Map<String, dynamic> j) => ClassExtras(
    venueSpaceId: _str(j['venue_space_id']),
    minAge: (j['min_age'] as num?)?.toInt(),
    whatToBring: _str(j['what_to_bring']),
    coachBio: _str(j['coach_bio']),
  );
}

/// `rpc_get_class` (`kan1082_class_json`), also each session of a course.
class ClassDetail {
  const ClassDetail({
    required this.classId,
    this.courseId,
    this.sessionIndex,
    required this.title,
    this.description,
    this.level,
    required this.sport,
    this.partnerProfileId,
    this.partnerName,
    this.placeLabel,
    this.pinLat,
    this.pinLng,
    this.venueLat,
    this.venueLng,
    required this.startAt,
    required this.endAt,
    required this.capacity,
    required this.spotsLeft,
    this.priceAed,
    this.isCancelled = false,
    this.cancelReason,
    this.myStatus = ClassMyStatus.none,
    this.myBookingId,
    this.myWaitlistPosition,
    this.isOwner = false,
    this.conversationId,
    int? bookedCount,
    this.players = const <ClassPlayer>[],
    this.partnerAvatarUrl,
    this.partnerVerified = false,
    this.isFavourite = false,
    this.waitlistWhenFull = true,
    this.extras = const ClassExtras(),
  }) : _bookedCount = bookedCount;

  final ClassExtras extras;

  final String classId;
  final String? courseId;
  final int? sessionIndex;
  final String title;
  final String? description;
  final String? level;
  final ClassSport sport;
  final String? partnerProfileId;
  final String? partnerName;
  final String? placeLabel;
  final double? pinLat;
  final double? pinLng;

  /// The venue's coordinates for a class at a venue (`venue_lat`,
  /// `venue_lng`); a class has a venue or a dropped pin, never both.
  final double? venueLat;
  final double? venueLng;

  /// Where the place card's map is centred: the dropped pin, else the venue.
  /// Null when the class has neither (the card then keeps the placeholder).
  ({double lat, double lng})? get mapPoint => pinLat != null && pinLng != null
      ? (lat: pinLat!, lng: pinLng!)
      : venueLat != null && venueLng != null
      ? (lat: venueLat!, lng: venueLng!)
      : null;
  final DateTime startAt;
  final DateTime endAt;
  final int capacity;
  final int spotsLeft;
  final double? priceAed;
  final bool isCancelled;
  final String? cancelReason;
  final ClassMyStatus myStatus;
  final String? myBookingId;
  final int? myWaitlistPosition;
  final bool isOwner;
  final String? conversationId;

  final int? _bookedCount;

  /// Up to six booked players (`players`); the rest are "+N".
  final List<ClassPlayer> players;

  /// The host's avatar: a URL, a storage path or a `ds:` portrait reference.
  final String? partnerAvatarUrl;
  final bool partnerVerified;
  final bool isFavourite;

  /// `waitlist_when_full`; true when the row does not carry it.
  final bool waitlistWhenFull;

  /// `booked_count`, else what the free spots imply.
  int get bookedCount => _bookedCount ?? capacity - spotsLeft;

  /// The booked players not drawn on the Players card.
  int get morePlayers {
    final more = bookedCount - players.length;
    return more > 0 ? more : 0;
  }

  bool get isFull => spotsLeft <= 0;
  Duration get duration => endAt.difference(startAt);

  static ClassDetail fromJson(Map<String, dynamic> j) => ClassDetail(
    classId: j['class_id'] as String,
    courseId: _str(j['course_id']),
    sessionIndex: (j['session_index'] as num?)?.toInt(),
    title: j['title'] as String? ?? '',
    description: _str(j['description']),
    level: _str(j['level']),
    sport: ClassSport.fromRow(j),
    partnerProfileId: _str(j['partner_profile_id']),
    partnerName: _str(j['partner_name']),
    placeLabel: _str(j['place_label']),
    pinLat: _num(j['pin_lat']),
    pinLng: _num(j['pin_lng']),
    venueLat: _num(j['venue_lat']),
    venueLng: _num(j['venue_lng']),
    startAt: _date(j['start_at']) ?? ClassZone.current.now(),
    endAt: _date(j['end_at']) ?? ClassZone.current.now(),
    capacity: _int(j['capacity']),
    spotsLeft: _int(j['spots_left']),
    priceAed: _num(j['price_aed']),
    isCancelled: j['is_cancelled'] == true,
    cancelReason: _str(j['cancel_reason']),
    myStatus: ClassMyStatus.parse(j['my_status']),
    myBookingId: _str(j['my_booking_id']),
    myWaitlistPosition: (j['my_waitlist_position'] as num?)?.toInt(),
    isOwner: j['is_owner'] == true,
    conversationId: _str(j['conversation_id']),
    bookedCount: (j['booked_count'] as num?)?.toInt(),
    players: _players(j['players']),
    partnerAvatarUrl: _str(j['partner_avatar_url']),
    partnerVerified: j['partner_verified'] == true,
    isFavourite: j['is_favourite'] == true,
    waitlistWhenFull: j['waitlist_when_full'] != false,
    extras: ClassExtras.fromJson(j),
  );
}

/// `rpc_get_course`.
class CourseDetail {
  const CourseDetail({
    required this.courseId,
    required this.title,
    this.description,
    this.level,
    required this.sport,
    this.partnerProfileId,
    this.partnerName,
    this.placeLabel,
    this.pinLat,
    this.pinLng,
    required this.capacity,
    required this.daysOfWeek,
    required this.startTime,
    required this.durationMinutes,
    required this.sessionCount,
    required this.bookingMode,
    this.coursePriceAed,
    this.dropInPriceAed,
    this.isCancelled = false,
    this.cancelReason,
    this.isOwner = false,
    this.conversationId,
    this.myCourseBooked = false,
    this.sessions = const <ClassDetail>[],
    this.partnerAvatarUrl,
    this.partnerVerified = false,
    this.waitlistWhenFull = true,
    this.extras = const ClassExtras(),
  });

  /// The host's avatar: a URL, a storage path or a `ds:` portrait reference.
  final String? partnerAvatarUrl;
  final bool partnerVerified;

  /// `waitlist_when_full`; true when the row does not carry it.
  final bool waitlistWhenFull;
  final ClassExtras extras;

  final String courseId;
  final String title;
  final String? description;
  final String? level;
  final ClassSport sport;
  final String? partnerProfileId;
  final String? partnerName;
  final String? placeLabel;
  final double? pinLat;
  final double? pinLng;
  final int capacity;

  /// ISO weekdays, 1 = Monday.
  final List<int> daysOfWeek;

  /// `HH:MM[:SS]` in Asia/Dubai.
  final String startTime;
  final int durationMinutes;
  final int sessionCount;
  final CourseBookingMode bookingMode;
  final double? coursePriceAed;
  final double? dropInPriceAed;
  final bool isCancelled;
  final String? cancelReason;
  final bool isOwner;
  final String? conversationId;
  final bool myCourseBooked;
  final List<ClassDetail> sessions;

  /// The first session that has not ended, or null.
  ClassDetail? nextSession(DateTime now) {
    for (final s in sessions) {
      if (!s.isCancelled && s.endAt.isAfter(now)) return s;
    }
    return null;
  }

  /// Every price the course offers is 0; an unknown price is not free.
  bool get isFree =>
      (!bookingMode.allowsCourse || coursePriceAed == 0) &&
      (!bookingMode.allowsDropIn || dropInPriceAed == 0);

  /// The drop-in total minus the course price, when both exist and it saves.
  double? savingAed() {
    final c = coursePriceAed;
    final d = dropInPriceAed;
    if (c == null || d == null) return null;
    final save = d * sessionCount - c;
    return save > 0 ? save : null;
  }

  static CourseDetail fromJson(Map<String, dynamic> j) => CourseDetail(
    courseId: j['course_id'] as String,
    title: j['title'] as String? ?? '',
    description: _str(j['description']),
    level: _str(j['level']),
    sport: ClassSport.fromRow(j),
    partnerProfileId: _str(j['partner_profile_id']),
    partnerName: _str(j['partner_name']),
    placeLabel: _str(j['place_label']),
    pinLat: _num(j['pin_lat']),
    pinLng: _num(j['pin_lng']),
    capacity: _int(j['capacity']),
    daysOfWeek: <int>[
      for (final d in (j['days_of_week'] as List<dynamic>? ?? const []))
        (d as num).toInt(),
    ],
    startTime: j['start_time'] as String? ?? '',
    durationMinutes: _int(j['duration_minutes']),
    sessionCount: _int(j['session_count']),
    bookingMode:
        CourseBookingMode.parse(j['booking_mode']) ?? CourseBookingMode.both,
    coursePriceAed: _num(j['course_price_aed']),
    dropInPriceAed: _num(j['drop_in_price_aed']),
    isCancelled: j['is_cancelled'] == true,
    cancelReason: _str(j['cancel_reason']),
    isOwner: j['is_owner'] == true,
    conversationId: _str(j['conversation_id']),
    myCourseBooked: j['my_course_booked'] == true,
    partnerAvatarUrl: _str(j['partner_avatar_url']),
    partnerVerified: j['partner_verified'] == true,
    waitlistWhenFull: j['waitlist_when_full'] != false,
    extras: ClassExtras.fromJson(j),
    sessions: <ClassDetail>[
      for (final s in (j['sessions'] as List<dynamic>? ?? const []))
        ClassDetail.fromJson(Map<String, dynamic>.from(s as Map)),
    ],
  );
}

/// A person on a roster or the waitlist (`rpc_class_roster`).
class RosterEntry {
  const RosterEntry({
    required this.profileId,
    this.bookingId,
    this.displayName,
    this.avatarUrl,
    this.kind,
    this.paid = false,
    this.rank,
  });

  final String profileId;
  final String? bookingId;
  final String? displayName;
  final String? avatarUrl;
  final String? kind;
  final bool paid;
  final int? rank;

  static RosterEntry fromJson(Map<String, dynamic> j) => RosterEntry(
    profileId: j['profile_id'] as String,
    bookingId: _str(j['booking_id']),
    displayName: _str(j['display_name']),
    avatarUrl: _str(j['avatar_url']),
    kind: _str(j['kind']),
    paid: j['paid'] == true,
    rank: (j['rank'] as num?)?.toInt(),
  );
}

/// `rpc_class_roster`: what the manage screen shows.
class ClassRoster {
  const ClassRoster({
    required this.classId,
    required this.title,
    this.courseId,
    this.sessionIndex,
    required this.startAt,
    required this.capacity,
    required this.bookedCount,
    required this.paidCount,
    required this.waitlistCount,
    this.isCancelled = false,
    this.cancelReason,
    this.booked = const <RosterEntry>[],
    this.waitlist = const <RosterEntry>[],
  });

  final String classId;
  final String title;
  final String? courseId;
  final int? sessionIndex;
  final DateTime startAt;
  final int capacity;
  final int bookedCount;
  final int paidCount;
  final int waitlistCount;
  final bool isCancelled;
  final String? cancelReason;
  final List<RosterEntry> booked;
  final List<RosterEntry> waitlist;

  bool get hasRoom => bookedCount < capacity;

  static ClassRoster fromJson(Map<String, dynamic> j) => ClassRoster(
    classId: j['class_id'] as String,
    title: j['title'] as String? ?? '',
    courseId: _str(j['course_id']),
    sessionIndex: (j['session_index'] as num?)?.toInt(),
    startAt: _date(j['start_at']) ?? ClassZone.current.now(),
    capacity: _int(j['capacity']),
    bookedCount: _int(j['booked_count']),
    paidCount: _int(j['paid_count']),
    waitlistCount: _int(j['waitlist_count']),
    isCancelled: j['is_cancelled'] == true,
    cancelReason: _str(j['cancel_reason']),
    booked: <RosterEntry>[
      for (final b in (j['booked'] as List<dynamic>? ?? const []))
        RosterEntry.fromJson(Map<String, dynamic>.from(b as Map)),
    ],
    waitlist: <RosterEntry>[
      for (final w in (j['waitlist'] as List<dynamic>? ?? const []))
        RosterEntry.fromJson(Map<String, dynamic>.from(w as Map)),
    ],
  );
}

/// What a booking call answered: `booked`, `waitlisted`, `already_*`.
class ClassBookOutcome {
  const ClassBookOutcome({required this.status, this.position});

  final String status;
  final int? position;

  bool get isWaitlisted =>
      status == 'waitlisted' || status == 'already_waitlisted';

  static ClassBookOutcome fromJson(Map<String, dynamic> j) {
    // A course booking answers per session; the first session decides.
    final sessions = j['sessions'];
    if (sessions is List && sessions.isNotEmpty) {
      final booked = _int(j['booked']);
      final first = Map<String, dynamic>.from(sessions.first as Map);
      return ClassBookOutcome(
        status: booked > 0 ? 'booked' : (first['status'] as String? ?? ''),
        position: (first['position'] as num?)?.toInt(),
      );
    }
    return ClassBookOutcome(
      status: j['status'] as String? ?? '',
      position: (j['position'] as num?)?.toInt(),
    );
  }
}
