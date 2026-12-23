import 'package:dabbler/core/utils/calendar_labels.dart';
import 'package:dabbler/core/feedback/shell_action_area_host.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/class_models.dart';
import '../providers/classes_providers.dart';
import '../widgets/class_card.dart';
import '../widgets/class_formatters.dart';

/// The Classes tab (KAN-1087): sport chips, a List / Calendar toggle, and the
/// upcoming classes grouped by day, each with its Class/Course tag and the
/// viewer's status. Visible to everyone.
class ClassesScreen extends ConsumerWidget {
  const ClassesScreen({super.key, this.onOpen});

  /// Opens a class; defaults to pushing its detail route.
  final ValueChanged<ClassListing>? onOpen;

  static const listKey = ValueKey<String>('classes-list');
  static const calendarKey = ValueKey<String>('classes-calendar');
  static const legendKey = ValueKey<String>('classes-calendar-legend');
  static const dayHeaderKey = ValueKey<String>('classes-calendar-day-header');

  /// 1B: a day I am booked on draws a filled dot; a day with classes but no
  /// booking of mine draws a ring.
  static const bookedStatus = DabblerCalendarDayStatus.available;
  static const sportsStatus = DabblerCalendarDayStatus.limited;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final view = ref.watch(classesViewProvider);
    final open =
        onOpen ??
        (ClassListing c) => context.go(RoutePaths.classDetail(c.classId));
    final bottom = ShellOverlayInset.of(context);
    return DabblerPage(
      topBar: DabblerNavigationTopBar.titled(title: l.classes_title),
      body: ListView(
        padding: EdgeInsetsDirectional.only(
          start: DabblerSpacing.space6,
          end: DabblerSpacing.space6,
          top: DabblerSpacing.space4,
          bottom: DabblerSpacing.space6 + bottom,
        ),
        children: <Widget>[
          const _SportChips(),
          const DabblerGap.v(DabblerSpacing.space4),
          DabblerTabs(
            variant: DabblerTabsVariant.segmented,
            fullWidth: true,
            value: view.name,
            onChanged: (v) => ref.read(classesViewProvider.notifier).state =
                ClassesView.values.byName(v),
            items: <DabblerTabItem>[
              DabblerTabItem(
                id: ClassesView.list.name,
                label: l.classes_view_list,
              ),
              DabblerTabItem(
                id: ClassesView.calendar.name,
                label: l.classes_view_calendar,
              ),
            ],
          ),
          const DabblerGap.v(DabblerSpacing.space4),
          if (view == ClassesView.calendar) const _CalendarPart(),
          _Results(open: open),
        ],
      ),
    );
  }
}

class _SportChips extends ConsumerWidget {
  const _SportChips();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final sports = ref.watch(classSportsProvider).valueOrNull ?? const [];
    final picked = ref.watch(classesSportFilterProvider);
    final ar = classesArabic(context);
    void set(Set<String> s) =>
        ref.read(classesSportFilterProvider.notifier).state = s;
    return DabblerChipRail(
      items: <DabblerChipRailItem>[
        DabblerChipRailItem(
          label: l.classes_all_sports,
          selected: picked.isEmpty,
          onTap: () => set(<String>{}),
        ),
        for (final s in sports)
          DabblerChipRailItem(
            label: [?s.emoji, s.name(ar)].join(' '),
            selected: picked.contains(s.id),
            onTap: () => set(
              picked.contains(s.id)
                  ? ({...picked}..remove(s.id))
                  : {...picked, s.id},
            ),
          ),
      ],
    );
  }
}

class _CalendarPart extends ConsumerWidget {
  const _CalendarPart();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(classesMonthProvider);
    final day = ref.watch(classesCalendarDayProvider);
    final rows = ref.watch(classListProvider).valueOrNull ?? const [];
    final l = AppLocalizations.of(context);
    final counts = <DateTime, int>{};
    final booked = <DateTime>{};
    for (final r in rows) {
      final d = DateTime(r.startAt.year, r.startAt.month, r.startAt.day);
      counts[d] = (counts[d] ?? 0) + 1;
      if (r.myStatus == ClassMyStatus.booked) booked.add(d);
    }
    final labels = <DabblerCalendarDayStatus, String>{
      ClassesScreen.bookedStatus: l.classes_legend_booked,
      ClassesScreen.sportsStatus: l.classes_legend_sports,
    };
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: DabblerSpacing.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          DabblerCalendar(
            key: ClassesScreen.calendarKey,
            monthLabels: calendarLabelsOf(context).months,
            weekdayLabels: calendarLabelsOf(context).weekdays,

            previousMonthLabel: calendarActionLabelsOf(context).previous,

            nextMonthLabel: calendarActionLabelsOf(context).next,
            month: month,
            showActions: false,
            selected: <DateTime>{?day},
            onSelect: (d) =>
                ref.read(classesCalendarDayProvider.notifier).state = DateTime(
                  d.year,
                  d.month,
                  d.day,
                ),
            onMonthChanged: (m) {
              ref.read(classesMonthProvider.notifier).state = DateTime(
                m.year,
                m.month,
              );
              ref.read(classesCalendarDayProvider.notifier).state = null;
            },
            dayStatusLabels: labels,
            dayStatus: (d) {
              final k = DateTime(d.year, d.month, d.day);
              if (booked.contains(k)) return ClassesScreen.bookedStatus;
              return (counts[k] ?? 0) > 0
                  ? ClassesScreen.sportsStatus
                  : DabblerCalendarDayStatus.none;
            },
          ),
          const DabblerGap.v(DabblerSpacing.space3),
          _Legend(labels: labels),
        ],
      ),
    );
  }
}

