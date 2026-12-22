import 'package:dabbler/core/navigation/back_or_tab.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/class_models.dart';
import '../providers/classes_providers.dart';
import '../widgets/class_detail_parts.dart';
import '../widgets/class_formatters.dart';

/// A course (KAN-1087, design §3): the schedule summary, enrolled and left,
/// the full-course and drop-in prices, the sessions (Done / Next), and the
/// buttons its booking mode allows.
class CourseDetailScreen extends ConsumerStatefulWidget {
  const CourseDetailScreen({super.key, required this.courseId});

  final String courseId;

  static const bookCourseKey = ValueKey<String>('course-book');
  static const dropInKey = ValueKey<String>('course-drop-in');

  @override
  ConsumerState<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends ConsumerState<CourseDetailScreen> {
  bool _busy = false;

  Future<void> _run(Future<String?> Function(AppLocalizations l) body) async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    final msg = await body(l);
    if (!mounted) return;
    setState(() => _busy = false);
    if (msg != null) classToast(context, msg);
  }

  Future<void> _bookCourse() => _run((l) async {
    final r = await ref.read(classActionsProvider).bookCourse(widget.courseId);
    return r.fold((f) => classErrorText(l, f), (o) {
      if (mounted) {
        classToast(
          context,
          o.isWaitlisted
              ? l.classes_toast_waitlisted(o.position ?? 0)
              : l.classes_toast_booked,
          error: false,
        );
      }
      return null;
    });
  });

