/// Domain timing for classes and courses (KAN-1082). Data, not design.
library;

abstract final class ClassTiming {
  const ClassTiming._();

  /// A booked player may leave until this long before the start; the server
  /// refuses later (`too_late_to_leave`).
  static const Duration leaveWindow = Duration(hours: 12);

  /// The UTC offset of Asia/Dubai, the zone every class is kept in. Dubai
  /// observes no daylight saving, so a fixed offset is exact.
  static const Duration dubaiOffset = Duration(hours: 4);

  /// The composer's default session length.
  static const int defaultDurationMinutes = 60;

  /// The durations the composer offers, in minutes.
  static const List<int> durationChoices = <int>[30, 45, 60, 75, 90, 120];
}