/// 1B's legend: the mark each day status draws, with its label.
class _Legend extends StatelessWidget {
  const _Legend({required this.labels});

  final Map<DabblerCalendarDayStatus, String> labels;

  @override
  Widget build(BuildContext context) {
    final colors = DabblerColors.of(context);
    return Wrap(
      key: ClassesScreen.legendKey,
      spacing: DabblerSpacing.space4,
      runSpacing: DabblerSpacing.space2,
      children: <Widget>[
        for (final e in labels.entries)
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: DabblerSpacing.space2,
            children: <Widget>[
              DabblerCalendarDayStatusMark(
                status: e.key,
                color: DabblerCalendarDayStatusStyle.colorFor(colors, e.key)!,
              ),
              DabblerText(
                e.value,
                style: DabblerType.footnote,
                tone: DabblerTextTone.secondary,
              ),
            ],
          ),
      ],
    );
  }
}

class _Results extends ConsumerWidget {
  const _Results({required this.open});

  final ValueChanged<ClassListing> open;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(classListProvider);
    final now = ref.watch(classesNowProvider)();
    final view = ref.watch(classesViewProvider);
    final day = ref.watch(classesCalendarDayProvider);
    return async.when(
      loading: () => const Padding(
        padding: EdgeInsetsDirectional.only(top: DabblerSpacing.space8),
        child: Center(child: DabblerSpinner()),
      ),
      error: (_, __) => DabblerEmptyState.error(
        title: l.classes_load_failed,
        retryLabel: l.classes_retry,
        onRetry: () => ref.invalidate(classListProvider),
      ),
      data: (all) {
        var rows = all;
        if (view == ClassesView.calendar && day != null) {
          rows = [
            for (final r in all)
              if (DateUtils.isSameDay(r.startAt, day)) r,
          ];
        }
        if (rows.isEmpty) {
          final filtered = ref.watch(classesSportFilterProvider).isNotEmpty;
          return DabblerEmptyState(
            icon: 'calendar-1',
            title: l.classes_empty_title,
            text: l.classes_empty_body,
            action: filtered
                ? DabblerButton(
                    label: l.classes_clear_filters,
                    tone: DabblerButtonTone.outlined,
                    onPressed: () =>
                        ref.read(classesSportFilterProvider.notifier).state =
                            <String>{},
                  )
                : null,
          );
        }
        final bookedOn = rows
            .where((r) => r.myStatus == ClassMyStatus.booked)
            .length;
        final groups = <DateTime, List<ClassListing>>{};
        for (final r in rows) {
          final d = DateTime(r.startAt.year, r.startAt.month, r.startAt.day);
          (groups[d] ??= <ClassListing>[]).add(r);
        }
        return Column(
          key: ClassesScreen.listKey,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (view == ClassesView.calendar && day != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  bottom: DabblerSpacing.space2,
                ),
                child: DabblerText(
                  key: ClassesScreen.dayHeaderKey,
                  [
                    l.classes_day_count(rows.length),
                    if (bookedOn > 0) l.classes_day_booked(bookedOn),
                  ].join(' · '),
                  style: DabblerType.subheadline,
                  tone: DabblerTextTone.secondary,
                ),
              ),
            for (final e in groups.entries) ...<Widget>[
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  top: DabblerSpacing.space4,
                  bottom: DabblerSpacing.space2,
                ),
                child: DabblerText(
                  classDayHeading(context, e.key, now),
                  style: DabblerType.headline,
                ),
              ),
              for (final c in e.value)
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    bottom: DabblerSpacing.space3,
                  ),
                  child: ClassCard(item: c, onTap: () => open(c)),
                ),
            ],
          ],
        );
      },
    );
  }
}

/// Day equality without importing Material.
abstract final class DateUtils {
  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
