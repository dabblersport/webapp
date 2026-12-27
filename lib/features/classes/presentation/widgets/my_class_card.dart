import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

import '../../domain/class_models.dart';
import 'class_card.dart';
import 'class_formatters.dart';
import 'class_tags.dart';

/// One row of My classes or, with [history], of Classes history, drawn as the Classes
/// list card: the sport tile; the kind, level and status tags over the title
/// (struck through when cancelled); the time; the coach and place; the status
/// line, then the paid and booked counts (an open class the partner hosts)
/// or the price. A past row of My classes is the card dimmed to 62%.
class MyClassCard extends StatelessWidget {
  const MyClassCard({
    super.key,
    required this.row,
    required this.hosting,
    this.hostName,
    this.onTap,
    this.history = false,
  });

  final MyClassRow row;
  final bool hosting;

  /// The coach line's name when the row carries no `partner_name` (Hosting:
  /// the partner's own name).
  final String? hostName;
  final VoidCallback? onTap;

  /// The Classes history card (KAN-1116, frames 6A-6C): a past class is not
  /// dimmed and its status is muted ("Ended", or the course session); a hosted
  /// one closes with "booked 10/12". Only a cancelled one is dimmed.
  final bool history;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cancelled = row.status == 'cancelled';
    final past = cancelled || row.status == 'ended';
    final full = row.status == 'full' || row.bookedCount >= row.capacity;
    final ({String text, DabblerTextTone tone}) status;
    if (history && !cancelled) {
      status = (
        text: row.sessionIndex != null && row.sessionCount != null
            ? l.classes_session_of(row.sessionIndex!, row.sessionCount!)
            : l.classes_history_ended,
        tone: DabblerTextTone.tertiary,
      );
    } else if (past) {
      status = (
        text: cancelled && hosting
            ? l.classes_cancelled_by_coach
            : classDay(context, row.startAt),
        tone: DabblerTextTone.success,
      );
    } else if (row.isCourse &&
        row.sessionIndex != null &&
        row.sessionCount != null) {
      status = (
        text: l.classes_session_of(row.sessionIndex!, row.sessionCount!),
        tone: DabblerTextTone.success,
      );
    } else if (full) {
      status = (text: l.classes_full_waitlist, tone: DabblerTextTone.error);
    } else {
      status = (
        text: l.classes_spots_left(row.capacity - row.bookedCount),
        tone: DabblerTextTone.success,
      );
    }
    final level =
        classLevelTag(l, row.level, outlined: true) ??
        (row.levelSent
            ? DabblerListingTag(
                label: l.classes_level_all,
                tone: DabblerListingTagTone.outline,
              )
            : null);
    final counts = hosting && !past && !full;
    final price = row.priceAed;
    return DabblerCard(
      variant: DabblerCardVariant.white,
      radius: DabblerRadius.xl,
      dimmed: history ? cancelled : past,
      onTap: onTap,
      semanticLabel: row.title,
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: ClassCard.tagGap,
                  children: <Widget>[
                    Wrap(
                      spacing: ClassCard.tagGap,
                      runSpacing: ClassCard.tagGap,
                      children: <Widget>[
                        classKindTag(l, isCourse: row.isCourse),
                        ?level,
                        if (!hosting &&
                            !past &&
                            row.myStatus == ClassMyStatus.waitlisted)
                          ?classStatusTag(
                            l,
                            myStatus: row.myStatus,
                            position: row.myWaitlistPosition,
                          ),
                        if (cancelled)
                          ?classStatusTag(
                            l,
                            myStatus: row.myStatus,
                            cancelled: true,
                          ),
                      ],
                    ),
                    // A plain ambient style: the page has no Material, and
                    // the fallback's decoration would draw the strike as a
                    // yellow double line.
                    DefaultTextStyle(
                      style: DabblerType.body.resolveForDirection(
                        Directionality.of(context),
                      ),
                      child: DabblerText(
                        row.title,
                        style: DabblerType.body,
                        weight: DabblerTextWeight.semibold,
                        strikethrough: cancelled,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              DabblerText(
                classTime(context, row.startAt),
                style: DabblerType.figure,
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
              Expanded(
                child: DabblerText(
                  status.text,
                  style: DabblerType.caption1,
                  weight: DabblerTextWeight.semibold,
                  tone: status.tone,
                ),
              ),
              if (history && hosting && !cancelled) ...<Widget>[
                DabblerText(
                  l.classes_history_booked,
                  style: DabblerType.tag,
                  weight: DabblerTextWeight.regular,
                  tone: DabblerTextTone.tertiary,
                ),
                DabblerText(
                  '${row.bookedCount}/${row.capacity}',
                  style: DabblerType.headline,
                  weight: DabblerTextWeight.bold,
                ),
              ] else if (counts) ...<Widget>[
                // A course session's price is its drop-in price: the course
                // itself may still be paid.
                if (row.isCourse || price != 0)
                  DabblerText(
                    l.classes_paid_ratio(row.paidCount ?? 0, row.bookedCount),
                    style: DabblerType.caption2,
                    tone: DabblerTextTone.tertiary,
                  ),
                DabblerText(
                  '${row.bookedCount}/${row.capacity}',
                  style: DabblerType.headline,
                  weight: DabblerTextWeight.bold,
                ),
              ] else if (price != null)
                DabblerText(
                  classPrice(l, price),
                  style: DabblerType.headline,
                  weight: DabblerTextWeight.bold,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
