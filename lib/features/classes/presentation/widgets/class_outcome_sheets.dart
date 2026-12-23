import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/class_models.dart';
import 'class_formatters.dart';

/// The class a confirmation is about: the summary card of design §7A/§7B.
class ClassSummary {
  const ClassSummary({
    required this.title,
    required this.startAt,
    required this.endAt,
    this.level,
    this.placeLabel,
    this.sessionLabel,
  });

  factory ClassSummary.of(ClassDetail c, {String? sessionLabel}) =>
      ClassSummary(
        title: c.title,
        startAt: c.startAt,
        endAt: c.endAt,
        level: c.level,
        placeLabel: c.placeLabel,
        sessionLabel: sessionLabel,
      );

  final String title;
  final DateTime startAt;
  final DateTime endAt;
  final String? level;
  final String? placeLabel;

  /// "Session 3 of 8" for a course session, null for a single class.
  final String? sessionLabel;
}

/// What the player chose on a confirmation.
enum ClassOutcomeChoice { openChat, leaveWaitlist, findAnother }

/// The card with the class name, level, time and place.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard(this.s);
  final ClassSummary s;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final level = classLevelLabel(l, s.level);
    final place = classPlaceLabel(l, s.placeLabel);
    return DabblerListGroup(
      children: <Widget>[
        DabblerListRow(
          title: s.title,
          subtitle: level,
          leading: const DabblerIcon('teacher'),
        ),
        DabblerListRow(
          title:
              '${classDay(context, s.startAt)} · '
              '${classTime(context, s.startAt)}',
          leading: const DabblerIcon('calendar'),
        ),
        if (place != null)
          DabblerListRow(title: place, leading: const DabblerIcon('location')),
      ],
    );
  }
}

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

/// 7A "Booked! See you Monday": the leave deadline, the class, Add to
/// calendar and Open chat (when the class has a chat). Pops with
/// [ClassOutcomeChoice.openChat] when Open chat is tapped.
Future<ClassOutcomeChoice?> showClassBookedSheet({
  required BuildContext context,
  required ClassSummary summary,
  required DateTime leaveUntil,
  bool hasChat = false,
}) => showDabblerSheet<ClassOutcomeChoice>(
  context: context,
  detent: DabblerSheetDetent.content,
  builder: (_) => ClassBookedSheet(
    summary: summary,
    leaveUntil: leaveUntil,
    hasChat: hasChat,
  ),
);

class ClassBookedSheet extends StatelessWidget {
  const ClassBookedSheet({
    super.key,
    required this.summary,
    required this.leaveUntil,
    this.hasChat = false,
  });

  final ClassSummary summary;
  final DateTime leaveUntil;
  final bool hasChat;

  static const calendarKey = ValueKey<String>('class-booked-calendar');
  static const chatKey = ValueKey<String>('class-booked-chat');

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final until =
        '${classWeekdayShort(context, leaveUntil)} '
        '${classTime(context, leaveUntil)}';
    return DabblerSheetBody(
      actions: DabblerSheetActions(
        children: <Widget>[
          DabblerButton(
            key: calendarKey,
            label: l.classes_add_to_calendar,
            icon: 'calendar-add',
            fullWidth: true,
            size: DabblerButtonSize.full,
            onPressed: () => launchUrl(
              classCalendarUri(summary),
              mode: LaunchMode.externalApplication,
            ).catchError((_) => false),
          ),
          if (hasChat)
            DabblerButton(
              key: chatKey,
              label: l.classes_open_chat,
              icon: 'sms',
              fullWidth: true,
              size: DabblerButtonSize.full,
              tone: DabblerButtonTone.neutral,
              onPressed: () =>
                  Navigator.of(context).pop(ClassOutcomeChoice.openChat),
            ),
        ],
      ),
      children: <Widget>[
        const Center(
          child: DabblerHeroIcon(
            'tick-circle',
            tone: DabblerHeroIconTone.success,
          ),
        ),
        if (summary.sessionLabel != null)
          DabblerText(
            summary.sessionLabel!,
            style: DabblerType.footnote,
            tone: DabblerTextTone.secondary,
          ),
        DabblerText(
          l.classes_booked_see_you(classWeekdayName(context, summary.startAt)),
          style: DabblerType.title2,
        ),
        DabblerText(
          l.classes_booked_body(until),
          tone: DabblerTextTone.secondary,
        ),
        _SummaryCard(summary),
      ],
    );
  }
}

/// `Mon`, in the viewer's language.
String classWeekdayShort(BuildContext context, DateTime at) =>
    classWesternDigits(DateFormat('EEE', classesLocale(context)).format(at));

