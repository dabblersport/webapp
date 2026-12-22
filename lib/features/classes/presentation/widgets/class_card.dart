import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

import '../../domain/class_models.dart';
import 'class_formatters.dart';

/// The status line of a class for the viewer: my place first, else room.
({String text, DabblerTextTone tone}) classStatusLine(
  AppLocalizations l, {
  required ClassMyStatus myStatus,
  int? position,
  required int spotsLeft,
  bool cancelled = false,
}) {
  if (cancelled) {
    return (text: l.classes_status_cancelled, tone: DabblerTextTone.error);
  }
  return switch (myStatus) {
    ClassMyStatus.booked => (
      text: l.classes_status_booked,
      tone: DabblerTextTone.success,
    ),
    ClassMyStatus.waitlisted => (
      text: position == null
          ? l.classes_status_on_waitlist
          : l.classes_status_waitlisted(position),
      tone: DabblerTextTone.warning,
    ),
    ClassMyStatus.none when spotsLeft <= 0 => (
      text: l.classes_full_waitlist,
      tone: DabblerTextTone.warning,
    ),
    ClassMyStatus.none => (
      text: l.classes_spots_left(spotsLeft),
      tone: DabblerTextTone.secondary,
    ),
  };
}

/// One class in the Classes list: Class/Course tag and level, title, time,
/// coach, place, "Session 3 of 8", my status or room, and the price.
class ClassCard extends StatelessWidget {
  const ClassCard({super.key, required this.item, this.onTap});

  final ClassListing item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final level = classLevelLabel(l, item.level);
    final status = classStatusLine(
      l,
      myStatus: item.myStatus,
      spotsLeft: item.spotsLeft,
    );
    final price = item.shownPrice;
    final meta = <String>[
      ?item.partnerName,
      ?classPlaceLabel(l, item.placeLabel),
    ].join(' · ');
    return DabblerCard(
      onTap: onTap,
      semanticLabel: item.title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: DabblerSpacing.space2,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: DabblerSpacing.space2,
            children: <Widget>[
              Expanded(
                child: Wrap(
                  spacing: DabblerSpacing.space2,
                  runSpacing: DabblerSpacing.space2,
                  children: <Widget>[
                    DabblerChip(
                      label: item.isCourse
                          ? l.classes_tag_course
                          : l.classes_tag_class,
                      tag: true,
                      emoji: item.sport.emoji,
                    ),
                    if (level != null) DabblerChip(label: level, tag: true),
                  ],
                ),
              ),
              DabblerText(
                classTime(context, item.startAt),
                style: DabblerType.subheadline,
                tone: DabblerTextTone.secondary,
              ),
            ],
          ),
          DabblerText(item.title, style: DabblerType.headline, maxLines: 2),
          if (meta.isNotEmpty)
            DabblerText(
              meta,
              style: DabblerType.footnote,
              tone: DabblerTextTone.secondary,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          if (item.isCourse &&
              item.sessionIndex != null &&
              item.sessionCount != null)
            DabblerText(
              l.classes_session_of(item.sessionIndex!, item.sessionCount!),
              style: DabblerType.footnote,
              tone: DabblerTextTone.tertiary,
            ),
          Row(
            children: <Widget>[
              Expanded(
                child: DabblerText(
                  status.text,
                  style: DabblerType.footnote,
                  tone: status.tone,
                ),
              ),
              if (price != null)
                DabblerText(classPrice(l, price), style: DabblerType.headline),
            ],
          ),
        ],
      ),
    );
  }
}
