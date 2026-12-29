import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../domain/class_models.dart';
import 'class_formatters.dart';
import 'class_frame_metrics.dart';
import 'classes_theme.dart';

/// The class a confirmation is about: the summary card of design §7A/§7B.
class ClassSummary {
  const ClassSummary({
    required this.title,
    required this.startAt,
    required this.endAt,
    this.level,
    this.placeLabel,
    this.sessionLabel,
    this.free = false,
  });

  /// [price] is the price the detail shows (the class's, else the course's
  /// drop-in); 0 makes the summary [free].
  factory ClassSummary.of(
    ClassDetail c, {
    String? sessionLabel,
    double? price,
  }) => ClassSummary(
    title: c.title,
    startAt: c.startAt,
    endAt: c.endAt,
    level: c.level,
    placeLabel: c.placeLabel,
    sessionLabel: sessionLabel,
    free: (price ?? c.priceAed) == 0,
  );

  final String title;
  final DateTime startAt;
  final DateTime endAt;
  final String? level;
  final String? placeLabel;

  /// "Session 3 of 8" for a course session, null for a single class.
  final String? sessionLabel;

  /// A free class (price 0): 7A drops "Bring cash or card for the coach"
  /// (KAN-1093 D8).
  final bool free;
}

/// What the player chose on a confirmation.
enum ClassOutcomeChoice { openChat, leaveWaitlist, findAnother }

/// The weekday of [at] in full, in the viewer's language ("Monday").
String classWeekdayName(BuildContext context, DateTime at) =>
    classWesternDigits(DateFormat('EEEE', classesLocale(context)).format(at));

/// A Google Calendar "add event" link for [s]; [s] times are Dubai wall
/// times, written with the Dubai zone so any calendar places them right.
Uri classCalendarUri(ClassSummary s) {
  String stamp(DateTime t) =>
      '${t.year.toString().padLeft(4, '0')}'
      '${t.month.toString().padLeft(2, '0')}'
      '${t.day.toString().padLeft(2, '0')}T'
      '${t.hour.toString().padLeft(2, '0')}'
      '${t.minute.toString().padLeft(2, '0')}00';
  return Uri.https('calendar.google.com', '/calendar/render', <String, String>{
    'action': 'TEMPLATE',
    'text': s.title,
    'dates': '${stamp(s.startAt)}/${stamp(s.endAt)}',
    'ctz': 'Asia/Dubai',
    if (s.placeLabel != null) 'location': s.placeLabel!,
  });
}

/// `Mon`, in the viewer's language.
String classWeekdayShort(BuildContext context, DateTime at) =>
    classWesternDigits(DateFormat('EEE', classesLocale(context)).format(at));

/// 7C "Leave this class?": the class name, who gets the spot, Stay and
/// Leave. True when the player confirmed.
Future<bool> showClassLeaveSheet({
  required BuildContext context,
  required String classTitle,
  String? title,
}) async =>
    await showDabblerSheet<bool>(
      context: context,
      detent: DabblerSheetDetent.content,
      pageBackground: true,
      showCloseButton: false,
      // 7C: the bar 9 under the hairline, the content 15 under the bar.
      hairlineOutside: true,
      compactHandle: true,
      builder: (_) => ClassesThemed(
        child: DabblerDrawnType(
          child: ClassLeaveSheet(classTitle: classTitle, title: title),
        ),
      ),
    ) ==
    true;

class ClassLeaveSheet extends StatelessWidget {
  const ClassLeaveSheet({super.key, required this.classTitle, this.title});

  final String classTitle;

  /// The question; "Leave this class?" when null.
  final String? title;

