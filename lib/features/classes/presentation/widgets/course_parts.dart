import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

import '../../domain/class_models.dart';
import 'class_detail_parts.dart';
import 'class_formatters.dart';
import 'class_frame_metrics.dart';
import 'class_tags.dart';

/// §3A schedule card: the repeat glyph and "Schedule", the schedule line,
/// then the place and "12 enrolled · 4 left" in warning.
class CourseScheduleCard extends StatelessWidget {
  const CourseScheduleCard({
    super.key,
    this.schedule,
    this.place,
    required this.enrolled,
  });

  final String? schedule;
  final String? place;
  final String enrolled;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = DabblerColors.of(context);
    return ClassInfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: ClassFrame.gapLine,
        children: <Widget>[
          Row(
            spacing: ClassFrame.gapLine,
            children: <Widget>[
              DabblerIcon(
                'repeat',
                size: DabblerSizing.iconSm,
                color: colors.brandPrimary,
              ),
              DabblerText(
                l.classes_schedule,
                style: DabblerType.smallTight,
                weight: DabblerTextWeight.semibold,
              ),
            ],
          ),
          if (schedule != null)
            DabblerText(
              schedule!,
              style: DabblerType.smallTight,
              weight: DabblerTextWeight.medium,
            ),
          Row(
            spacing: ClassFrame.gapTag,
            children: <Widget>[
              if (place != null) ...<Widget>[
                const DabblerIcon(
                  'location',
                  size: ClassFrame.glyphLine,
                  color: DabblerPalette.subtle,
                ),
                Flexible(
                  child: DabblerText(
                    place!,
                    style: DabblerType.captionNotif,
                    tone: DabblerTextTone.tertiary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const ClassDot(),
              ],
              DabblerText(
                enrolled,
                style: DabblerType.captionNotif,
                weight: DabblerTextWeight.semibold,
                tone: DabblerTextTone.warning,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// §3A price tile: "full course" / "drop-in", the price, and the saving.
class CoursePriceTile extends StatelessWidget {
  const CoursePriceTile({
    super.key,
    required this.label,
    required this.price,
    this.note,
  });

  final String label;
  final String price;
  final String? note;

  @override
  Widget build(BuildContext context) => ClassInfoCard(
    // `padding:12px;gap:2px`; the 11/15 label and note.
    padding: const EdgeInsetsDirectional.all(ClassFrame.cardInsetTight),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: ClassFrame.gapLabel,
      children: <Widget>[
        DabblerText(
          label,
          style: DabblerType.tag,
          weight: DabblerTextWeight.medium,
          tone: DabblerTextTone.tertiary,
        ),
        DabblerText(price, style: DabblerType.figureLargeRelaxed),
        if (note != null)
          DabblerText(
            note!,
            style: DabblerType.tag,
            weight: DabblerTextWeight.semibold,
            tone: DabblerTextTone.success,
          ),
      ],
    ),
  );
}

/// §3A sessions card: "Sessions" and the count, then one row per session
/// with its numbered circle, day, time and the Done / Next tag.
class CourseSessionsCard extends StatelessWidget {
  const CourseSessionsCard({
    super.key,
    required this.sessions,
    required this.next,
    required this.now,
    required this.onOpen,
  });

  final List<ClassDetail> sessions;
  final ClassDetail? next;
  final DateTime now;
  final ValueChanged<ClassDetail> onOpen;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ClassInfoCard(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: ClassFrame.cardInset,
        vertical: ClassFrame.gapSummary,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              vertical: ClassFrame.gapLine,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: DabblerText(
                    l.classes_sessions,
                    style: DabblerType.smallTight,
                    weight: DabblerTextWeight.semibold,
                  ),
                ),
                DabblerText(
                  l.classes_sessions_count(sessions.length),
                  style: DabblerType.captionNotif,
                  tone: DabblerTextTone.tertiary,
                ),
              ],
            ),
          ),
          for (var i = 0; i < sessions.length; i++)
            _SessionRow(
              index: sessions[i].sessionIndex ?? i + 1,
              first: i == 0,
              session: sessions[i],
              done: sessions[i].endAt.isBefore(now),
              isNext: next != null && sessions[i].classId == next!.classId,
              onTap: () => onOpen(sessions[i]),
            ),
        ],
      ),
    );
  }
}

class _SessionRow extends StatelessWidget {
  const _SessionRow({
    required this.index,
    required this.first,
    required this.session,
    required this.done,
    required this.isNext,
    required this.onTap,
  });

  final int index;

  /// The first row names the weekday too ("Mon 5 Jan", frame 3A).
  final bool first;
  final ClassDetail session;
  final bool done;
  final bool isNext;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final Widget? tag = session.isCancelled
        ? DabblerListingTag(
            label: l.classes_status_cancelled,
            tone: DabblerListingTagTone.error,
          )
        : done
        ? DabblerListingTag(
            label: l.classes_session_done,
            tone: DabblerListingTagTone.neutral,
          )
        : isNext
        ? DabblerListingTag(
            label: l.classes_session_next,
            tone: DabblerListingTagTone.brandTint,
          )
        : null;
    final past = done || session.isCancelled;
    return DabblerTabStop.pressable(
      borderRadius: DabblerRadius.smAll,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              vertical: DabblerSpacing.space3,
            ),
            child: Row(
              spacing: ClassFrame.gapRow,
              children: <Widget>[
                DabblerSurface(
                  width: ClassFrame.sessionDot,
                  height: ClassFrame.sessionDot,
                  radius: DabblerRadius.pill,
                  borderWidth: 0,
                  // The dots take the tags' fills: sunken, or the brand at 12%.
                  fill: DabblerListingTag.fillOf(
                    DabblerColors.of(context),
                    past
                        ? DabblerListingTagTone.neutral
                        : DabblerListingTagTone.brandTint,
                  ),
                  center: true,
                  child: DabblerText(
                    classWesternDigits('$index'),
                    style: DabblerType.captionNotif,
                    weight: DabblerTextWeight.bold,
                    tone: past
                        ? DabblerTextTone.tertiary
                        : DabblerTextTone.brand,
                  ),
                ),
                Expanded(
                  child: DabblerText(
                    first
                        ? classDay(context, session.startAt)
                        : classShortDay(context, session.startAt),
                    style: DabblerType.footnote,
                    weight: DabblerTextWeight.medium,
                    tone: past
                        ? DabblerTextTone.tertiary
                        : DabblerTextTone.primary,
                  ),
                ),
                DabblerText(
                  classTime(context, session.startAt),
                  style: DabblerType.captionNotif,
                  tone: DabblerTextTone.tertiary,
                ),
                ?tag,
              ],
            ),
          ),
          const DabblerDivider(),
        ],
      ),
    );
  }
}
