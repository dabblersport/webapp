import 'package:dabbler/core/errors/error_text.dart';
import 'package:dabbler/widgets/load_error.dart';
import 'package:dabbler/core/navigation/back_or_tab.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/class_models.dart';
import '../providers/classes_providers.dart';
import '../widgets/class_cancel_sheet.dart';
import '../widgets/class_detail_parts.dart';
import '../widgets/class_form_parts.dart';
import '../widgets/class_formatters.dart';
import '../widgets/class_frame_metrics.dart';
import '../widgets/class_manage_parts.dart';
import '../widgets/class_roster_view.dart';

/// Partner view of one class (KAN-1086, design §5): counts, roster with a
/// Paid toggle, waitlist with Promote, Message group and Cancel with a
/// reason.
class ClassManageScreen extends ConsumerStatefulWidget {
  const ClassManageScreen({super.key, required this.classId});

  final String classId;

  static const cancelKey = ValueKey<String>('class-manage-cancel');
  static const editKey = ValueKey<String>('class-manage-edit');

  @override
  ConsumerState<ClassManageScreen> createState() => _ClassManageScreenState();
}

class _ClassManageScreenState extends ConsumerState<ClassManageScreen> {
  bool _busy = false;

  /// The pinned action bar: toasts sit above it, not over it (7D).
  final GlobalKey _barKey = GlobalKey();

