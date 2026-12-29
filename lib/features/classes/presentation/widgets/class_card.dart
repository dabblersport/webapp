import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

import '../../domain/class_models.dart';
import 'class_formatters.dart';
import 'class_tags.dart';

/// The status line of a class for the viewer (design §1A, the card's bottom
/// line): cancelled, the course session, full, else the room left.
({String text, DabblerTextTone tone}) classStatusLine(
  AppLocalizations l, {
  required ClassMyStatus myStatus,
  int? position,
  required int spotsLeft,
  bool cancelled = false,
  String? sessionLabel,
}) {
  if (cancelled) {
    return (text: l.classes_status_cancelled, tone: DabblerTextTone.error);
  }
  if (myStatus == ClassMyStatus.booked && sessionLabel == null) {
    return (text: l.classes_status_booked, tone: DabblerTextTone.success);
  }
  if (sessionLabel != null) {
    return (text: sessionLabel, tone: DabblerTextTone.success);
  }
  if (spotsLeft <= 0) {
    return (text: l.classes_full_waitlist, tone: DabblerTextTone.error);
  }
  return (text: l.classes_spots_left(spotsLeft), tone: DabblerTextTone.success);
}

/// One class in the Classes list (design §1A): the sport tile; the
/// Class/Course, level and status tags over the title; the time at the
/// inline end; the coach and place; the status line and the price.
class ClassCard extends StatelessWidget {
  const ClassCard({
    super.key,
    required this.item,
    this.onTap,
    this.waitlistPosition,
  });

  final ClassListing item;
  final VoidCallback? onTap;

  /// The viewer's waitlist place when the list row does not carry it
  /// (`rpc_list_classes` sends no `my_waitlist_position`): read from the
  /// class itself, so the tag reads "Waitlisted #n" (frame 1A).
  final int? waitlistPosition;

  /// `padding:15px` (frame 1A).
  static const double padding = DabblerClassFrame.cardPadding;

  /// `gap:11px` between the card's rows and beside the tile.
  static const double gap = DabblerClassFrame.cardGap;

  /// `gap:5px` between the tags and under them.
  static const double tagGap = DabblerClassFrame.inlineGap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final session =
        item.isCourse && item.sessionIndex != null && item.sessionCount != null
        ? l.classes_session_of(item.sessionIndex!, item.sessionCount!)
        : null;
    final cancelled = item.isCancelled;
    final status = classStatusLine(
      l,
      myStatus: item.myStatus,
      spotsLeft: item.spotsLeft,
      sessionLabel: session,
      cancelled: cancelled,
    );
    final price = item.shownPrice;
    return DabblerCard(
      variant: DabblerCardVariant.white,
      radius: DabblerRadius.xl,
      // A cancelled class the viewer booked: `opacity:0.62` (frame 1A).
      dimmed: cancelled,
      onTap: onTap,
      semanticLabel: item.title,
      padding: const EdgeInsetsDirectional.all(ClassCard.padding),
      // Beside a taller card, the status and price stay at the bottom.
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: ClassCard.gap,
        children: <Widget>[
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: ClassCard.gap,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: ClassCard.gap,
                children: <Widget>[
                  ClassSportTile(sport: item.sport),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: ClassCard.tagGap,
                      children: <Widget>[
                        Wrap(
                          spacing: ClassCard.tagGap,
                          runSpacing: ClassCard.tagGap,
                          children: <Widget>[
                            classKindTag(l, isCourse: item.isCourse),
                            ?classLevelTag(l, item.level, outlined: true),
                            if (!cancelled &&
                                item.myStatus == ClassMyStatus.waitlisted)
                              ?classStatusTag(
                                l,
                                myStatus: item.myStatus,
                                position:
                                    waitlistPosition ?? item.myWaitlistPosition,
                              ),
                            if (cancelled)
                              ?classStatusTag(
                                l,
                                myStatus: item.myStatus,
                                cancelled: true,
                              ),
                          ],
                        ),
                        // A plain ambient style: the page has no Material, and
                        // the fallback's decoration would draw the strike as a
                        // yellow double line.
                        DefaultTextStyle(
                          style: DabblerType.itemTitle.resolveIn(context),
                          // KAN-1102: the title reads in its own direction.
                          child: DabblerContentDirection(
                            text: item.title,
                            child: DabblerText(
                              item.title,
                              style: DabblerType.itemTitle,
                              strikethrough: cancelled,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  DabblerText(
                    classTime(context, item.startAt),
                    style: DabblerType.figureRelaxed,
                  ),
                ],
              ),
              ClassHostPlaceLine(
                partnerName: item.partnerName,
                partnerAvatarUrl: item.partnerAvatarUrl,
                partnerProfileId: item.partnerProfileId,
                placeLabel: classPlaceLabel(l, item.placeLabel),
              ),
            ],
          ),
          Row(
            spacing: DabblerSpacing.space2,
            children: <Widget>[
              Expanded(
                child: DabblerText(
                  status.text,
                  style: DabblerType.captionNotif,
                  weight: DabblerTextWeight.semibold,
                  tone: status.tone,
                ),
              ),
              if (price != null)
                DabblerText(
                  classPrice(l, price),
                  style: DabblerType.rowTitle,
                  weight: DabblerTextWeight.bold,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
