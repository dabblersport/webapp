/// KAN-1072: the one open-hours rule for a venue, shared by the venue card and
/// the venue detail. It mirrors the server's `venue_is_open_now` (which feeds
/// `is_open_now` on the venue list): the clock is the venue's time zone, not
/// the device's; the day picks the `opening_hours` row (`weekdays`, `fri`,
/// `sat`, `sun`); a range whose close is not after its open runs overnight.
/// A close of `23:59` means open until the end of the day.
library;

/// The zone a venue without one is in (every venue today is in the UAE).
const String kDefaultVenueTimeZone = 'Asia/Dubai';

/// Fixed UTC offsets, in minutes, of the zones venues use. None of them
/// observes daylight saving, so a fixed offset is exact.
const Map<String, int> _zoneOffsetMinutes = {
  'Asia/Dubai': 240,
  'Asia/Muscat': 240,
  'Asia/Riyadh': 180,
  'Asia/Qatar': 180,
  'Asia/Bahrain': 180,
  'Asia/Kuwait': 180,
  'Africa/Cairo': 120,
  'UTC': 0,
};

/// One `opening_hours` row.
class VenueHoursRow {
  const VenueHoursRow({
    required this.dayGroup,
    required this.open,
    required this.close,
    this.isClosed = false,
  });

  /// `weekdays`, `fri`, `sat` or `sun`.
  final String dayGroup;

  /// `HH:mm` or `HH:mm:ss`.
  final String open;
  final String close;
  final bool isClosed;
}

/// [now] as a wall clock in [timeZone] (the venue's zone). The result is a
/// UTC [DateTime] whose fields read as the venue's local time.
DateTime venueWallClock(DateTime now, String? timeZone) {
  final offset =
      _zoneOffsetMinutes[timeZone] ??
      _zoneOffsetMinutes[kDefaultVenueTimeZone]!;
  return now.toUtc().add(Duration(minutes: offset));
}

/// [at] as a wall clock in [timeZone], or null for a zone whose offset is not
/// fixed or not known here (Egypt has daylight saving again since 2023).
DateTime? fixedZoneWallClock(DateTime at, String timeZone) {
  final offset = timeZone == 'Africa/Cairo'
      ? null
      : _zoneOffsetMinutes[timeZone];
  return offset == null ? null : at.toUtc().add(Duration(minutes: offset));
}

/// The `opening_hours.day_group` for a venue wall-clock day.
String venueDayGroup(DateTime wallClock) => switch (wallClock.weekday) {
  DateTime.friday => 'fri',
  DateTime.saturday => 'sat',
  DateTime.sunday => 'sun',
  _ => 'weekdays',
};

/// Minutes since midnight of `HH:mm[:ss]`, or null when it does not parse.
int? _minutes(String time) {
  final parts = time.trim().split(':');
  if (parts.length < 2) return null;
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (h == null || m == null) return null;
  return h * 60 + m;
}

/// Whether [minuteOfDay] falls in `open`..`close`. `23:59` (or `24:00`) as
/// the close means the end of the day; a close at or before the open runs
/// past midnight (18:00-02:00); equal open and close means all day.
bool isWithinHours(String open, String close, int minuteOfDay) {
  final o = _minutes(open);
  var c = _minutes(close);
  if (o == null || c == null) return false;
  if (c >= 23 * 60 + 59) c = 24 * 60;
  if (o == c || (o == 0 && c == 24 * 60)) return true;
  if (o < c) return minuteOfDay >= o && minuteOfDay < c;
  return minuteOfDay >= o || minuteOfDay < c;
}

/// Whether a venue is open at [now]. With [rows], today's row (in the venue's
/// zone) decides; without rows, [open]/[close] apply every day.
bool isVenueOpenAt({
  required DateTime now,
  String? timeZone,
  List<VenueHoursRow> rows = const [],
  String? open,
  String? close,
}) {
  final local = venueWallClock(now, timeZone);
  final minute = local.hour * 60 + local.minute;
  if (rows.isNotEmpty) {
    final day = venueDayGroup(local);
    return rows.any(
      (r) =>
          r.dayGroup == day &&
          !r.isClosed &&
          isWithinHours(r.open, r.close, minute),
    );
  }
  if (open == null || close == null || open.isEmpty || close.isEmpty) {
    return false;
  }
  return isWithinHours(open, close, minute);
}
