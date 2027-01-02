import 'package:dabbler/core/utils/sport_short_names.dart';
import 'package:dabbler/core/utils/sport_keys.dart';
import 'package:dabbler/features/explore/domain/history_record.dart';
import 'package:dabbler/features/explore/presentation/widgets/history_tags.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

import '../../domain/class_history_filters.dart';
import '../../domain/class_models.dart';
import 'class_card.dart';
import 'class_formatters.dart';
import 'class_tags.dart';

/// A class of Classes history (KAN-1119): the sport tile; the kind, sport and
/// level tags over the title; the time, under its day where no heading says it; the
/// coach and place; then the status and payment tags, a note, and the places
/// taken (the viewer hosts it) or the price.
class ClassHistoryCard extends StatelessWidget {
  const ClassHistoryCard({
    super.key,
    required this.event,
    required this.partner,
    required this.showDay,
    this.hostName,
    required this.onTap,
  });

  final HistoryEvent<MyClassRow> event;

  /// The viewer hosts the class.
  final bool partner;
  final bool showDay;

  /// The coach line's name when the row carries none: the partner's own.
  final String? hostName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final row = event.item;
    final sport = localizedSportName(
      l,
      languageCode: classesLocale(context),
      nameEn: row.sport.nameEn,
      nameAr: row.sport.nameAr,
    );
    final day = classDay(context, row.startAt);
    final time = classTime(context, row.startAt);
    final tags = <DabblerListingTag>[?_status(l), ?_payment(l)];
    return DabblerCard(
      variant: DabblerCardVariant.white,
      radius: DabblerRadius.xl,
      onTap: onTap,
      semanticLabel: <String>[
        row.title,
        sport,
        day,
        time,
        for (final t in tags) t.label,
      ].join(', '),
      padding: const EdgeInsetsDirectional.all(ClassCard.padding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: ClassCard.gap,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: ClassCard.gap,
            children: <Widget>[
              ClassSportTile(sport: row.sport),
              Expanded(child: _titled(context, row, sport)),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  if (showDay)
                    DabblerText(
                      day,
                      style: DabblerType.caption1,
                      weight: DabblerTextWeight.semibold,
                      tone: DabblerTextTone.brand,
                    ),
                  DabblerText(time, style: DabblerType.figureRelaxed),
                ],
              ),
            ],
          ),
          ClassHostPlaceLine(
            partnerName: row.partnerName ?? hostName,
            partnerAvatarUrl: row.partnerAvatarUrl,
            partnerProfileId: row.partnerProfileId,
            placeLabel: classPlaceLabel(l, row.placeLabel),
          ),
          Row(
            spacing: DabblerSpacing.space2,
            children: <Widget>[
              // One line as drawn; larger text wraps instead of overflowing.
              Expanded(
                child: Wrap(
                  spacing: DabblerSpacing.space2,
                  runSpacing: DabblerSpacing.space2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: <Widget>[
                    ...tags,
                    if (_note(l, row) case final note?)
                      DabblerText(
                        note,
                        style: DabblerType.captionNotif,
                        weight: DabblerTextWeight.semibold,
                        tone: event.upcoming
                            ? DabblerTextTone.success
                            : DabblerTextTone.tertiary,
                      ),
                  ],
                ),
              ),
              if (partner)
                DabblerText(
                  l.classes_history_booked,
                  style: DabblerType.tag,
                  weight: DabblerTextWeight.regular,
                  tone: DabblerTextTone.tertiary,
                ),
              if (_side(l, row) case final side?)
                DabblerText(
                  side,
                  style: DabblerType.rowTitle,
                  weight: DabblerTextWeight.bold,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _titled(BuildContext context, MyClassRow row, String sport) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: ClassCard.tagGap,
      children: <Widget>[
        Wrap(
          spacing: ClassCard.tagGap,
          runSpacing: ClassCard.tagGap,
          children: <Widget>[
            classKindTag(l, isCourse: row.isCourse),
            DabblerListingTag(
              label: sportChipLabel(
                context,
                sport,
                key: row.sport.nameEn,
                shortEn: row.sport.shortNameEn,
                shortAr: row.sport.shortNameAr,
              ),
              tone: DabblerListingTagTone.outline,
            ),
            classLevelTag(l, row.level, outlined: true) ??
                DabblerListingTag(
                  label: l.classes_level_all,
                  tone: DabblerListingTagTone.outline,
                ),
          ],
        ),
        DabblerText(
          row.title,
          style: DabblerType.itemTitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }

  /// The counts of a hosted class; else the price, null when it has none.
  String? _side(AppLocalizations l, MyClassRow row) {
    if (partner) return '${row.bookedCount}/${row.capacity}';
    return switch (row.priceAed) {
      null => null,
      0 => l.listing_free,
      final p => l.classes_history_price(classAmount(p)),
    };
  }

  DabblerListingTag? _status(AppLocalizations l) =>
      event.filters.contains(HistoryFilter.cancelled)
      ? historyCancelledTag(l)
      : event.filters.contains(HistoryFilter.completed)
      ? historyCompletedTag(l)
      : null;

  DabblerListingTag? _payment(AppLocalizations l) {
    final row = event.item;
    final paid = classHistoryPaid(row, partner: partner);
    if (paid == null) return null;
    return DabblerListingTag(
      label: partner
          ? l.classes_paid_ratio(row.paidCount ?? 0, row.bookedCount)
          : paid
          ? l.classes_history_paid
          : l.classes_history_not_paid,
      tone: paid ? DabblerListingTagTone.success : DabblerListingTagTone.error,
    );
  }

  /// A course's session while it is to come, then how many it has; the places
  /// left in a coming class the viewer hosts.
  String? _note(AppLocalizations l, MyClassRow row) {
    if (row.isCourse && row.sessionCount != null) {
      if (!event.upcoming) return l.classes_history_sessions(row.sessionCount!);
      if (row.sessionIndex != null) {
        return l.classes_session_of(row.sessionIndex!, row.sessionCount!);
      }
    }
    if (!event.upcoming || !partner) return null;
    final left = row.capacity - row.bookedCount;
    return l.history_spots_left(left < 0 ? 0 : left);
  }
}