  Future<void> _leaveCourse() async {
    final l = AppLocalizations.of(context);
    final ok = await showDabblerDialog<bool>(
      context: context,
      builder: (ctx) => DabblerDialog(
        title: l.classes_leave_course,
        description: l.classes_leave_confirm_body,
        destructive: true,
        onClose: () => Navigator.pop(ctx, false),
        secondaryAction: DabblerDialogAction(
          label: l.classes_stay,
          onPressed: () => Navigator.pop(ctx, false),
        ),
        primaryAction: DabblerDialogAction(
          label: l.classes_leave,
          onPressed: () => Navigator.pop(ctx, true),
        ),
      ),
    );
    if (ok != true || !mounted) return;
    await _run((l) async {
      final r = await ref
          .read(classActionsProvider)
          .leaveCourse(widget.courseId);
      return r.fold((f) => classErrorText(l, f), (_) {
        if (mounted) classToast(context, l.classes_toast_left, error: false);
        return null;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(courseDetailProvider(widget.courseId));
    return DabblerPage(
      topBar: DabblerNavigationTopBar.titled(
        title: l.classes_tag_course,
        backLabel: AppLocalizations.of(context).auth_back,
        onBack: () => backOrTab(context),
      ),
      body: async.when(
        loading: () => const Center(child: DabblerSpinner()),
        error: (_, __) => Center(
          child: DabblerEmptyState.error(
            title: l.classes_err_not_found,
            retryLabel: l.classes_retry,
            onRetry: () =>
                ref.invalidate(courseDetailProvider(widget.courseId)),
          ),
        ),
        data: (c) => _body(context, c),
      ),
    );
  }

  Widget _body(BuildContext context, CourseDetail c) {
    final l = AppLocalizations.of(context);
    final now = ref.watch(classesNowProvider)();
    final ar = classesArabic(context);
    final next = c.nextSession(now);
    final first = c.sessions.isEmpty ? null : c.sessions.first;
    final enrolled = next == null ? 0 : next.bookedCount;
    final left = next == null ? 0 : next.spotsLeft;
    final schedule = first == null
        ? null
        : l.classes_schedule_line(
            classWeekdays(context, c.daysOfWeek),
            classTime(context, first.startAt),
            c.durationMinutes,
            l.classes_sessions_count(c.sessionCount),
            classShortDay(context, first.startAt),
          );
    final saving = c.savingAed();
    return ListView(
      padding: const EdgeInsetsDirectional.all(DabblerSpacing.space6),
      children: <Widget>[
        ClassHeader(
          sportName: c.sport.name(ar),
          emoji: c.sport.emoji,
          isCourse: true,
          title: c.title,
          level: c.level,
          subtitle: classModeLabel(l, c.bookingMode),
        ),
        const DabblerGap.v(DabblerSpacing.space5),
        DabblerSection(
          title: l.classes_schedule,
          subtitle: l.classes_enrolled_left(enrolled, left),
          children: <Widget>[
            if (schedule != null)
              DabblerText(schedule, tone: DabblerTextTone.secondary),
          ],
        ),
        const DabblerGap.v(DabblerSpacing.space4),
        ClassInfoRows(
          partnerName: c.partnerName,
          placeLabel: classPlaceLabel(l, c.placeLabel),
          lat: c.pinLat,
          lng: c.pinLng,
        ),
        const DabblerGap.v(DabblerSpacing.space4),
        DabblerSection(
          title: l.classes_prices,
          children: <Widget>[
            DabblerListGroup(
              children: <Widget>[
                if (c.bookingMode.allowsCourse && c.coursePriceAed != null)
                  DabblerListRow(
                    overline: l.classes_full_course,
                    title: classPrice(l, c.coursePriceAed!),
                    subtitle: saving == null
                        ? null
                        : l.classes_save_vs_dropin(classAmount(saving)),
                  ),
                if (c.bookingMode.allowsDropIn && c.dropInPriceAed != null)
                  DabblerListRow(
                    overline: l.classes_drop_in,
                    title: classPrice(l, c.dropInPriceAed!),
                    subtitle: l.classes_per_session,
                  ),
              ],
            ),
            const DabblerGap.v(DabblerSpacing.space2),
            DabblerText(
              '${l.classes_pay_at_venue} · ${l.classes_pay_at_venue_note}',
              style: DabblerType.footnote,
              tone: DabblerTextTone.secondary,
            ),
          ],
        ),
        const DabblerGap.v(DabblerSpacing.space4),
        DabblerSection(
          title: l.classes_sessions,
          subtitle: l.classes_sessions_count(c.sessions.length),
          children: <Widget>[
            DabblerListGroup(
              children: <Widget>[
                for (final s in c.sessions)
                  DabblerListRow(
                    title:
                        '${s.sessionIndex ?? ''} · ${classDay(context, s.startAt)}',
                    subtitle: classTime(context, s.startAt),
                    trailing: _sessionTag(l, s, next),
                    showChevron: true,
                    onTap: () =>
                        context.push(RoutePaths.classDetail(s.classId)),
                  ),
              ],
            ),
          ],
        ),
        if (c.description != null) ...<Widget>[
          const DabblerGap.v(DabblerSpacing.space4),
          DabblerSection(
            title: l.classes_about,
            children: <Widget>[
              DabblerText(c.description!, tone: DabblerTextTone.secondary),
            ],
          ),
        ],
        const DabblerGap.v(DabblerSpacing.space6),
        ..._actions(context, c, next),
      ],
    );
  }

  Widget? _sessionTag(AppLocalizations l, ClassDetail s, ClassDetail? next) {
    final now = ref.read(classesNowProvider)();
    if (s.isCancelled) {
      return DabblerChip(label: l.classes_status_cancelled, tag: true);
    }
    if (s.endAt.isBefore(now)) {
      return DabblerChip(label: l.classes_session_done, tag: true);
    }
    if (next != null && s.classId == next.classId) {
      return DabblerChip(label: l.classes_session_next, tag: true, dot: true);
    }
    return null;
  }

  List<Widget> _actions(
    BuildContext context,
    CourseDetail c,
    ClassDetail? next,
  ) {
    final l = AppLocalizations.of(context);
    void dropIn() {
      if (next != null) context.push(RoutePaths.classDetail(next.classId));
    }

    if (c.isCancelled) {
      return <Widget>[
        DabblerBanner(
          tone: DabblerBannerTone.error,
          title: l.classes_course_cancelled,
          message: c.cancelReason,
        ),
        if (!c.isOwner) ...<Widget>[
          const DabblerGap.v(DabblerSpacing.space3),
          DabblerButton(
            label: l.classes_find_another,
            tone: DabblerButtonTone.outlined,
            fullWidth: true,
            onPressed: () => context.go(RoutePaths.classes),
          ),
        ],
      ];
    }
    if (c.isOwner) {
      return <Widget>[
        DabblerButton(
          label: l.classes_manage_course,
          fullWidth: true,
          onPressed: () => context.go(RoutePaths.courseManage(c.courseId)),
        ),
        if (c.conversationId != null) ...<Widget>[
          const DabblerGap.v(DabblerSpacing.space3),
          DabblerButton(
            label: l.classes_open_chat,
            icon: 'sms',
            tone: DabblerButtonTone.outlined,
            fullWidth: true,
            onPressed: () => openClassChat(context, c.conversationId!),
          ),
        ],
      ];
    }
    if (c.myCourseBooked) {
      return <Widget>[
        DabblerBanner(
          tone: DabblerBannerTone.success,
          title: l.classes_course_booked,
        ),
        const DabblerGap.v(DabblerSpacing.space3),
        if (c.conversationId != null) ...<Widget>[
          DabblerButton(
            label: l.classes_open_chat,
            icon: 'sms',
            tone: DabblerButtonTone.outlined,
            fullWidth: true,
            onPressed: () => openClassChat(context, c.conversationId!),
          ),
          const DabblerGap.v(DabblerSpacing.space3),
        ],
        DabblerButton(
          label: l.classes_leave_course,
          tone: DabblerButtonTone.destructive,
          fullWidth: true,
          loading: _busy,
          disabled: _busy,
          onPressed: _leaveCourse,
        ),
      ];
    }
    return <Widget>[
      if (c.bookingMode.allowsCourse)
        DabblerButton(
          key: CourseDetailScreen.bookCourseKey,
          label: l.classes_book_course,
          fullWidth: true,
          loading: _busy,
          disabled: _busy || next == null,
          onPressed: _bookCourse,
        ),
      if (c.bookingMode == CourseBookingMode.both)
        const DabblerGap.v(DabblerSpacing.space3),
      if (c.bookingMode.allowsDropIn)
        DabblerButton(
          key: CourseDetailScreen.dropInKey,
          label: l.classes_drop_in_session,
          tone: c.bookingMode.allowsCourse
              ? DabblerButtonTone.outlined
              : DabblerButtonTone.primary,
          fullWidth: true,
          disabled: next == null,
          onPressed: dropIn,
        ),
    ];
  }
}
