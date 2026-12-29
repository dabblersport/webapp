import 'package:dabbler/core/utils/bidi_isolate.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_parts.dart';
import 'package:dabbler/features/social/domain/nearby_ranking.dart'
    show haversineMeters;
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../providers/class_history_providers.dart';
import '../providers/classes_providers.dart';
import 'class_formatters.dart';

/// The viewer's own coming classes over the Classes list (frame 1A,
/// KAN-1116): one is the date-first tile, several a rail of ring tiles, each
/// tagged Hosting or Booked. The page draws it only when there is one.
class ClassUpcomingRow extends StatelessWidget {
  const ClassUpcomingRow({super.key, required this.items, required this.now});

  final List<ClassUpcomingItem> items;
  final DateTime now;

  /// The page's Upcoming row, for tests.
  static const rowKey = ValueKey<String>('classes-upcoming');

  /// How many tiles read their class's place for the distance: a booked
  /// course puts every session in the rail, and each place is one read.
  static const int distanceTiles = 10;

  @override
  Widget build(BuildContext context) {
    const gutter = EdgeInsetsDirectional.symmetric(
      horizontal: ListingLayout.gutter,
    );
    final single = items.length == 1;
    final tiles = <Widget>[
      for (final (i, item) in items.indexed)
        ClassUpcomingTile(
          key: ValueKey<String>(item.row.classId),
          item: item,
          index: i,
          single: single,
          now: now,
        ),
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
          // `margin:0 -18px; padding:0 18px`: the rail runs edge to edge.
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
}

/// One of the viewer's coming classes: the date-first tile alone, or the rail's
/// ring tile beside others.
class ClassUpcomingTile extends ConsumerWidget {
  const ClassUpcomingTile({
    super.key,
    required this.item,
    required this.index,
    required this.single,
    required this.now,
  });

  final ClassUpcomingItem item;
  final int index;
  final bool single;
  final DateTime now;

  /// The countdown fills over the last three days, as on the games' tiles.
  static const int windowMinutes = 3 * Duration.minutesPerDay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final locale = classesLocale(context);
    final row = item.row;
    final at = row.startAt;
    final diff = at.difference(now);
    final left = diff.isNegative ? Duration.zero : diff;
    final (int value, String unit) = left.inDays > 0
        ? (left.inDays, l.classes_unit_days(left.inDays))
        : left.inHours > 0
        ? (left.inHours, l.classes_unit_hours(left.inHours))
        : (left.inMinutes, l.classes_unit_min);
    final month = DateFormat.MMM(locale).format(at);
    final time = classTime(context, at);
    final minutes = row.endAt.difference(at).inMinutes;
    final place = classPlaceLabel(l, row.placeLabel);
    return DabblerCardUpcoming(
      rail: !single,
      // The date block: `JAN` / `ينا`, an Arabic month to three letters.
      month: single
          ? classesArabic(context)
                ? month.substring(0, 3)
                : month.toUpperCase()
          : null,
      day: single ? '${at.day}' : null,
      tone: DabblerCardUpcomingTone
          .values[index % DabblerCardUpcomingTone.values.length],
      fraction: 1 - (left.inMinutes / windowMinutes).clamp(0.0, 1.0),
      countdownValue: '$value',
      countdownUnit: unit,
      title: row.title,
      when: single
          ? time
          : '${classWesternDigits(DateFormat.MMMd(locale).format(at))}'
                ' · $time · ${l.classes_duration_min(minutes)}',
      place: single && place != null ? context.isolate(place) : place,
      distance: single || place == null ? null : _distance(l, ref),
      tag: DabblerListingTag(
        label: item.hosting ? l.classes_mine_hosting : l.classes_mine_booked,
        tone: item.hosting
            ? DabblerListingTagTone.brandTint
            : DabblerListingTagTone.success,
      ),
      onTap: () => item.hosting
          ? context.push(RoutePaths.classManage(row.classId))
          : context.go(RoutePaths.classDetail(row.classId)),
    );
  }

  /// How far the class is; null with no origin or no place of its own.
  String? _distance(AppLocalizations l, WidgetRef ref) {
    if (index >= ClassUpcomingRow.distanceTiles) return null;
    final from = ref.watch(classesOriginProvider);
    if (from == null) return null;
    final to = ref
        .watch(classDetailProvider(item.row.classId))
        .valueOrNull
        ?.mapPoint;
    if (to == null) return null;
    final km = haversineMeters(from.lat, from.lng, to.lat, to.lng) / 1000;
    return l.listing_distance_km(
      km < 10 ? km.toStringAsFixed(1) : km.round().toString(),
    );
  }
}
