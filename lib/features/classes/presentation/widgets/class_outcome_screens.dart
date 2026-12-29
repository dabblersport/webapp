import 'package:dabbler/core/system_ui/system_chrome_sync.dart';
import 'package:dabbler/core/utils/sport_background_assets.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../domain/class_models.dart';
import 'class_formatters.dart';
import 'class_frame_metrics.dart';
import 'class_outcome_sheets.dart';
import 'class_tags.dart';
import 'classes_theme.dart';

/// Pushes a 7A/7B full screen over the current route and returns the choice
/// it pops with.
Future<ClassOutcomeChoice?> _pushOutcome(
  BuildContext context,
  WidgetBuilder builder,
) => Navigator.of(context).push<ClassOutcomeChoice>(
  PageRouteBuilder<ClassOutcomeChoice>(
    pageBuilder: (c, _, __) =>
        ClassesThemed(child: DabblerDrawnType(child: builder(c))),
    transitionsBuilder: (_, animation, __, child) =>
        FadeTransition(opacity: animation, child: child),
  ),
);

/// 7A "Booked! See you Monday" as a full screen on the sport artwork.
Future<ClassOutcomeChoice?> showClassBookedScreen({
  required BuildContext context,
  required ClassSummary summary,
  required ClassSport sport,
  required DateTime leaveUntil,
  bool hasChat = false,
  VoidCallback? onShare,
}) => _pushOutcome(
  context,
  (_) => ClassBookedScreen(
    summary: summary,
    sport: sport,
    leaveUntil: leaveUntil,
    hasChat: hasChat,
    onShare: onShare,
  ),
);

/// 7B "You're on the waitlist" as a full screen on the sport artwork.
Future<ClassOutcomeChoice?> showClassWaitlistScreen({
  required BuildContext context,
  required ClassSummary summary,
  required ClassSport sport,
  required int position,
  VoidCallback? onShare,
}) => _pushOutcome(
  context,
  (_) => ClassWaitlistScreen(
    summary: summary,
    sport: sport,
    position: position,
    onShare: onShare,
  ),
);

/// The frame of 7A and 7B (design §7): the sport's artwork full bleed under
/// close and share, and a page-coloured sheet with rounded top corners at the
/// bottom holding [children] and the two [actions] side by side.
class ClassOutcomeFrame extends StatelessWidget {
  const ClassOutcomeFrame({
    super.key,
    required this.sport,
    required this.children,
    required this.actions,
    this.onShare,
  });

  final ClassSport sport;
  final List<Widget> children;
  final List<Widget> actions;
  final VoidCallback? onShare;

  static const closeKey = ValueKey<String>('class-outcome-close');

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final key = classSportKey(sport);
    final asset = sportBackgroundAsset(key);
    final Widget page = DabblerArtworkHeroPage(
      artwork: asset == null ? null : AssetImage(asset),
      leading: DabblerRoundIconButton(
        borderOutside: true,
        key: closeKey,
        icon: 'close-circle',
        semanticLabel: l.nav_close_menu,
        onPressed: () => Navigator.of(context).pop(),
      ),
      actions: <Widget>[
        DabblerRoundIconButton(
          borderOutside: true,
          icon: 'share',
          semanticLabel: l.classes_share,
          onPressed: onShare,
        ),
      ],
      children: <Widget>[
        ...children,
        Row(
          spacing: DabblerSpacing.space3,
          children: <Widget>[for (final a in actions) Expanded(child: a)],
        ),
      ],
    );
    return SystemChromeSurface.picture(
      // Without artwork the page is its dark green ground.
      top: sportBackgroundTopBrightness(key) ?? Brightness.dark,
      // Full bleed on a phone, the column of a details page elsewhere.
      child: DabblerWindowSize.of(context).isPhone
          ? page
          : DabblerPageLayout(
              type: DabblerPageType.details,
              // The artwork bleeds under the status bar.
              topBar: const SizedBox.shrink(),
              child: page,
            ),
    );
  }
}

/// The 84 tile and the title block of 7A/7B.
class _OutcomeHead extends StatelessWidget {
  const _OutcomeHead({required this.tile, this.overline, required this.title});

  final Widget tile;
  final String? overline;
  final String title;

