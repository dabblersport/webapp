import 'package:dabbler/core/constants/timing/class_timing.dart';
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
import '../widgets/class_outcome_sheets.dart';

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
  bool _cancelShown = false;

  Future<void> _run(Future<String?> Function(AppLocalizations l) body) async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    final msg = await body(l);
    if (!mounted) return;
    setState(() => _busy = false);
    if (msg != null) classToast(context, msg);
  }

  Future<void> _book(ClassDetail c, {String? sessionLabel}) => _run((l) async {
    final r = await ref
        .read(classActionsProvider)
        .bookClass(c.classId, courseId: c.courseId);
    if (r.isFailure) return classErrorText(l, r.requireError);
    // The conversation can exist or become visible only once booked: read
    // the class again so 7A offers Open chat from the booked state.
    ClassDetail fresh = c;
    try {
      fresh = await ref.read(classDetailProvider(c.classId).future);
    } catch (_) {}
    if (mounted) _showOutcome(fresh, r.requireValue, sessionLabel);
    return null;
  });

  /// 7A or 7B after a booking.
  Future<void> _showOutcome(
    ClassDetail c,
    ClassBookOutcome o,
    String? sessionLabel,
  ) async {
    final summary = ClassSummary.of(c, sessionLabel: sessionLabel);
    if (o.isWaitlisted) {
      final choice = await showClassWaitlistSheet(
        context: context,
        summary: summary,
        position: o.position ?? 0,
      );
      if (choice == ClassOutcomeChoice.leaveWaitlist && mounted) {
        await _leave(c, waitlist: true);
      }
      return;
    }
    final choice = await showClassBookedSheet(
      context: context,
      summary: summary,
      leaveUntil: c.startAt.subtract(ClassTiming.leaveWindow),
      hasChat: c.conversationId != null,
    );
    if (choice == ClassOutcomeChoice.openChat && mounted) {
      final id = c.conversationId;
      if (id != null) openClassChat(context, id);
    }
  }

  /// 7E: shown once when a player opens a class that was cancelled.
  void _maybeShowCancelled(ClassDetail c) {
    if (_cancelShown || !c.isCancelled || c.isOwner) return;
    _cancelShown = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final first = await ref.read(classCancelSeenProvider).claim(c.classId);
      if (!first || !mounted) return;
      final choice = await showClassCancelledSheet(
        context: context,
        classTitle: c.title,
        partnerName: c.partnerName,
        reason: c.cancelReason,
      );
      if (choice == ClassOutcomeChoice.findAnother && mounted) {
        context.go(RoutePaths.classes);
      }
    });
  }

  Future<void> _leave(ClassDetail c, {required bool waitlist}) async {
    if (!waitlist) {
      final ok = await showClassLeaveSheet(
        context: context,
        classTitle: c.title,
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
    _maybeShowCancelled(c);
    final ar = classesArabic(context);
    final sessionLabel = c.courseId != null && course != null
        ? l.classes_session_of(c.sessionIndex ?? 1, course.sessionCount)
        : null;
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
          subtitle: sessionLabel,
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
          payAtVenue: price != null && price > 0,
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
          child: _action(context, c, now, course?.bookingMode, sessionLabel),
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
    String? sessionLabel,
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
        return button(
          l.classes_book,
          onPressed: () => _book(c, sessionLabel: sessionLabel),
        );
      case ClassActionKind.joinWaitlist:
        return button(
          l.classes_join_waitlist,
          tone: DabblerButtonTone.secondary,
          onPressed: () => _book(c, sessionLabel: sessionLabel),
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
