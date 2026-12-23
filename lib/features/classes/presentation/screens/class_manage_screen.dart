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
import '../widgets/class_formatters.dart';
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
      (f) => classToast(context, classErrorText(l, f)),
      (_) => classToast(context, l.classes_toast_cancelled, error: false),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final roster = ref.watch(classRosterProvider(widget.classId)).valueOrNull;
    final detail = ref.watch(classDetailProvider(widget.classId)).valueOrNull;
    return DabblerPage(
      topBar: DabblerNavigationTopBar.titled(
        title: l.classes_manage_class,
        backLabel: AppLocalizations.of(context).auth_back,
        onBack: () => backOrTab(context),
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(DabblerSpacing.space6),
        children: <Widget>[
          if (roster != null) ...<Widget>[
            DabblerText(
              l.classes_partner_view,
              style: DabblerType.footnote,
              tone: DabblerTextTone.secondary,
            ),
            DabblerText(roster.title, style: DabblerType.title2),
            DabblerText(
              '${classDay(context, roster.startAt)} · '
              '${classTime(context, roster.startAt)}',
              style: DabblerType.subheadline,
              tone: DabblerTextTone.secondary,
            ),
            if (roster.isCancelled) ...<Widget>[
              const DabblerGap.v(DabblerSpacing.space3),
              DabblerBanner(
                tone: DabblerBannerTone.error,
                title: l.classes_cancelled_title,
                message: roster.cancelReason,
              ),
            ],
            const DabblerGap.v(DabblerSpacing.space5),
          ],
          ClassRosterView(classId: widget.classId),
          const DabblerGap.v(DabblerSpacing.space6),
          if (detail?.conversationId != null)
            DabblerButton(
              label: l.classes_message_group,
              icon: 'sms',
              tone: DabblerButtonTone.outlined,
              fullWidth: true,
              onPressed: () => openClassChat(context, detail!.conversationId!),
            ),
          if (roster != null && !roster.isCancelled) ...<Widget>[
            const DabblerGap.v(DabblerSpacing.space3),
            DabblerButton(
              key: ClassManageScreen.editKey,
              label: l.classes_edit,
              icon: 'edit',
              tone: DabblerButtonTone.outlined,
              fullWidth: true,
              disabled: _busy,
              onPressed: () => context.go(RoutePaths.classEdit(widget.classId)),
            ),
            const DabblerGap.v(DabblerSpacing.space3),
            DabblerButton(
              key: ClassManageScreen.cancelKey,
              label: l.classes_cancel_class,
              tone: DabblerButtonTone.destructive,
              fullWidth: true,
              disabled: _busy,
              onPressed: () => _cancel(roster),
            ),
          ],
        ],
      ),
    );
  }
}

/// Partner view of a course: pick a session to see its roster, Message
/// group and Cancel course.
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
  bool _busy = false;

  Future<void> _cancel(CourseDetail c) async {
    final l = AppLocalizations.of(context);
    final choice = await showClassCancelSheet(
      context: context,
      title: l.classes_cancel_course_title,
      description: l.classes_cancel_course_body,
      confirmLabel: l.classes_cancel_course,
      keepLabel: l.classes_keep_course,
    );
    if (choice == null || !mounted) return;
    setState(() => _busy = true);
    final res = await ref
        .read(classActionsProvider)
        .cancelCourse(c.courseId, choice.reason);
    if (!mounted) return;
    setState(() => _busy = false);
    res.fold(
      (f) => classToast(context, classErrorText(l, f)),
      (_) => classToast(context, l.classes_toast_cancelled, error: false),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(courseDetailProvider(widget.courseId));
    final now = ref.watch(classesNowProvider)();
    return DabblerPage(
      topBar: DabblerNavigationTopBar.titled(
        title: l.classes_manage_course,
        backLabel: AppLocalizations.of(context).auth_back,
        onBack: () => backOrTab(context),
      ),
      body: async.when(
        loading: () => const Center(child: DabblerSpinner()),
        error: (_, __) => Center(
          child: DabblerEmptyState.error(
            title: l.classes_err_generic,
            retryLabel: l.classes_retry,
            onRetry: () =>
                ref.invalidate(courseDetailProvider(widget.courseId)),
          ),
        ),
        data: (c) {
          final picked =
              _picked ??
              c.nextSession(now)?.classId ??
              (c.sessions.isEmpty ? null : c.sessions.first.classId);
          ClassDetail? session;
          for (final s in c.sessions) {
            if (s.classId == picked) session = s;
          }
          return ListView(
            padding: const EdgeInsetsDirectional.all(DabblerSpacing.space6),
            children: <Widget>[
              DabblerText(
                l.classes_partner_view,
                style: DabblerType.footnote,
                tone: DabblerTextTone.secondary,
              ),
              DabblerText(c.title, style: DabblerType.title2),
              DabblerText(
                '${classModeLabel(l, c.bookingMode)} · '
                '${l.classes_enrolled_left(_enrolled(c, now), _left(c, now))}',
                style: DabblerType.subheadline,
                tone: DabblerTextTone.secondary,
              ),
              if (c.isCancelled) ...<Widget>[
                const DabblerGap.v(DabblerSpacing.space3),
                DabblerBanner(
                  tone: DabblerBannerTone.error,
                  title: l.classes_course_cancelled,
                  message: c.cancelReason,
                ),
              ],
              const DabblerGap.v(DabblerSpacing.space4),
              DabblerSection(
                title: l.classes_sessions_roster,
                children: <Widget>[
                  Wrap(
                    spacing: DabblerSpacing.space2,
                    runSpacing: DabblerSpacing.space2,
                    children: <Widget>[
                      for (final s in c.sessions)
                        DabblerChip(
                          key: CourseManageScreen.sessionKey(s.classId),
                          label:
                              '${s.sessionIndex ?? ''} · '
                              '${classShortDay(context, s.startAt)}',
                          selected: s.classId == picked,
                          onTap: () => setState(() => _picked = s.classId),
                        ),
                    ],
                  ),
                ],
              ),
              if (session != null) ...<Widget>[
                const DabblerGap.v(DabblerSpacing.space4),
                DabblerText(
                  l.classes_session_label(
                    session.sessionIndex ?? 0,
                    classDay(context, session.startAt),
                  ),
                  style: DabblerType.headline,
                ),
                const DabblerGap.v(DabblerSpacing.space3),
                ClassRosterView(
                  key: ValueKey<String>(session.classId),
                  classId: session.classId,
                ),
              ],
              const DabblerGap.v(DabblerSpacing.space6),
              if (c.conversationId != null)
                DabblerButton(
                  label: l.classes_message_group,
                  icon: 'sms',
                  tone: DabblerButtonTone.outlined,
                  fullWidth: true,
                  onPressed: () => openClassChat(context, c.conversationId!),
                ),
              if (!c.isCancelled) ...<Widget>[
                const DabblerGap.v(DabblerSpacing.space3),
                DabblerButton(
                  key: CourseManageScreen.editKey,
                  label: l.classes_edit,
                  icon: 'edit',
                  tone: DabblerButtonTone.outlined,
                  fullWidth: true,
                  disabled: _busy,
                  onPressed: () =>
                      context.go(RoutePaths.courseEdit(c.courseId)),
                ),
                const DabblerGap.v(DabblerSpacing.space3),
                DabblerButton(
                  label: l.classes_cancel_course,
                  tone: DabblerButtonTone.destructive,
                  fullWidth: true,
                  disabled: _busy,
                  onPressed: () => _cancel(c),
                ),
              ],
            ],
          );
        },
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