  Future<void> _cancel(ClassRoster r) async {
    final l = AppLocalizations.of(context);
    final choice = await showClassCancelSheet(
      context: context,
      title: l.classes_cancel_title,
      description: l.classes_cancel_body(r.bookedCount, r.waitlistCount),
      confirmLabel: l.classes_cancel_class,
    );
    if (choice == null || !mounted) return;
    setState(() => _busy = true);
    final res = await ref
        .read(classActionsProvider)
        .cancelClass(widget.classId, choice.reason, courseId: r.courseId);
    if (!mounted) return;
    setState(() => _busy = false);
    res.fold(
      (f) => classToast(context, classErrorText(l, f), above: _barKey),
      (_) => classToast(
        context,
        l.classes_toast_cancelled,
        error: false,
        above: _barKey,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final roster = ref.watch(classRosterProvider(widget.classId)).valueOrNull;
    final detail = ref.watch(classDetailProvider(widget.classId)).valueOrNull;
    final courseId = detail?.courseId;
    final free = courseId == null
        ? detail?.priceAed == 0
        : ref.watch(courseDetailProvider(courseId)).valueOrNull?.isFree ??
              false;
    final live = roster != null && !roster.isCancelled;
    return DabblerDrawnType(
      child: DabblerPageLayout(
        type: DabblerPageType.details,
        topBar: ClassManageBand(
          title: l.classes_manage_class,
          heading: roster?.title,
          sub: roster == null
              ? null
              : '${classDay(context, roster.startAt)} · '
                    '${classTime(context, roster.startAt)}',
          stats: roster == null
              ? null
              : <(String, String)>[
                  (
                    '${roster.bookedCount}/${roster.capacity}',
                    l.classes_stat_booked,
                  ),
                  if (!free)
                    (
                      '${roster.paidCount}/${roster.bookedCount}',
                      l.classes_stat_paid,
                    ),
                  ('${roster.waitlistCount}', l.classes_stat_waitlist),
                ],
        ),
        bottomBar: ClassManageActions(
          key: _barKey,
          editKey: ClassManageScreen.editKey,
          cancelKey: ClassManageScreen.cancelKey,
          busy: _busy,
          onEdit: live
              ? () => context.go(RoutePaths.classEdit(widget.classId))
              : null,
          onChat: detail?.conversationId == null
              ? null
              : () => openClassChat(context, detail!.conversationId!),
          cancelLabel: l.classes_cancel_class,
          onCancel: live ? () => _cancel(roster) : null,
        ),
        child: ListView(
          padding: const EdgeInsetsDirectional.only(
            start: DabblerSpacing.space6,
            end: DabblerSpacing.space6,
            top: DabblerSpacing.space4,
            bottom: DabblerSpacing.space8,
          ),
          children: <Widget>[
            if (roster != null && roster.isCancelled) ...<Widget>[
              DabblerBanner(
                tone: DabblerBannerTone.error,
                title: l.classes_cancelled_title,
                message: roster.cancelReason,
              ),
              const DabblerGap.v(DabblerSpacing.space4),
            ],
            ClassRosterView(classId: widget.classId, free: free),
          ],
        ),
      ),
    );
  }
}

/// Partner view of a course (frame 5C): pick a session to see its roster,
/// Edit and Message group. The frame has no Cancel course: a session is
/// cancelled from its own Manage class (5A).
class CourseManageScreen extends ConsumerStatefulWidget {
  const CourseManageScreen({super.key, required this.courseId});

  final String courseId;

  static const editKey = ValueKey<String>('course-manage-edit');

  static ValueKey<String> sessionKey(String classId) =>
      ValueKey<String>('course-session-$classId');

  @override
  ConsumerState<CourseManageScreen> createState() => _CourseManageState();
}

class _CourseManageState extends ConsumerState<CourseManageScreen> {
  String? _picked;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(courseDetailProvider(widget.courseId));
    final now = ref.watch(classesNowProvider)();
    final c = async.valueOrNull;
    final live = c != null && !c.isCancelled;
    return DabblerDrawnType(
      child: DabblerPageLayout(
        type: DabblerPageType.details,
        bottomBar: c == null
            ? null
            : ClassManageActions(
                editKey: CourseManageScreen.editKey,
                busy: false,
                onEdit: live
                    ? () => context.go(RoutePaths.courseEdit(c.courseId))
                    : null,
                onChat: c.conversationId == null
                    ? null
                    : () => openClassChat(context, c.conversationId!),
              ),
        child: async.when(
          skipError: isConnectionError(async.error),
          loading: () => const Center(child: DabblerSpinner()),
          error: (e, _) => Center(
            child: LoadError(
              error: e,
              title: l.classes_err_generic,
              retryLabel: l.classes_retry,
              onRetry: () =>
                  ref.invalidate(courseDetailProvider(widget.courseId)),
            ),
          ),
          data: (c) {
            final colors = DabblerColors.of(context);
            final picked =
                _picked ??
                c.nextSession(now)?.classId ??
                (c.sessions.isEmpty ? null : c.sessions.first.classId);
            ClassDetail? session;
            for (final s in c.sessions) {
              if (s.classId == picked) session = s;
            }
            return ListView(
              padding: const EdgeInsetsDirectional.only(
                top: DabblerSpacing.space6,
                bottom: DabblerSpacing.space8,
              ),
              children: <Widget>[
                Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: DabblerSpacing.space6,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: DabblerSpacing.space4,
                    children: <Widget>[
                      ClassTopRow(
                        title: l.classes_manage_course,
                        backLabel: l.auth_back,
                        onBack: () => backOrTab(context),
                        large: false,
                        trailing: ClassPartnerPill(
                          label: l.classes_partner_view,
                        ),
                      ),
                      DabblerText(c.title, style: DabblerType.title2),
                      Row(
                        spacing: ClassFrame.gapLine,
                        children: <Widget>[
                          ClassPill(
                            label: classModeLabel(l, c.bookingMode),
                            fill: colors.tileInfoTone.surface,
                            ink: colors.tileInfoTone.ink,
                          ),
                          Flexible(
                            child: DabblerText(
                              l.classes_enrolled_left(
                                _enrolled(c, now),
                                _left(c, now),
                              ),
                              style: DabblerType.captionNotif,
                              weight: DabblerTextWeight.semibold,
                              tone: DabblerTextTone.tertiary,
                            ),
                          ),
                        ],
                      ),
                      if (c.isCancelled)
                        DabblerBanner(
                          tone: DabblerBannerTone.error,
                          title: l.classes_course_cancelled,
                          message: c.cancelReason,
                        ),
                      ClassFieldLabel(l.classes_sessions_roster),
                    ],
                  ),
                ),
                const DabblerGap.v(DabblerSpacing.space2),
                DabblerRailArrows(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: DabblerSpacing.space6,
                    ),
                    child: Row(
                      spacing: DabblerSpacing.space2,
                      children: <Widget>[
                        for (final s in c.sessions)
                          ClassSessionChip(
                            key: CourseManageScreen.sessionKey(s.classId),
                            label:
                                '${s.sessionIndex ?? ''} · '
                                '${classShortDay(context, s.startAt)}',
                            selected: s.classId == picked,
                            onTap: () => setState(() => _picked = s.classId),
                          ),
                      ],
                    ),
                  ),
                ),
                if (session != null) ...<Widget>[
                  const DabblerGap.v(DabblerSpacing.space4),
                  Padding(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: DabblerSpacing.space6,
                    ),
                    child: ClassRosterView(
                      key: ValueKey<String>(session.classId),
                      classId: session.classId,
                      free: c.isFree,
                      title: l.classes_session_label(
                        session.sessionIndex ?? 0,
                        classDay(context, session.startAt),
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Booked on the next session (the course's enrolment), as the course page.
int _enrolled(CourseDetail c, DateTime now) =>
    (c.nextSession(now) ?? (c.sessions.isEmpty ? null : c.sessions.first))
        ?.bookedCount ??
    0;

int _left(CourseDetail c, DateTime now) =>
    (c.nextSession(now) ?? (c.sessions.isEmpty ? null : c.sessions.first))
        ?.spotsLeft ??
    0;
