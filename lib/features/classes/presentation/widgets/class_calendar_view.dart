import 'package:dabbler/features/sports/presentation/widgets/sport_artwork.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../domain/class_models.dart';
import 'class_formatters.dart';
import 'class_tags.dart';

/// The month card of design §1B: the month with round arrows, the weekdays,
/// a 50-tall cell per day carrying its number, a booked dot and the sports
/// of the day; today ringed in the brand and the picked day filled with it;
/// the legend under a hairline.
class ClassMonthCard extends StatelessWidget {
  const ClassMonthCard({
    super.key,
    required this.month,
    required this.today,
    required this.selected,
    required this.rows,
    required this.onSelect,
    required this.onMonthChanged,
  });

  final DateTime month;
  final DateTime today;
  final DateTime? selected;
  final List<ClassListing> rows;
  final ValueChanged<DateTime> onSelect;
  final ValueChanged<DateTime> onMonthChanged;

  static const gridKey = ValueKey<String>('classes-calendar');
  static const legendKey = ValueKey<String>('classes-calendar-legend');

  /// The most sports one cell shows.
  static const maxSports = 3;

  static ValueKey<String> dayKey(DateTime d) =>
      ValueKey<String>('classes-day-${d.year}-${d.month}-${d.day}');

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = classesLocale(context);
    final sports = <DateTime, List<ClassSport>>{};
    final booked = <DateTime>{};
    for (final r in rows) {
      final d = DateTime(r.startAt.year, r.startAt.month, r.startAt.day);
      final list = sports[d] ??= <ClassSport>[];
      if (!list.any((s) => s.id == r.sport.id)) list.add(r.sport);
      if (r.myStatus == ClassMyStatus.booked) booked.add(d);
    }
    final first = DateTime(month.year, month.month);
    final days = DateTime(month.year, month.month + 1, 0).day;
    final lead = first.weekday - DateTime.monday;
    final cells = <DateTime?>[
      for (var i = 0; i < lead; i++) null,
      for (var d = 1; d <= days; d++) DateTime(month.year, month.month, d),
    ];
    while (cells.length % DateTime.daysPerWeek != 0) {
      cells.add(null);
    }
    // The frames' weekday heads, Monday first: Mon..Sun, إث..أح.
    final weekdays = l.classes_weekday_letters.split(',');
    return DabblerCard(
      key: gridKey,
      variant: DabblerCardVariant.white,
      radius: DabblerRadius.xl,
      padding: const EdgeInsetsDirectional.all(DabblerClassFrame.monthPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DabblerClassFrame.monthGap,
        children: <Widget>[
          Row(
            spacing: DabblerSpacing.space2,
            children: <Widget>[
              DabblerPageHeaderButton(
                icon: 'arrow-circle-left',
                mirrorInRtl: true,
                semanticLabel: l.calendar_previous_month,
                onPressed: () =>
                    onMonthChanged(DateTime(month.year, month.month - 1)),
              ),
              Expanded(
                child: DabblerText(
                  classWesternDigits(DateFormat.yMMMM(locale).format(first)),
                  style: DabblerType.itemTitle,
                  textAlign: TextAlign.center,
                ),
              ),
              DabblerPageHeaderButton(
                icon: 'arrow-circle-right',
                mirrorInRtl: true,
                semanticLabel: l.calendar_next_month,
                onPressed: () =>
                    onMonthChanged(DateTime(month.year, month.month + 1)),
              ),
            ],
          ),
          // The grid: `gap:3px` between the heads, the weeks and the days.
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DabblerSpacing.space1,
            children: <Widget>[
              DabblerCalendarWeekdays(labels: weekdays),
              for (var r = 0; r < cells.length; r += DateTime.daysPerWeek)
                Row(
                  spacing: DabblerSpacing.space1,
                  children: <Widget>[
                    for (final d in cells.sublist(r, r + DateTime.daysPerWeek))
                      Expanded(
                        child: d == null
                            ? const SizedBox.shrink()
                            : Semantics(
                                button: true,
                                selected: d == selected,
                                label: '${d.day}',
                                child: DabblerTabStop.pressable(
                                  borderRadius: DabblerRadius.smAll,
                                  onTap: () => onSelect(d),
                                  child: DabblerCalendarDayCell(
                                    key: dayKey(d),
                                    day: DabblerCalendarDay(
                                      date: d,
                                      outside: false,
                                      selected: d == selected,
                                      selectable: true,
                                      isToday: d == today,
                                      status: DabblerCalendarDayStatus.none,
                                    ),
                                    booked: booked.contains(d),
                                    muted: d.isBefore(today),
                                    marks: <Widget>[
                                      for (final s
                                          in (sports[d] ?? const <ClassSport>[])
                                              .take(maxSports))
                                        ClassSportGlyph(
                                          sport: s,
                                          size: DabblerCalendarDayCell.markSize,
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                      ),
                  ],
                ),
            ],
          ),
          // `border-top:1px solid var(--faint); padding-top:8px`.
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DabblerClassFrame.monthGap,
            children: <Widget>[
              const DabblerDivider(),
              _Legend(key: legendKey, l: l),
            ],
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({super.key, required this.l});

  final AppLocalizations l;

  @override
  Widget build(BuildContext context) {
    Widget label(String t) => DabblerText(
      t,
      style: DabblerType.tag,
      weight: DabblerTextWeight.medium,
      tone: DabblerTextTone.tertiary,
    );
    return Wrap(
      spacing: DabblerSpacing.space2,
      runSpacing: DabblerSpacing.space2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        const DabblerCalendarBookedDot(),
        label(l.classes_legend_booked),
        const DabblerCalendarTodayMark(),
        label(l.classes_legend_today),
        const SportArtwork(
          sportKey: 'football',
          size: DabblerClassFrame.legendMark,
        ),
        label(l.classes_legend_sports),
      ],
    );
  }
}

/// One class in the picked day's timeline (design §1B): the start and end on
/// the inline start; a card with a brand rule, the sport, the kind and status
/// tags, the title, and the coach and place. A booked class sits on the
/// success surface.
class ClassTimelineRow extends StatelessWidget {
  const ClassTimelineRow({super.key, required this.item, this.onTap});

  final ClassListing item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = DabblerColors.of(context);
    final booked = item.myStatus == ClassMyStatus.booked;
    final room = booked
        ? null
        : item.isFull
        ? DabblerListingTag(
            label: l.classes_full_waitlist,
            tone: DabblerListingTagTone.error,
          )
        : DabblerListingTag(
            label: l.classes_spots_left(item.spotsLeft),
            tone: item.spotsLeft == 1
                ? DabblerListingTagTone.warning
                : DabblerListingTagTone.neutral,
          );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: DabblerClassFrame.monthGap,
      children: <Widget>[
        SizedBox(
          width: DabblerClassFrame.timeColumn,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              DabblerText(
                classTime(context, item.startAt),
                style: DabblerType.footnote,
                weight: DabblerTextWeight.bold,
              ),
              DabblerText(
                classTime(context, item.endAt),
                style: DabblerType.tag,
                weight: DabblerTextWeight.regular,
                tone: DabblerTextTone.tertiary,
              ),
            ],
          ),
        ),
        Expanded(
          child: DabblerTabStop.pressable(
            borderRadius: DabblerRadius.lgAll,
            onTap: onTap,
            child: DabblerSurface(
              radius: DabblerRadius.lg,
              fill: booked ? colors.success.surface : colors.surfaceCard,
              borderColor: colors.borderDefault,
              borderWidth: DabblerSizing.borderDefault,
              padding: const EdgeInsetsDirectional.all(
                DabblerClassFrame.monthPadding,
              ),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: DabblerClassFrame.timelineGap,
                  children: <Widget>[
                    DabblerSurface(
                      width: DabblerClassFrame.timelineRule,
                      radius: DabblerRadius.pill,
                      borderWidth: 0,
                      fill: colors.brandPrimary,
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: DabblerClassFrame.inlineGap,
                        children: <Widget>[
                          Wrap(
                            spacing: DabblerClassFrame.inlineGap,
                            runSpacing: DabblerClassFrame.inlineGap,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              ClassSportGlyph(
                                sport: item.sport,
                                size: DabblerClassFrame.timelineMark,
                              ),
                              classKindTag(l, isCourse: item.isCourse),
                              if (booked)
                                DabblerListingTag(
                                  label: l.classes_status_booked,
                                  tone: DabblerListingTagTone.success,
                                ),
                              ?room,
                            ],
                          ),
                          // KAN-1102: the title reads in its own direction.
                          DabblerContentDirection(
                            text: item.title,
                            child: DabblerText(
                              item.title,
                              style: DabblerType.copy,
                              weight: DabblerTextWeight.semibold,
                            ),
                          ),
                          ClassHostPlaceLine(
                            compact: true,
                            partnerName: item.partnerName,
                            partnerAvatarUrl: item.partnerAvatarUrl,
                            partnerProfileId: item.partnerProfileId,
                            placeLabel: classPlaceLabel(l, item.placeLabel),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The calendar view on a wide window (Web layout 1, type 2): the month card,
/// and the chosen day's (or the month's) classes beside it.
class ClassCalendarBeside extends StatelessWidget {
  const ClassCalendarBeside({
    super.key,
    required this.month,
    required this.day,
  });

  final Widget month;
  final List<Widget> day;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Expanded(child: month),
      SizedBox(
        width: DabblerPageType.details.side,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: day,
        ),
      ),
    ],
  );
}
