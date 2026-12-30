/// KAN-1104: a notice's times follow Settings > Time format. The server writes
/// them as text ("tomorrow at 7:00 PM", "Fri 20 Nov, 15:00–17:00") and sends
/// the raw instants and the event's zone (`tz`) beside it. The clock part of
/// the text is swapped for the reader's format; the words around it stay the
/// server's.
library;

import 'package:dabbler/core/utils/clock_format.dart';
import 'package:dabbler/features/venues/domain/venue_open_hours.dart';

/// The texts that carry a clock, each with its raw start and end argument.
const Map<String, List<String>> _textInstants = <String, List<String>>{
  'time': <String>['starts_at'],
  'when': <String>['when_at', 'when_end_at'],
  'old_when': <String>['old_when_at'],
  'old': <String>['old_at', 'old_end_at'],
  'new': <String>['new_at', 'new_end_at'],
};

/// The arguments of [args] whose clock is rewritten for [locale], keyed as the
/// server keys them (`when_ar`). A text stays out, and so reads as the server
/// wrote it, when its raw time or zone is missing (rows from before KAN-1104),
/// the zone is unknown, or the text has no clock in it ("in 2 hours").
Map<String, String> notificationClockArgs(
  Map<String, dynamic> args, {
  required String locale,
  required bool use24h,
}) {
  final String zone = '${args['tz'] ?? ''}';
  final String lang = locale.split(RegExp('[_-]')).first;
  final Map<String, String> out = <String, String>{};
  for (final MapEntry(key: name, value: instants) in _textInstants.entries) {
    final Object? text = args['${name}_$lang'];
    if (text is! String) continue;
    // A reminder's `when` is its start.
    final List<String> keys = name == 'when' && args['when_at'] == null
        ? const <String>['starts_at']
        : instants;
    String result = text;
    int from = 0;
    for (final String key in keys) {
      final DateTime? at = DateTime.tryParse('${args[key] ?? ''}');
      final DateTime? wall = at == null ? null : fixedZoneWallClock(at, zone);
      if (wall == null) break;
      final RegExpMatch? clock = _serverClock(wall).firstMatch(
        result.substring(from),
      );
      if (clock == null) break;
      final String mine = clockFormat(
        locale,
        use24h: use24h,
      ).format(wall).replaceAll('\u202F', ' ');
      result = result.replaceRange(from + clock.start, from + clock.end, mine);
      from += clock.start + mine.length;
    }
    if (result != text) out['${name}_$lang'] = result;
  }
  return out;
}

/// [wall] in any of the three ways the server writes a clock: `7:05 PM`,
/// `7:05 م` and `19:05`.
RegExp _serverClock(DateTime wall) {
  final String mm = wall.minute.toString().padLeft(2, '0');
  final int h = wall.hour % 12 == 0 ? 12 : wall.hour % 12;
  final String half = wall.hour < 12 ? 'AM|ص' : 'PM|م';
  final String hh = wall.hour.toString().padLeft(2, '0');
  return RegExp('(?<!\\d)(?:$h:$mm (?:$half)|$hh:$mm)(?!\\d)');
}
