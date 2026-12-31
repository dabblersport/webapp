import 'package:dabbler/features/classes/presentation/widgets/class_tags.dart';
import 'package:dabbler/widgets/load_error.dart';
import 'dart:math' as math;

import 'package:dabbler/core/feedback/shell_action_area_host.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_scaffold.dart';
import 'package:dabbler/features/location/presentation/active_location_label.dart';
import 'package:dabbler/features/location/presentation/set_location_when_denied.dart';
import 'package:dabbler/features/location/presentation/widgets/home_location_picker_sheet.dart';
import 'package:dabbler/features/location/providers/active_location_provider.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/class_models.dart';
import '../providers/class_history_providers.dart';
import '../providers/classes_providers.dart';
import '../widgets/class_calendar_view.dart';
import '../widgets/class_card.dart';
import '../widgets/class_empty_state.dart';
import '../widgets/class_filter_sheet.dart';
import '../widgets/class_formatters.dart';
import '../widgets/class_upcoming_row.dart';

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
    final loc = ref.watch(activeLocationProvider).valueOrNull;
    return SetLocationWhenDenied(
      // The frames write one size for both scripts.
      child: DabblerDrawnType(
        child: DabblerPage(
          body: ListingScaffold(
            head: DabblerListingHead.accent,
            // Frames 1A–1C: inactive tabs in `--muted`; the band ends at the tab
            // line (`padding: 6px 18px 0`).
            mutedTabs: true,
            header: DabblerPageHeader(
              safeArea: false,
              contentPadding: DabblerPageHeader.classesPadding,
              title: l.classes_title,
              titleStyle: DabblerType.displayPage,
              locationLabel: activeLocationLabel(l, loc),
              onLocationPressed: () => activeLocationNeedsManualChange(loc)
                  ? showSetLocationDrawer(context)
                  : HomeLocationPickerSheet.show(context),
              actions: <DabblerPageHeaderAction>[
                // KAN-1116: past classes.
                DabblerPageHeaderAction(
                  icon: 'clock',
                  semanticLabel: l.classes_history,
                  onPressed: () => context.go(RoutePaths.classHistory),
                ),
                DabblerPageHeaderAction(
                  icon: calendar ? 'row-vertical' : 'calendar-1',
                  semanticLabel: calendar
                      ? l.classes_view_list
                      : l.classes_view_calendar,
                  onPressed: () =>
                      ref.read(classesViewProvider.notifier).state = calendar
                      ? ClassesView.list
                      : ClassesView.calendar,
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
              for (final s in sports)
                DabblerTabItem(id: s.id, label: classSportChip(l, s, ar)),
            ],
            filters: classFilterRail(context, ref, sports),
            clearAllLabel: l.listing_clear_all,
            onClearAll: () => resetClassFilters(ref),
            pages: <Widget>[
              _ClassesPage(sport: null, open: open),
              for (final s in sports) _ClassesPage(sport: s, open: open),
            ],
          ),
        ),
      ),
    );
  }
}

/// One sport's page: the list (1A) or the calendar (1B).
class _ClassesPage extends ConsumerWidget {
  const _ClassesPage({required this.sport, required this.open});