  @override
  Widget build(BuildContext context) => Row(
    spacing: DabblerArtworkHeroPage.sheetGap,
    children: <Widget>[
      tile,
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: ClassFrame.gapLabel,
          children: <Widget>[
            if (overline != null)
              DabblerText(
                overline!,
                style: DabblerType.captionNotif,
                weight: DabblerTextWeight.semibold,
                tone: DabblerTextTone.tertiary,
              ),
            DabblerText(title, style: DabblerType.displayFeature),
          ],
        ),
      ),
    ],
  );
}

/// The summary card of 7A/7B: the sport, title and level; the day and time
/// and the place.
class ClassSummaryCard extends StatelessWidget {
  const ClassSummaryCard({
    super.key,
    required this.summary,
    required this.sport,
  });

  final ClassSummary summary;
  final ClassSport sport;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final place = classPlaceLabel(l, summary.placeLabel);
    Widget glyph(String name) => DabblerIcon(
      name,
      size: ClassFrame.glyphLine,
      color: DabblerPalette.subtle,
    );
    return DabblerCard(
      variant: DabblerCardVariant.white,
      radius: DabblerRadius.xl,
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: ClassFrame.cardInset,
        vertical: ClassFrame.cardInsetTight,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: ClassFrame.gapSummary,
        children: <Widget>[
          Row(
            spacing: ClassFrame.gapLine,
            children: <Widget>[
              ClassSportGlyph(sport: sport, size: DabblerSizing.iconSm),
              Expanded(
                child: DabblerText(
                  summary.title,
                  style: DabblerType.copy,
                  weight: DabblerTextWeight.semibold,
                ),
              ),
              ?classLevelTag(l, summary.level, outlined: true),
            ],
          ),
          Row(
            spacing: ClassFrame.gapTag,
            children: <Widget>[
              glyph('calendar-1'),
              DabblerText(
                '${classDay(context, summary.startAt)} · '
                '${classTime(context, summary.startAt)}',
                style: DabblerType.captionNotif,
                weight: DabblerTextWeight.medium,
                tone: DabblerTextTone.secondary,
              ),
              if (place != null) ...<Widget>[
                const ClassDot(),
                glyph('location'),
                Flexible(
                  child: DabblerText(
                    place,
                    style: DabblerType.captionNotif,
                    weight: DabblerTextWeight.medium,
                    tone: DabblerTextTone.secondary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// 7A: the success tile, "Booked! See you Monday", the leave deadline, the
/// class, Add to calendar and Open chat.
class ClassBookedScreen extends StatelessWidget {
  const ClassBookedScreen({
    super.key,
    required this.summary,
    required this.sport,
    required this.leaveUntil,
    this.hasChat = false,
    this.onShare,
  });

  final ClassSummary summary;
  final ClassSport sport;
  final DateTime leaveUntil;
  final bool hasChat;
  final VoidCallback? onShare;

  static const calendarKey = ValueKey<String>('class-booked-calendar');
  static const chatKey = ValueKey<String>('class-booked-chat');

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = DabblerColors.of(context);
    final until =
        '${classWeekdayShort(context, leaveUntil)} '
        '${classTime(context, leaveUntil)}';
    return ClassOutcomeFrame(
      sport: sport,
      onShare: onShare,
      actions: <Widget>[
        DabblerButton(
          key: calendarKey,
          label: l.classes_add_to_calendar,
          tone: DabblerButtonTone.secondary,
          size: DabblerButtonSize.medium,
          fullWidth: true,
          onPressed: () => launchUrl(
            classCalendarUri(summary),
            mode: LaunchMode.externalApplication,
          ).catchError((_) => false),
        ),
        if (hasChat)
          DabblerButton(
            key: chatKey,
            label: l.classes_open_chat,
            size: DabblerButtonSize.medium,
            fullWidth: true,
            onPressed: () =>
                Navigator.of(context).pop(ClassOutcomeChoice.openChat),
          ),
      ],
      children: <Widget>[
        _OutcomeHead(
          tile: DabblerSurface(
            width: DabblerSpacing.space11 + DabblerSpacing.space10,
            height: DabblerSpacing.space11 + DabblerSpacing.space10,
            radius: DabblerRadius.xl,
            borderWidth: 0,
            fill: colors.success.surface,
            center: true,
            child: DabblerIcon(
              'tick-circle',
              weight: DabblerIconWeight.bold,
              size: ClassFrame.glyphOutcome,
              color: colors.success.strong,
            ),
          ),
          overline: summary.sessionLabel,
          title: l.classes_booked_see_you(
            classWeekdayName(context, summary.startAt),
          ),
        ),
        DabblerText(
          summary.free
              ? l.classes_booked_body_free(until)
              : l.classes_booked_body(until),
          style: DabblerType.smallTight,
          tone: DabblerTextTone.secondary,
        ),
        ClassSummaryCard(summary: summary, sport: sport),
      ],
    );
  }
}

/// 7B: the position on the amber tile, "You're on the waitlist", what
/// happens next, Leave waitlist and Got it.
class ClassWaitlistScreen extends StatelessWidget {
  const ClassWaitlistScreen({
    super.key,
    required this.summary,
    required this.sport,
    required this.position,
    this.onShare,
  });

  final ClassSummary summary;
  final ClassSport sport;
  final int position;
  final VoidCallback? onShare;

  static const leaveKey = ValueKey<String>('class-waitlist-leave');
  static const positionKey = ValueKey<String>('class-waitlist-position');

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = DabblerColors.of(context);
    final steps = <String>[
      l.classes_waitlist_step_leaves,
      l.classes_waitlist_step_notified,
      l.classes_waitlist_step_moved,
    ];
    return ClassOutcomeFrame(
      sport: sport,
      onShare: onShare,
      actions: <Widget>[
        DabblerButton(
          key: leaveKey,
          label: l.classes_leave_waitlist,
          tone: DabblerButtonTone.neutral,
          size: DabblerButtonSize.medium,
          fullWidth: true,
          onPressed: () =>
              Navigator.of(context).pop(ClassOutcomeChoice.leaveWaitlist),
        ),
        DabblerButton(
          label: l.classes_got_it,
          size: DabblerButtonSize.medium,
          fullWidth: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
      children: <Widget>[
        _OutcomeHead(
          tile: DabblerSurface(
            width: DabblerSpacing.space11 + DabblerSpacing.space10,
            height: DabblerSpacing.space11 + DabblerSpacing.space10,
            radius: DabblerRadius.xl,
            borderWidth: 0,
            fill: colors.warning.surface,
            center: true,
            child: DabblerText(
              classWesternDigits(position.toString().padLeft(2, '0')),
              key: positionKey,
              style: DabblerType.displayPosition,
              tone: DabblerTextTone.warning,
            ),
          ),
          overline: l.classes_your_position,
          title: l.classes_waitlist_title,
        ),
        DabblerText(
          l.classes_waitlist_body,
          style: DabblerType.smallTight,
          tone: DabblerTextTone.secondary,
        ),
        ClassSummaryCard(summary: summary, sport: sport),
        DabblerCard(
          variant: DabblerCardVariant.white,
          radius: DabblerRadius.xl,
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: ClassFrame.cardInset,
            vertical: ClassFrame.gapTag,
          ),
          child: Column(
            children: <Widget>[
              // 7B: every step, the last included, has its rule under it
              // (`border-bottom:1px solid var(--faint)` on all three rows).
              for (var i = 0; i < steps.length; i++) ...<Widget>[
                Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    vertical: DabblerSpacing.space3,
                  ),
                  child: Row(
                    spacing: ClassFrame.gapRow,
                    children: <Widget>[
                      DabblerSurface(
                        width: ClassFrame.stepDot,
                        height: ClassFrame.stepDot,
                        radius: DabblerRadius.pill,
                        borderWidth: 0,
                        fill: DabblerListingTag.fillOf(
                          colors,
                          i == steps.length - 1
                              ? DabblerListingTagTone.brandTint
                              : DabblerListingTagTone.neutral,
                        ),
                        center: true,
                        child: DabblerText(
                          '${i + 1}',
                          style: DabblerType.captionNotif,
                          weight: DabblerTextWeight.bold,
                          tone: i == steps.length - 1
                              ? DabblerTextTone.brand
                              : DabblerTextTone.secondary,
                        ),
                      ),
                      Expanded(
                        child: DabblerText(
                          steps[i],
                          style: DabblerType.footnote,
                          weight: DabblerTextWeight.medium,
                        ),
                      ),
                    ],
                  ),
                ),
                DabblerDivider(key: ClassWaitlistStepKeys.rule(i)),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Keys of the 7B waitlist explainer's step rules (KAN-1093 re-QA 4).
abstract final class ClassWaitlistStepKeys {
  static ValueKey<String> rule(int index) =>
      ValueKey<String>('class-waitlist-step-rule-$index');
}