  static const leaveKey = ValueKey<String>('class-leave-confirm');
  static const stayKey = ValueKey<String>('class-leave-stay');

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DabblerSheetBody(
      // `gap:15px` (7C).
      spacing: DabblerSpacing.space5,
      children: <Widget>[
        // The frame's bold `login` glyph draws as the filled left-arrow disc.
        const ClassSheetTile(
          icon: 'arrow-circle-left',
          tone: DabblerIconTileTone.amber,
        ),
        DabblerText(
          title ?? l.classes_leave_confirm_title,
          style: DabblerType.title2,
        ),
        DabblerText(
          l.classes_leave_confirm_body,
          style: DabblerType.smallTight,
          tone: DabblerTextTone.secondary,
        ),
        Row(
          spacing: DabblerSpacing.space3,
          children: <Widget>[
            Expanded(
              child: DabblerButton(
                key: stayKey,
                label: l.classes_stay,
                fullWidth: true,
                size: DabblerButtonSize.medium,
                tone: DabblerButtonTone.neutral,
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ),
            Expanded(
              child: DabblerButton(
                key: leaveKey,
                label: l.classes_leave,
                fullWidth: true,
                size: DabblerButtonSize.medium,
                tone: DabblerButtonTone.filled,
                onPressed: () => Navigator.of(context).pop(true),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The 52 status tile that opens a 7C/7E sheet.
class ClassSheetTile extends StatelessWidget {
  const ClassSheetTile({
    super.key,
    required this.icon,
    required this.tone,
    this.large = false,
  });

  final String icon;
  final DabblerIconTileTone tone;

  /// The 56 tile and 28 glyph of 7E; 52 and 26 otherwise.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final colors = DabblerColors.of(context);
    final status = tone == DabblerIconTileTone.amber
        ? colors.warning
        : colors.error;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: DabblerSurface(
        width: large ? ClassFrame.sheetTileLarge : ClassFrame.sheetTile,
        height: large ? ClassFrame.sheetTileLarge : ClassFrame.sheetTile,
        radius: DabblerRadius.lg,
        borderWidth: 0,
        fill: status.surface,
        center: true,
        child: DabblerIcon(
          icon,
          weight: DabblerIconWeight.bold,
          size: large ? ClassFrame.glyphSheetLarge : ClassFrame.glyphSheet,
          color: status.strong,
        ),
      ),
    );
  }
}

/// 7E "This class was cancelled", for a player: who cancelled, nothing to
/// pay, the reason, and Find another class. Pops with
/// [ClassOutcomeChoice.findAnother] when that is tapped.
Future<ClassOutcomeChoice?> showClassCancelledSheet({
  required BuildContext context,
  required String classTitle,
  String? partnerName,
  String? reason,
}) => showDabblerSheet<ClassOutcomeChoice>(
  context: context,
  detent: DabblerSheetDetent.content,
  pageBackground: true,
  showCloseButton: false,
  // 7E: the bar 9 under the hairline, the content 15 under the bar.
  hairlineOutside: true,
  compactHandle: true,
  builder: (_) => ClassesThemed(
    child: DabblerDrawnType(
      child: ClassCancelledSheet(
        classTitle: classTitle,
        partnerName: partnerName,
        reason: reason,
      ),
    ),
  ),
);

class ClassCancelledSheet extends StatelessWidget {
  const ClassCancelledSheet({
    super.key,
    required this.classTitle,
    this.partnerName,
    this.reason,
  });

  final String classTitle;
  final String? partnerName;
  final String? reason;

  static const findKey = ValueKey<String>('class-cancelled-find');

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final who = partnerName;
    return DabblerSheetBody(
      // `gap:15px` (7E).
      spacing: DabblerSpacing.space5,
      children: <Widget>[
        const ClassSheetTile(
          icon: 'close-circle',
          tone: DabblerIconTileTone.accent,
          large: true,
        ),
        DabblerText(l.classes_cancelled_title, style: DabblerType.title2),
        DabblerText(
          who == null || who.isEmpty
              ? l.classes_cancelled_nothing_to_pay
              : l.classes_cancelled_by_partner(who),
          style: DabblerType.smallTight,
          tone: DabblerTextTone.secondary,
        ),
        if (reason != null && reason!.isNotEmpty)
          Row(
            children: <Widget>[
              Expanded(
                // `background:var(--surface-sunken)`, no border: the
                // standard card (the flat sunken surface is the page colour
                // the sheet is drawn on).
                child: DabblerCard(
                  radius: DabblerRadius.md,
                  // The frame's words sit low in a taller line box: 1 more
                  // over them, 4 in Arabic.
                  padding: EdgeInsetsDirectional.only(
                    start: DabblerSpacing.space4,
                    end: DabblerSpacing.space4,
                    top:
                        ClassFrame.gapRow +
                        (classesArabic(context)
                            ? ClassFrame.gapAbout
                            : ClassFrame.gapHair),
                    bottom: ClassFrame.gapRow,
                  ),
                  child: DabblerText(
                    reason!,
                    style: DabblerType.footnote,
                    weight: DabblerTextWeight.medium,
                    tone: DabblerTextTone.secondary,
                  ),
                ),
              ),
            ],
          ),
        DabblerButton(
          key: findKey,
          label: l.classes_find_another,
          fullWidth: true,
          size: DabblerButtonSize.medium,
          onPressed: () =>
              Navigator.of(context).pop(ClassOutcomeChoice.findAnother),
        ),
      ],
    );
  }
}