  /// Null on the All tab.
  final ClassSport? sport;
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
      // `padding:18px 18px 150px` (1A, 1B).
      top: DabblerClassFrame.contentTop,
      // The last card brings its own 12; a taller bar still clears.
      bottom: math.max(
        DabblerClassFrame.contentBottom - DabblerSpacing.space4,
        DabblerSpacing.space8 + bottom,
      ),
    );
    return async.when(
      loading: () => const Center(child: DabblerSpinner()),
      error: (e, _) => ListView(
        padding: padding,
        children: <Widget>[
          LoadError(
            error: e,
            title: l.classes_load_failed,
            retryLabel: l.classes_retry,
            onRetry: () => ref
              ..invalidate(classUpcomingProvider)
              ..invalidate(classListProvider),
          ),
        ],
      ),
      data: (all) {
        // KAN-1116: the viewer's own coming classes lead the list, not the
        // calendar, and leave the days under them (1A). The filters narrow the
        // list, not the viewer's own classes; the tab does.
        final own = ref.watch(classMyUpcomingProvider);
        if (view == ClassesView.list && own.isLoading && !own.hasValue) {
          return const Center(child: DabblerSpinner());
        }
        // A failed read leaves the row out and the list as it is.
        final mine = <ClassUpcomingItem>[
          if (view == ClassesView.list)
            for (final u in own.valueOrNull ?? const <ClassUpcomingItem>[])
              if (sport == null || u.row.sport.id == sport!.id) u,
        ];
        final mineIds = <String>{for (final u in mine) u.row.classId};
        final passing = <ClassListing>[
          for (final r in all)
            if (_ofSport(r) && classPassesFilters(ref, r)) r,
        ];
        final rows = <ClassListing>[
          for (final r in passing)
            if (!mineIds.contains(r.classId)) r,
        ];
        // Nothing under the row when every listed class is the viewer's own.
        final empty = passing.isEmpty && view == ClassesView.list
            ? _emptyKind(ref, calendar: false)
            : null;
        if (empty != null && mine.isEmpty) {
          return ClassesEmptyPage(
            key: ClassesScreen.listKey,
            kind: empty,
            sport: sport,
          );
        }
        return DabblerCardGridBuilder(
          builder: (context, columns) {
            final children = view == ClassesView.calendar
                ? _calendar(context, ref, rows, today)
                : empty != null
                ? <Widget>[ClassesEmpty(kind: empty, sport: sport)]
                : _list(context, ref, rows, now, columns);
            // The viewer's own row is left out when it did not load; it comes
            // back with the connection.
            return ReloadWhenBack(
              error: own.error,
              onReload: () => ref
                ..invalidate(myClassesProvider)
                ..invalidate(classMyUpcomingProvider),
              child: ListView(
                key: ClassesScreen.listKey,
                padding: EdgeInsetsDirectional.only(
                  top: padding.top,
                  bottom: padding.bottom,
                ),
                children: <Widget>[
                  if (mine.isNotEmpty) ...<Widget>[
                    ClassUpcomingRow(items: mine, now: now),
                    const DabblerGap.v(DabblerSpacing.space4),
                  ],
                  if (view == ClassesView.calendar &&
                      DabblerWindowSize.of(context).isWide)
                    ClassCalendarBeside(
                      month: _inGutter(children.first),
                      day: children
                          .skip(_calendarDayFrom)
                          .map(_inGutter)
                          .toList(),
                    )
                  else
                    for (final c in children) _inGutter(c),
                ],
              ),
            );
          },
        );
      },
    );
  }

  /// An empty answer runs edge to edge and brings its own gutter.
  static Widget _inGutter(Widget c) =>
      c is ClassesEmpty || c is ClassCalendarEmpty
      ? c
      : Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: DabblerSpacing.space6,
          ),
          child: c,
        );

  bool _ofSport(ClassListing r) => sport == null || r.sport.id == sport!.id;

  /// Why this page has nothing to show (KAN-1103).
  ClassEmptyKind _emptyKind(WidgetRef ref, {required bool calendar}) {
    final upcoming = ref.watch(classUpcomingProvider);
    final mine = upcoming.valueOrNull?.where(_ofSport).toList();
    return classEmptyKind(
      loading: upcoming.isLoading,
      hasUpcoming: mine?.isNotEmpty,
      // The sport filter is the server's in the list; here it is checked too.
      hasMatching: mine?.any(
        (r) => classPassesFilters(ref, r) && classPassesSportFilter(ref, r),
      ),
      filtersActive: classFiltersActive(ref),
      calendar: calendar,
    );
  }

  List<Widget> _list(
    BuildContext context,
    WidgetRef ref,
    List<ClassListing> rows,
    DateTime now,
    int columns,
  ) {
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
            top: DabblerClassFrame.dayHeadingTop,
            bottom: DabblerSpacing.space4,
          ),
          child: DabblerText(
            classDayHeading(context, e.key, now),
            style: DabblerType.displayLabel,
          ),
        ),
        for (final row in DabblerCardGrid.rows(
          columns: columns,
          cards: <Widget>[
            for (final c in e.value) _ListCard(item: c, onTap: () => open(c)),
          ],
        ))
          Padding(
            padding: const EdgeInsetsDirectional.only(
              bottom: DabblerSpacing.space4,
            ),
            child: row,
          ),
      ],
    ];
  }

  /// Where the chosen day starts in [_calendar]: after the month card and the
  /// gap under it.
  static const int _calendarDayFrom = 2;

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
    final empty = groups.isEmpty ? _emptyKind(ref, calendar: true) : null;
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
      // `gap:12px`.
      const DabblerGap.v(DabblerSpacing.space4),
      if (empty == ClassEmptyKind.calendar) ...<Widget>[
        if (day != null) _dayHeader(context, l, day, const [], picked: true),
        ClassCalendarEmpty(
          day: day != null,
          sport: sport,
          onSeeNext: day == null ? null : _seeNext(ref, day),
        ),
      ] else if (empty != null)
        ClassesEmpty(kind: empty, sport: sport)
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

  /// Picks the next day after [day] with a class of this tab that the filters
  /// let through, else the nearest one from today, turning to its month. Null
  /// when no coming class is known.
  VoidCallback? _seeNext(WidgetRef ref, DateTime day) {
    DateTime? first;
    DateTime? after;
    for (final r
        in ref.watch(classUpcomingProvider).valueOrNull ??
            const <ClassListing>[]) {
      // The calendar does not list a cancelled class.
      if (r.isCancelled ||
          !_ofSport(r) ||
          !classPassesFilters(ref, r) ||
          !classPassesSportFilter(ref, r)) {
        continue;
      }
      final d = DateTime(r.startAt.year, r.startAt.month, r.startAt.day);
      if (first == null || d.isBefore(first)) first = d;
      if (d.isAfter(day) && (after == null || d.isBefore(after))) after = d;
    }
    final next = after ?? first;
    if (next == null) return null;
    return () {
      ref.read(classesMonthProvider.notifier).state = DateTime(
        next.year,
        next.month,
      );
      ref.read(classesCalendarDayProvider.notifier).state = next;
    };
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
            style: DabblerType.captionNotif,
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
