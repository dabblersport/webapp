import 'package:dabbler/core/feedback/shell_action_area_host.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_scaffold.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/class_models.dart';
import '../providers/classes_providers.dart';
import '../widgets/class_calendar_view.dart';
import '../widgets/class_card.dart';
import '../widgets/class_filter_sheet.dart';
import '../widgets/class_formatters.dart';

/// The Classes tab (design §1): the accent header band with the display
/// title and the calendar/list, search and filter buttons; the sport tabs;
/// one page per sport listing the upcoming classes by day (1A), or the month
/// card and the picked day's timeline (1B). Visible to everyone.
class ClassesScreen extends ConsumerWidget {
  const ClassesScreen({super.key, this.onOpen});

  /// Opens a class; defaults to pushing its detail route.
  final ValueChanged<ClassListing>? onOpen;

  static const listKey = ValueKey<String>('classes-list');
  static const calendarKey = ClassMonthCard.gridKey;
  static const legendKey = ClassMonthCard.legendKey;
  static const dayHeaderKey = ValueKey<String>('classes-calendar-day-header');

  /// A date's heading in a month listed without a picked day (KAN-1102).
  static ValueKey<String> monthDayHeaderKey(DateTime d) => ValueKey<String>(
    'classes-calendar-day-header-${d.year}-${d.month}-${d.day}',
  );
  static const viewToggleKey = ValueKey<String>('classes-view-toggle');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final view = ref.watch(classesViewProvider);
    final sports = ref.watch(classTabSportsProvider).valueOrNull ?? const [];
    final ar = classesArabic(context);
    final open =
        onOpen ??
        (ClassListing c) => context.go(RoutePaths.classDetail(c.classId));
    final calendar = view == ClassesView.calendar;
    return DabblerPage(
      body: ListingScaffold(
        head: DabblerListingHead.accent,
        // Frames 1A–1C: inactive tabs in `--muted`, and the band runs 10
        // below the tab line (`padding: 6px 18px 10px`).
        mutedTabs: true,
        bandBottom: DabblerListingPage.headPaddingBottom,
        header: DabblerPageHeader(
          safeArea: false,
          contentPadding: DabblerPageHeader.listingPadding,
          title: l.classes_title,
          actions: <DabblerPageHeaderAction>[
            DabblerPageHeaderAction(
              icon: calendar ? 'row-vertical' : 'calendar-1',
              semanticLabel: calendar
                  ? l.classes_view_list
                  : l.classes_view_calendar,
              onPressed: () => ref.read(classesViewProvider.notifier).state =
                  calendar ? ClassesView.list : ClassesView.calendar,
            ),
            DabblerPageHeaderAction(
              icon: 'search-normal',
              semanticLabel: l.listing_search,
              onPressed: () => context.push(RoutePaths.socialSearch),
            ),
            DabblerPageHeaderAction(
              icon: 'filter',
              semanticLabel: l.listing_filters,
              onPressed: () => showClassFilterSheet(context, ref),
            ),
          ],
        ),
        tabs: <DabblerTabItem>[
          DabblerTabItem(id: 'all', label: l.classes_all_sports),
          for (final s in sports) DabblerTabItem(id: s.id, label: s.name(ar)),
        ],
        filters: classFilterRail(context, ref, sports),
        clearAllLabel: l.listing_clear_all,
        onClearAll: () => resetClassFilters(ref),
        pages: <Widget>[
          _ClassesPage(sportId: null, open: open),
          for (final s in sports) _ClassesPage(sportId: s.id, open: open),
        ],
      ),
    );
  }
}

/// One sport's page: the list (1A) or the calendar (1B).
class _ClassesPage extends ConsumerWidget {
  const _ClassesPage({required this.sportId, required this.open});