/// 7B "You're on the waitlist": the position, what happens next, Leave
/// waitlist and Got it. Pops with [ClassOutcomeChoice.leaveWaitlist] when
/// Leave waitlist is tapped.
Future<ClassOutcomeChoice?> showClassWaitlistSheet({
  required BuildContext context,
  required ClassSummary summary,
  required int position,
}) => showDabblerSheet<ClassOutcomeChoice>(
  context: context,
  title: AppLocalizations.of(context).classes_waitlist_title,
  detent: DabblerSheetDetent.content,
  builder: (_) => ClassWaitlistSheet(summary: summary, position: position),
);

class ClassWaitlistSheet extends StatelessWidget {
  const ClassWaitlistSheet({
    super.key,
    required this.summary,
    required this.position,
  });

  final ClassSummary summary;
  final int position;

  static const leaveKey = ValueKey<String>('class-waitlist-leave');
  static const positionKey = ValueKey<String>('class-waitlist-position');

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final steps = <String>[
      l.classes_waitlist_step_leaves,
      l.classes_waitlist_step_notified,
      l.classes_waitlist_step_moved,
    ];
    return DabblerSheetBody(
      actions: DabblerSheetActions(
        children: <Widget>[
          DabblerButton(
            label: l.classes_got_it,
            fullWidth: true,
            size: DabblerButtonSize.full,
            onPressed: () => Navigator.of(context).pop(),
          ),
          DabblerButton(
            key: leaveKey,
            label: l.classes_leave_waitlist,
            fullWidth: true,
            size: DabblerButtonSize.full,
            tone: DabblerButtonTone.neutral,
            onPressed: () =>
                Navigator.of(context).pop(ClassOutcomeChoice.leaveWaitlist),
          ),
        ],
      ),
      children: <Widget>[
        Center(
          child: Column(
            children: <Widget>[
              DabblerText(
                position.toString().padLeft(2, '0'),
                key: positionKey,
                style: DabblerType.largeTitle,
              ),
              DabblerText(
                l.classes_your_position,
                style: DabblerType.footnote,
                tone: DabblerTextTone.secondary,
              ),
            ],
          ),
        ),
        DabblerText(l.classes_waitlist_body, tone: DabblerTextTone.secondary),
        _SummaryCard(summary),
        DabblerListGroup(
          children: <Widget>[
            for (var i = 0; i < steps.length; i++)
              DabblerListRow(
                title: steps[i],
                leading: DabblerText('${i + 1}', style: DabblerType.headline),
              ),
          ],
        ),
      ],
    );
  }
}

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
      builder: (_) => ClassLeaveSheet(classTitle: classTitle, title: title),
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
      actions: DabblerSheetActions(
        children: <Widget>[
          DabblerButton(
            key: leaveKey,
            label: l.classes_leave,
            fullWidth: true,
            size: DabblerButtonSize.full,
            tone: DabblerButtonTone.destructive,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          DabblerButton(
            key: stayKey,
            label: l.classes_stay,
            fullWidth: true,
            size: DabblerButtonSize.full,
            tone: DabblerButtonTone.neutral,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
      children: <Widget>[
        DabblerText(
          classTitle,
          style: DabblerType.footnote,
          tone: DabblerTextTone.secondary,
        ),
        DabblerText(
          title ?? l.classes_leave_confirm_title,
          style: DabblerType.title2,
        ),
        DabblerText(
          l.classes_leave_confirm_body,
          tone: DabblerTextTone.secondary,
        ),
      ],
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
  builder: (_) => ClassCancelledSheet(
    classTitle: classTitle,
    partnerName: partnerName,
    reason: reason,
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
      actions: DabblerSheetActions(
        children: <Widget>[
          DabblerButton(
            key: findKey,
            label: l.classes_find_another,
            fullWidth: true,
            size: DabblerButtonSize.full,
            onPressed: () =>
                Navigator.of(context).pop(ClassOutcomeChoice.findAnother),
          ),
        ],
      ),
      children: <Widget>[
        DabblerText(
          classTitle,
          style: DabblerType.footnote,
          tone: DabblerTextTone.secondary,
        ),
        DabblerText(l.classes_cancelled_title, style: DabblerType.title2),
        DabblerText(
          who == null || who.isEmpty
              ? l.classes_cancelled_nothing_to_pay
              : l.classes_cancelled_by_partner(who),
          tone: DabblerTextTone.secondary,
        ),
        if (reason != null && reason!.isNotEmpty)
          DabblerBanner(tone: DabblerBannerTone.error, title: reason!),
      ],
    );
  }
}
