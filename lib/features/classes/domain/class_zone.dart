/// The clock classes are kept in (KAN-1086 QA). Every class and course
/// stores `timezone = 'Asia/Dubai'`, and a course's `start_time` is a wall
/// time in that zone. So the app reads and writes class times as wall times
/// of the class zone, whatever the device's zone is: a time a partner enters
/// as 6:00 PM is 18:00 in Dubai (14:00Z), and it shows as 6:00 PM on every
/// device.
///
/// A "wall" [DateTime] here is a non-UTC [DateTime] whose fields are the
/// class zone's clock; it is never compared with `DateTime.now()` directly,
/// only with [ClassZone.now].
library;

import 'package:dabbler/core/constants/timing/class_timing.dart';

class ClassZone {
  const ClassZone(this.name, this.offset);

  /// The IANA name, as the class record's `timezone` stores it.
  final String name;

  /// Its UTC offset. Asia/Dubai observes no daylight saving, so a fixed
  /// offset is exact.
  final Duration offset;

  static const ClassZone dubai = ClassZone(
    'Asia/Dubai',
    ClassTiming.dubaiOffset,
  );

  /// The zone every class uses today.
  static const ClassZone current = dubai;

  /// The zone's wall clock at [instant] (any [DateTime], UTC or device local).
  DateTime wall(DateTime instant) {
    final u = instant.toUtc().add(offset);
    return DateTime(
      u.year,
      u.month,
      u.day,
      u.hour,
      u.minute,
      u.second,
      u.millisecond,
    );
  }

  /// The UTC instant of a [wall] time of this zone.
  DateTime toUtc(DateTime wall) => DateTime.utc(
    wall.year,
    wall.month,
    wall.day,
    wall.hour,
    wall.minute,
    wall.second,
    wall.millisecond,
  ).subtract(offset);

  /// The zone's wall clock now.
  DateTime now() => wall(DateTime.now());
}
