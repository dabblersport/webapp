import 'class_draft.dart';
import 'class_models.dart';
import 'class_zone.dart';

/// Editing a published class or course (KAN-1086): the composer's draft,
/// prefilled from the detail, and the `rpc_update_class` /
/// `rpc_update_course` parameters for what changed.
///
/// The RPCs take title, description, level, capacity, the waitlist, price,
/// minimum age, what to bring and the coach bio (and, for a class, its start and
/// end). Sport, place, the booking mode and a course's schedule are not
/// editable, so they stay read-only.
class ClassEdit {
  ClassEdit._(this.id, this.draft, {this.courseSession = false})
    : _orig = _snapshot(draft);

  /// A class, prefilled from its detail.
  factory ClassEdit.ofClass(ClassDetail c) {
    final d = ClassDraft()
      ..type = ClassDraftType.single
      ..sportId = c.sport.id
      ..sport = c.sport
      ..title = c.title
      ..level = ClassLevel.parse(c.level)
      ..description = c.description ?? ''
      ..placeKind = _kind(c.extras)
      ..venueSpaceId = c.extras.venueSpaceId
      ..placeLabel = c.placeLabel
      ..pinLat = c.pinLat
      ..pinLng = c.pinLng
      ..minAge = c.extras.minAge
      ..whatToBring = c.extras.whatToBring ?? ''
      ..coachBio = c.extras.coachBio ?? ''
      ..date = DateTime(c.startAt.year, c.startAt.month, c.startAt.day)
      ..startMinutes = c.startAt.hour * 60 + c.startAt.minute
      ..durationMinutes = c.endAt.difference(c.startAt).inMinutes
      ..capacity = c.capacity
      ..waitlistWhenFull = c.waitlistWhenFull
      ..priceAed = c.priceAed;
    return ClassEdit._(c.classId, d, courseSession: c.courseId != null);
  }

  /// A course, prefilled from its detail.
  factory ClassEdit.ofCourse(CourseDetail c) {
    final parts = c.startTime.split(':');
    final first = c.sessions.isEmpty ? null : c.sessions.first.startAt;
    final d = ClassDraft()
      ..type = ClassDraftType.course
      ..sportId = c.sport.id
      ..sport = c.sport
      ..title = c.title
      ..level = ClassLevel.parse(c.level)
      ..description = c.description ?? ''
      ..placeKind = _kind(c.extras)
      ..venueSpaceId = c.extras.venueSpaceId
      ..placeLabel = c.placeLabel
      ..pinLat = c.pinLat
      ..pinLng = c.pinLng
      ..minAge = c.extras.minAge
      ..whatToBring = c.extras.whatToBring ?? ''
      ..coachBio = c.extras.coachBio ?? ''
      ..date = first == null
          ? null
          : DateTime(first.year, first.month, first.day)
      ..startMinutes = parts.length < 2
          ? null
          : (int.tryParse(parts[0]) ?? 0) * 60 + (int.tryParse(parts[1]) ?? 0)
      ..durationMinutes = c.durationMinutes
      ..sessionCount = c.sessionCount
      ..capacity = c.capacity
      ..waitlistWhenFull = c.waitlistWhenFull
      ..bookingMode = c.bookingMode
      ..coursePriceAed = c.coursePriceAed;
    d.weekdays.addAll(c.daysOfWeek);
    final drop = c.dropInPriceAed;
    if (drop != null && drop != d.suggestedSessionPrice) {
      d.sessionPriceOverride = drop;
    }
    return ClassEdit._(c.courseId, d);
  }

  static ClassPlaceKind _kind(ClassExtras e) =>
      e.venueSpaceId == null ? ClassPlaceKind.pin : ClassPlaceKind.venue;

  /// The class or course id.
  final String id;
  final ClassDraft draft;

  /// A session of a course: its price is set on the course.
  final bool courseSession;
  final Map<String, Object?> _orig;

  bool get isCourse => draft.isCourse;

  /// A course's schedule is not editable; a class's is.
  bool get scheduleLocked => isCourse;

  /// The price of a course session lives on the course.
  bool get priceLocked => courseSession;

  static Map<String, Object?> _snapshot(ClassDraft d) => {
    'title': d.title.trim(),
    'description': d.description.trim(),
    'level': d.level,
    'capacity': d.capacity,
    'waitlist': d.waitlistWhenFull,
    'start': d.startAt,
    'duration': d.durationMinutes,
    'price': d.priceAed,
    'coursePrice': d.coursePriceAed,
    'dropInPrice': d.dropInPriceAed,
    'minAge': d.minAge,
    'whatToBring': d.whatToBring.trim(),
    'coachBio': d.coachBio.trim(),
  };

  bool _changed(String k) => _snapshot(draft)[k] != _orig[k];

  bool get _scheduleChanged =>
      !isCourse && (_changed('start') || _changed('duration'));

  /// The draft's problems for [step], less those of read-only fields.
  List<ClassDraftError> errorsFor(int step, DateTime now) {
    if (step == ClassStep.schedule && scheduleLocked) {
      return const <ClassDraftError>[];
    }
    return draft.errorsFor(step, now).where((e) {
      switch (e) {
        case ClassDraftError.sport || ClassDraftError.location:
          return false;
        case ClassDraftError.startInPast:
          return _scheduleChanged;
        case ClassDraftError.price:
          return !priceLocked;
        default:
          return true;
      }
    }).toList();
  }

  /// The RPC parameters for what changed (the id alone when nothing did).
  Map<String, dynamic> params() {
    final p = <String, dynamic>{isCourse ? 'p_course_id' : 'p_class_id': id};
    if (_changed('title')) p['p_title'] = draft.title.trim();
    if (_changed('description')) {
      p['p_description'] = draft.description.trim();
    }
    if (_changed('level')) {
      if (draft.level == null) {
        p['p_clear_level'] = true;
      } else {
        p['p_level'] = draft.level!.name;
      }
    }
    if (_changed('capacity')) p['p_capacity'] = draft.capacity;
    if (_changed('waitlist')) {
      p['p_waitlist_when_full'] = draft.waitlistWhenFull;
    }
    if (_changed('minAge')) {
      if (draft.minAge == null) {
        p['p_clear_min_age'] = true;
      } else {
        p['p_min_age'] = draft.minAge;
      }
    }
    if (_changed('whatToBring')) {
      p['p_what_to_bring'] = draft.whatToBring.trim();
    }
    if (_changed('coachBio')) p['p_coach_bio'] = draft.coachBio.trim();
    if (isCourse) {
      final m = draft.bookingMode;
      if (m.allowsCourse && _changed('coursePrice')) {
        p['p_course_price_aed'] = draft.coursePriceAed;
      }
      if (m.allowsDropIn && _changed('dropInPrice')) {
        p['p_drop_in_price_aed'] = draft.dropInPriceAed;
      }
    } else {
      if (_scheduleChanged) {
        final s = ClassZone.current.toUtc(draft.startAt!);
        p['p_start_at'] = s.toIso8601String();
        p['p_end_at'] = s
            .add(Duration(minutes: draft.durationMinutes))
            .toIso8601String();
      }
      if (!priceLocked && _changed('price')) p['p_price_aed'] = draft.priceAed;
    }
    return p;
  }

  bool get hasChanges => params().length > 1;
}
