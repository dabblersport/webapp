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

  /// The durations the creation flow offers, in minutes (Creation design,
  /// class flow 4: 45, 60 and 90 min).
  static const List<int> durationChoices = <int>[45, 60, 90];

  /// The start times the creation flow offers, in minutes after midnight
  /// (class flow 4: 5, 6, 7 and 8 PM).
  static const List<int> startChoices = <int>[
    17 * 60,
    18 * 60,
    19 * 60,
    20 * 60,
  ];

  /// The minute step of the "Other time" picker (KAN-1123).
  static const int startMinuteStep = 15;

  /// The default start time, 6 PM (the frames' chosen pill).
  static const int defaultStartMinutes = 18 * 60;

  /// The date strip's length, a week.
  static const int stripDays = 7;
}