  final String? sportId;
  final ValueChanged<ClassListing> open;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(classListProvider);
    final now = ref.watch(classesNowProvider)();
    final today = DateTime(now.year, now.month, now.day);
    final view = ref.watch(classesViewProvider);
    final bottom = ShellOverlayInset.of(context);
    final padding = EdgeInsetsDirectional.only(
      start: DabblerSpacing.space6,
      end: DabblerSpacing.space6,
      top: DabblerSpacing.space1,
      bottom: DabblerSpacing.space8 + bottom,
    );
    return async.when(
      loading: () => const Center(child: DabblerSpinner()),
      error: (_, __) => ListView(
        padding: padding,
        children: <Widget>[
          DabblerEmptyState.error(
            title: l.classes_load_failed,
            retryLabel: l.classes_retry,
            onRetry: () => ref.invalidate(classListProvider),
          ),
        ],
      ),
      data: (all) {
        final rows = <ClassListing>[
          for (final r in all)
            if ((sportId == null || r.sport.id == sportId) &&
                classPassesFilters(ref, r))
              r,
        ];
        final children = view == ClassesView.calendar
            ? _calendar(context, ref, rows, today)
            : _list(context, ref, rows, now);
        return ListView(
          key: ClassesScreen.listKey,
          padding: padding,
          children: children,
        );
      },
    );
  }

  List<Widget> _list(
    BuildContext context,
    WidgetRef ref,
    List<ClassListing> rows,
    DateTime now,
  ) {
    if (rows.isEmpty) {
      return <Widget>[
        const DabblerGap.v(DabblerSpacing.space11),
        const _Empty(),
      ];
    }
    final groups = <DateTime, List<ClassListing>>{};
    for (final r in rows) {
      final d = DateTime(r.startAt.year, r.startAt.month, r.startAt.day);
      (groups[d] ??= <ClassListing>[]).add(r);
    }
    return <Widget>[
      for (final e in groups.entries) ...<Widget>[
        Padding(
          // `margin-top:4px` on a day heading, then `gap:12px` (1A): a later
          // heading sits 12 + 4 under the card above it, whose own bottom
          // padding is the 12.
          padding: const EdgeInsetsDirectional.only(
            top: DabblerSpacing.space1 + DabblerSizing.borderDefault,
            bottom: DabblerSpacing.space4,
          ),
          child: DabblerText(
            classDayHeading(context, e.key, now),
            style: DabblerType.displayLabel,
          ),
        ),
        for (final c in e.value)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              bottom: DabblerSpacing.space4,
            ),
            child: _ListCard(item: c, onTap: () => open(c)),
          ),
      ],
    ];
  }

  List<Widget> _calendar(
    BuildContext context,
    WidgetRef ref,
    List<ClassListing> rows,
    DateTime today,
  ) {
    final l = AppLocalizations.of(context);
    final month = ref.watch(classesMonthProvider);
    final picked = ref.watch(classesCalendarDayProvider);
    final day =
        picked ??
        (today.year == month.year && today.month == month.month ? today : null);
    // KAN-1102: with no day picked (another month), the month's sessions
    // are grouped by date, each under the same heading the picked day shows.
    final groups = <DateTime, List<ClassListing>>{};
    for (final r in rows) {
      final d = DateTime(r.startAt.year, r.startAt.month, r.startAt.day);
      final keep = day == null
          ? d.year == month.year && d.month == month.month
          : _sameDay(d, day);
      if (keep) (groups[d] ??= <ClassListing>[]).add(r);
    }
    return <Widget>[
      ClassMonthCard(
        month: month,
        today: today,
        selected: day,
        rows: rows,
        onSelect: (d) =>
            ref.read(classesCalendarDayProvider.notifier).state = d,
        onMonthChanged: (m) {
          ref.read(classesMonthProvider.notifier).state = m;
          ref.read(classesCalendarDayProvider.notifier).state = null;
        },
      ),
      const DabblerGap.v(DabblerSpacing.space6),
      if (day != null && groups.isEmpty)
        _dayHeader(context, l, day, const [], picked: true),
      if (groups.isEmpty)
        const _Empty()
      else
        for (final e in groups.entries) ...<Widget>[
          _dayHeader(context, l, e.key, e.value, picked: day != null),
          for (final c in e.value)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                bottom: DabblerSpacing.space4,
              ),
              child: ClassTimelineRow(item: c, onTap: () => open(c)),
            ),
        ],
    ];
  }

  /// The day heading of 1B: the date, then the count and the booked count.
  Widget _dayHeader(
    BuildContext context,
    AppLocalizations l,
    DateTime day,
    List<ClassListing> dayRows, {
    required bool picked,
  }) {
    final bookedOn = dayRows
        .where((r) => r.myStatus == ClassMyStatus.booked)
        .length;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: DabblerSpacing.space4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: <Widget>[
          Expanded(
            child: DabblerText(
              classDay(context, day),
              style: DabblerType.title3,
            ),
          ),
          DabblerText(
            key: picked
                ? ClassesScreen.dayHeaderKey
                : ClassesScreen.monthDayHeaderKey(day),
            [
              l.classes_day_count(dayRows.length),
              if (bookedOn > 0) l.classes_day_booked(bookedOn),
            ].join(' · '),
            style: DabblerType.caption1,
            weight: DabblerTextWeight.semibold,
            tone: DabblerTextTone.tertiary,
          ),
        ],
      ),
    );
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

/// 1C: "No classes yet" in the listing's empty card: a plain well, the copy
/// on one line in `--muted`, and Clear filters, which the frame always
/// shows.
class _Empty extends ConsumerWidget {
  const _Empty();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return DabblerEmptyState(
      size: DabblerEmptyStateSize.listing,
      plainWell: true,
      icon: 'calendar-tick',
      title: l.classes_empty_title,
      text: l.classes_empty_body,
      action: DabblerButton(
        label: l.classes_clear_filters,
        size: DabblerButtonSize.medium,
        onPressed: () {
          resetClassFilters(ref);
          ref.read(classesCalendarDayProvider.notifier).state = null;
        },
      ),
    );
  }
}

/// A list card; a waitlisted row the list RPC sent without its place reads
/// the place from the class itself (KAN-1093 D7).
class _ListCard extends ConsumerWidget {
  const _ListCard({required this.item, required this.onTap});

  final ClassListing item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final needs =
        item.myStatus == ClassMyStatus.waitlisted &&
        item.myWaitlistPosition == null;
    final position = needs
        ? ref
              .watch(classDetailProvider(item.classId))
              .valueOrNull
              ?.myWaitlistPosition
        : null;
    return ClassCard(item: item, onTap: onTap, waitlistPosition: position);
  }
}
