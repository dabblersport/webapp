import 'package:dabbler/core/utils/bidi_isolate.dart';
import 'package:dabbler/core/utils/clock_format.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_parts.dart';
import 'package:dabbler/features/games/presentation/utils/games_listing_copy.dart'
    show gamesDistanceLabel;
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// One coming game or meetup of the viewer's, as the Upcoming row draws it.
class UpcomingEvent {
  const UpcomingEvent({
    required this.id,
    required this.title,
    required this.toneIndex,
    required this.onTap,
    this.startAt,
    this.endAt,
    this.place,
    this.distanceMeters,
  });

  final String id;
  final String title;

  /// Its place in the design's pastel cycle.
  final int toneIndex;
  final VoidCallback onTap;
  final DateTime? startAt;
  final DateTime? endAt;
  final String? place;

  /// Null or 0 when unknown.
  final double? distanceMeters;
}

/// The viewer's own coming games and meetups over a listing (Games and Play,
/// `Listings.dc.html`): the "Upcoming" title, then one date-first tile, or a
/// rail of ring tiles. Draw it only when there is one.
class UpcomingRow extends StatelessWidget {
  const UpcomingRow({super.key, required this.items, required this.now});

  final List<UpcomingEvent> items;
  final DateTime now;

  /// The row, for tests.
  static const rowKey = ValueKey<String>('listing-upcoming');

  /// The design's gauge window: the three days before the start.
  static const int windowMinutes = 3 * Duration.minutesPerDay;

  @override
  Widget build(BuildContext context) {
    const gutter = EdgeInsetsDirectional.symmetric(
      horizontal: ListingLayout.gutter,
    );
    final single = items.length == 1;
    final tiles = <Widget>[
      for (final item in items) _tile(context, item, single: single),
    ];
    return Column(
      key: rowKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: ListingLayout.upcomingGap,
      children: <Widget>[
        Padding(
          padding: gutter,
          child: DabblerText(
            AppLocalizations.of(context).listing_upcoming,
            style: DabblerType.displayLabel,
          ),
        ),
        if (single)
          ListingSingleTile(tile: tiles.single)
        else
          // The rail scrolls edge to edge, tiles 9 apart, each hugging its
          // content.
          DabblerRailArrows(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: gutter,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: DabblerSpacing.space3,
                children: tiles,
              ),
            ),
          ),
      ],
    );
  }

  /// Single: the date-first tile, "venue · time" beside the date block.
  /// Several: the ring-first tile, date, time and length over the venue and
  /// its distance.
  Widget _tile(BuildContext context, UpcomingEvent e, {required bool single}) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final arabic = Localizations.localeOf(context).languageCode == 'ar';
    final at = e.startAt, end = e.endAt, far = e.distanceMeters;
    final diff = at?.difference(now);
    final left = diff == null || diff.isNegative ? Duration.zero : diff;
    final (int value, String unit) = left.inDays > 0
        ? (
            left.inDays,
            left.inDays == 1 ? l.listing_unit_day : l.listing_unit_days,
          )
        : left.inHours > 0
        ? (
            left.inHours,
            left.inHours == 1 ? l.listing_unit_hour : l.listing_unit_hours,
          )
        : (left.inMinutes, l.listing_unit_min);
    // `SEP` / `سبت`: an Arabic month to its first three letters.
    final month = at == null ? '' : DateFormat.MMM(locale).format(at);
    final shortMonth = arabic && month.length > 3
        ? month.substring(0, 3)
        : month;
    // intl joins the period with a narrow space; the frames draw a full one.
    final time = at == null
        ? null
        : DabblerType.toWesternDigits(
            clockFormat(locale, use24h: use24HourClock(context)).format(at),
          ).replaceAll('\u202f', '\u00a0');
    return DabblerCardUpcoming(
      key: ValueKey<String>('upcoming-${e.id}'),
      rail: !single,
      month: single && at != null ? shortMonth.toUpperCase() : null,
      day: single && at != null ? '${at.day}' : null,
      tone: DabblerCardUpcomingTone
          .values[e.toneIndex % DabblerCardUpcomingTone.values.length],
      fraction: at == null
          ? 0
          : 1 - (left.inMinutes / windowMinutes).clamp(0.0, 1.0),
      countdownValue: '$value',
      countdownUnit: unit,
      title: e.title,
      when: at == null
          ? null
          : single
          ? time
          : <String>[
              arabic ? '${at.day} $shortMonth' : '$month ${at.day}',
              time!,
              if (end != null && end.isAfter(at))
                l.listing_duration_min(end.difference(at).inMinutes),
            ].join(' · '),
      // The date-first tile joins "venue · time" in one line: a Latin venue
      // must not pull an Arabic time apart.
      place: single && e.place != null ? context.isolate(e.place!) : e.place,
      distance: single || e.place == null || far == null || far <= 0
          ? null
          : gamesDistanceLabel(l, far),
      onTap: e.onTap,
    );
  }
}
