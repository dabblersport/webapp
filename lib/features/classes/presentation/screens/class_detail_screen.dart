import 'package:dabbler/core/navigation/back_or_tab.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/class_models.dart';
import '../providers/classes_providers.dart';
import '../widgets/class_action.dart';
import '../widgets/class_detail_parts.dart';
import '../widgets/class_formatters.dart';

/// One class, for the player (KAN-1087, design §2): "Session 3 of 8" with
/// View course, the coach, time, place, price, players booked, About, and one
/// primary action by state. The partner's own class shows Manage.
class ClassDetailScreen extends ConsumerStatefulWidget {
  const ClassDetailScreen({super.key, required this.classId});

  final String classId;

  static const actionKey = ValueKey<String>('class-primary-action');

  @override
  ConsumerState<ClassDetailScreen> createState() => _ClassDetailScreenState();
}

class _ClassDetailScreenState extends ConsumerState<ClassDetailScreen> {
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

  Future<void> _book(ClassDetail c) => _run((l) async {
    final r = await ref
        .read(classActionsProvider)
        .bookClass(c.classId, courseId: c.courseId);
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

  Future<void> _leave(ClassDetail c, {required bool waitlist}) async {
    final l = AppLocalizations.of(context);
    if (!waitlist) {
      final ok = await showDabblerDialog<bool>(
        context: context,
        builder: (ctx) => DabblerDialog(
          title: l.classes_leave_confirm_title,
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
    }
    await _run((l) async {
      final r = await ref
          .read(classActionsProvider)
          .leaveClass(c.classId, courseId: c.courseId);
      return r.fold((f) => classErrorText(l, f), (_) {
        if (mounted) classToast(context, l.classes_toast_left, error: false);
        return null;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(classDetailProvider(widget.classId));
    return DabblerPage(
      topBar: DabblerNavigationTopBar.titled(
        title: l.classes_tag_class,
        backLabel: AppLocalizations.of(context).auth_back,
        onBack: () => backOrTab(context),
      ),
      body: async.when(
        loading: () => const Center(child: DabblerSpinner()),
        error: (e, _) => Center(
          child: DabblerEmptyState.error(
            title: l.classes_err_not_found,
            retryLabel: l.classes_retry,
            onRetry: () => ref.invalidate(classDetailProvider(widget.classId)),
          ),
        ),
        data: (c) => _body(context, c),
      ),
    );
  }

  Widget _body(BuildContext context, ClassDetail c) {
    final l = AppLocalizations.of(context);
    final now = ref.watch(classesNowProvider)();
    final course = c.courseId == null
        ? null
        : ref.watch(courseDetailProvider(c.courseId!)).valueOrNull;
    final ar = classesArabic(context);
    final price = c.priceAed ?? course?.dropInPriceAed;
    final minutes = c.duration.inMinutes;
    return ListView(
      padding: const EdgeInsetsDirectional.all(DabblerSpacing.space6),
      children: <Widget>[
        ClassHeader(
          sportName: c.sport.name(ar),
          emoji: c.sport.emoji,
          isCourse: c.courseId != null,
          title: c.title,
          level: c.level,
          subtitle: c.courseId != null && course != null
              ? l.classes_session_of(c.sessionIndex ?? 1, course.sessionCount)
              : null,
        ),
        if (c.courseId != null) ...<Widget>[
          const DabblerGap.v(DabblerSpacing.space2),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: DabblerTextLink(
              label: l.classes_view_course,
              onPressed: () =>
                  context.push(RoutePaths.courseDetail(c.courseId!)),
            ),
          ),
        ],
        const DabblerGap.v(DabblerSpacing.space5),
        ClassInfoRows(
          partnerName: c.partnerName,
          when:
              '${classDay(context, c.startAt)} · ${classTime(context, c.startAt)}'
              ' · ${l.classes_duration_min(minutes)}',
          placeLabel: classPlaceLabel(l, c.placeLabel),
          lat: c.pinLat,
          lng: c.pinLng,
          price: price == null ? null : classPrice(l, price),
          priceCaption: l.classes_per_session,
        ),
        const DabblerGap.v(DabblerSpacing.space5),
        DabblerSection(
          title: l.classes_players,
          subtitle: l.classes_booked_of(c.bookedCount, c.capacity),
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
        KeyedSubtree(
          key: ClassDetailScreen.actionKey,
          child: _action(context, c, now, course?.bookingMode),
        ),
        if (c.conversationId != null &&
            !c.isCancelled &&
            (c.isOwner || c.myStatus == ClassMyStatus.booked)) ...<Widget>[
          const DabblerGap.v(DabblerSpacing.space3),
          DabblerButton(
            label: l.classes_open_chat,
            icon: 'sms',
            tone: DabblerButtonTone.outlined,
            fullWidth: true,
            onPressed: () => openClassChat(context, c.conversationId!),
          ),
        ],
      ],
    );
  }

  Widget _action(
    BuildContext context,
    ClassDetail c,
    DateTime now,
    CourseBookingMode? mode,
  ) {
    final l = AppLocalizations.of(context);
    Widget note(String title, String? line, DabblerBannerTone tone) =>
        DabblerBanner(tone: tone, title: title, message: line);
    Widget button(
      String label, {
      DabblerButtonTone tone = DabblerButtonTone.primary,
      VoidCallback? onPressed,
      bool disabled = false,
    }) => DabblerButton(
      label: label,
      tone: tone,
      fullWidth: true,
      loading: _busy,
      disabled: disabled || _busy,
      onPressed: onPressed,
    );
    switch (classActionFor(c, now, mode: mode)) {
      case ClassActionKind.manage:
        return button(
          l.classes_manage_class,
          onPressed: () => context.go(RoutePaths.classManage(c.classId)),
        );
      case ClassActionKind.book:
        return button(l.classes_book, onPressed: () => _book(c));
      case ClassActionKind.joinWaitlist:
        return button(
          l.classes_join_waitlist,
          tone: DabblerButtonTone.secondary,
          onPressed: () => _book(c),
        );
      case ClassActionKind.onWaitlist:
        return Column(
          spacing: DabblerSpacing.space3,
          children: <Widget>[
            note(
              l.classes_on_waitlist(c.myWaitlistPosition ?? 0),
              null,
              DabblerBannerTone.warning,
            ),
            button(
              l.classes_leave_waitlist,
              tone: DabblerButtonTone.outlined,
              onPressed: () => _leave(c, waitlist: true),
            ),
          ],
        );
      case ClassActionKind.booked:
        return Column(
          spacing: DabblerSpacing.space3,
          children: <Widget>[
            note(
              l.classes_booked_title,
              l.classes_hours_left(classHoursToLeave(c.startAt, now)),
              DabblerBannerTone.success,
            ),
            button(
              l.classes_leave_class,
              tone: DabblerButtonTone.destructive,
              onPressed: () => _leave(c, waitlist: false),
            ),
          ],
        );
      case ClassActionKind.leaveLocked:
        return Column(
          spacing: DabblerSpacing.space3,
          children: <Widget>[
            note(
              l.classes_booked_title,
              l.classes_leave_locked_note,
              DabblerBannerTone.success,
            ),
            button(l.classes_leave_locked, disabled: true),
          ],
        );
      case ClassActionKind.cancelled:
        return Column(
          spacing: DabblerSpacing.space3,
          children: <Widget>[
            note(
              l.classes_cancelled_title,
              c.cancelReason,
              DabblerBannerTone.error,
            ),
            if (!c.isOwner)
              button(
                l.classes_find_another,
                tone: DabblerButtonTone.outlined,
                onPressed: () => context.go(RoutePaths.classes),
              ),
          ],
        );
      case ClassActionKind.started:
        return button(l.classes_started, disabled: true);
      case ClassActionKind.courseOnly:
        return button(
          l.classes_view_course,
          onPressed: () => context.push(RoutePaths.courseDetail(c.courseId!)),
        );
    }
  }
}
