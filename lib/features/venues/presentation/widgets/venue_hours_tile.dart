import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import 'package:dabbler/data/models/games/venue.dart' as games_venue;
import 'package:dabbler/features/venues/domain/venue_open_hours.dart';
import 'package:dabbler/l10n/app_localizations.dart';

/// KAN-1073: the venue detail's opening-hours tile, localized. Open/closed
/// comes from the shared KAN-1072 rule ([isVenueOpenAt] via
/// `Venue.isOpenAt`); times follow the locale (12-hour with ص/م in Arabic,
/// Western digits per the app's number convention).
/// Whether [venue] has any hours to show.
bool venueHasHours(games_venue.Venue venue) =>
    venue.openingHours.isNotEmpty ||
    (venue.openingTime.isNotEmpty && venue.closingTime.isNotEmpty);

/// The hours tile for a [DabblerStatGrid]. [now] defaults to the current
/// time; tests pass a fixed instant.
DabblerStatTile venueHoursTile(
  BuildContext context,
  games_venue.Venue venue, {
  DateTime? now,
}) {
  final text = venueHoursText(context, venue, now ?? DateTime.now());
  return DabblerStatTile(
    size: DabblerStatTileSize.detail,
    tone: text.isOpen
        ? DabblerStatTileTone.success
        : DabblerStatTileTone.danger,
    icon: const DabblerIcon('clock', size: DabblerSizing.iconSm),
    value: text.value,
    label: text.label,
    span: 6,
    fitValue: true,
  );
}

/// The tile's open state, value line and hours line for [venue] at [now].
({bool isOpen, String value, String label}) venueHoursText(
  BuildContext context,
  games_venue.Venue venue,
  DateTime now,
) {
  final l10n = AppLocalizations.of(context);
  final locale = Localizations.localeOf(context).toLanguageTag();
  String clock(String hhmm) => _formatClock(hhmm, locale);

  final isOpen = venue.isOpenAt(now);
  final local = venueWallClock(now, venue.timeZone);
  final rows = venue.openingHours;

  // The range in force today (or, after midnight, yesterday's overnight one).
  String? open = venue.openingTime;
  String? close = venue.closingTime;
  String? group;
  var closedToday = false;
  if (rows.isNotEmpty) {
    final today = venueDayGroup(local);
    final row = rows.where((r) => r.dayGroup == today).firstOrNull;
    final uniform =
        rows.length >= 4 &&
        rows.every(
          (r) =>
              !r.isClosed &&
              r.open == rows.first.open &&
              r.close == rows.first.close,
        );
    group = uniform ? null : today;
    open = row?.open;
    close = row?.close;
    closedToday = row == null || row.isClosed;
    if (isOpen && row != null) {
      final minute = local.hour * 60 + local.minute;
      if (!isWithinHours(row.open, row.close, minute)) {
        final y = rows
            .where(
              (r) =>
                  r.dayGroup ==
                  venueDayGroup(
                    DateTime.utc(local.year, local.month, local.day - 1),
                  ),
            )
            .firstOrNull;
        if (y != null) close = y.close;
      }
    }
  }

  final allDay = open != null && close != null && _isAllDay(open, close);
  final String value;
  if (!isOpen) {
    value = l10n.venue_hours_closed;
  } else if (allDay) {
    value = l10n.venue_hours_open_24h;
  } else if (close != null && _isMidnight(close)) {
    value = l10n.venue_hours_open_until_midnight;
  } else {
    value = l10n.venue_hours_open_until(clock(close ?? ''));
  }

  final groupName = switch (group) {
    null => l10n.venue_hours_daily,
    'weekdays' => l10n.venue_hours_group_weekdays,
    'fri' => l10n.venue_hours_group_fri,
    'sat' => l10n.venue_hours_group_sat,
    'sun' => l10n.venue_hours_group_sun,
    _ => l10n.venue_hours_daily,
  };
  final String label;
  if (closedToday || open == null || close == null) {
    label = l10n.venue_hours_group_closed(groupName);
  } else if (allDay) {
    label = l10n.venue_hours_group_all_day(groupName);
  } else {
    label = l10n.venue_hours_group_range(groupName, clock(open), clock(close));
  }
  return (isOpen: isOpen, value: value, label: label);
}

int? _minutes(String hhmm) {
  final p = hhmm.trim().split(':');
  if (p.length < 2) return null;
  final h = int.tryParse(p[0]);
  final m = int.tryParse(p[1]);
  return h == null || m == null ? null : h * 60 + m;
}

bool _isMidnight(String close) {
  final c = _minutes(close);
  return c != null && (c >= 23 * 60 + 59 || c == 0);
}

bool _isAllDay(String open, String close) {
  final o = _minutes(open);
  final c = _minutes(close);
  if (o == null || c == null) return false;
  return o == c || (o == 0 && c >= 23 * 60 + 59);
}

String _formatClock(String hhmm, String locale) {
  final m = _minutes(hhmm);
  if (m == null) return hhmm;
  final t = DateTime(2000, 1, 1, (m ~/ 60) % 24, m % 60);
  return DabblerType.toWesternDigits(DateFormat.jm(locale).format(t));
}
