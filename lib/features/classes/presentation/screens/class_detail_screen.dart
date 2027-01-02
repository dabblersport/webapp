import 'package:dabbler/features/profile/presentation/widgets/partner_cant_join_bar.dart';
import 'package:dabbler/core/errors/error_text.dart';
import 'package:dabbler/widgets/load_error.dart';
import 'package:dabbler/core/constants/timing/class_timing.dart';
import 'package:dabbler/core/navigation/back_or_tab.dart';
import 'package:dabbler/features/profile/presentation/providers/join_eligibility_providers.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/class_models.dart';
import '../providers/classes_providers.dart';
import '../widgets/class_action.dart';
import '../widgets/class_bottom_bar.dart';
import '../widgets/class_detail_parts.dart';
import '../widgets/class_formatters.dart';
import '../widgets/class_info_cards.dart';
import '../widgets/class_outcome_screens.dart';
import '../widgets/class_outcome_sheets.dart';

/// One class, for the player (design §2): the accent band with the tags,
/// title and host; the course strip, the date, the place, the price with Pay
/// at venue, the players and About; and a bottom bar with the chat button,
/// the state line and the one primary action. The partner's own class shows
/// Manage.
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

  /// The pinned action bar: toasts sit above it, not over it (7D).
  final GlobalKey _barKey = GlobalKey();

  /// The heart while its toggle is in flight (optimistic); null follows the
  /// class.
  bool? _favourite;

  Future<void> _toggleFavourite(ClassDetail c) async {
    final l = AppLocalizations.of(context);
    final was = _favourite ?? c.isFavourite;
    setState(() => _favourite = !was);
    final r = await ref.read(classActionsProvider).toggleFavourite(c.classId);
    if (!mounted) return;
    r.fold((f) {
      setState(() => _favourite = was);
      classToast(context, classErrorText(l, f), above: _barKey);
    }, (saved) => setState(() => _favourite = saved));
  }

  Future<void> _run(Future<String?> Function(AppLocalizations l) body) async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    final msg = await body(l);
    if (!mounted) return;
    setState(() => _busy = false);
    if (msg != null) classToast(context, msg, above: _barKey);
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

  /// 7A or 7B after a booking: full screens over the detail.
  Future<void> _showOutcome(
    ClassDetail c,
    ClassBookOutcome o,
    String? sessionLabel,
  ) async {
    final course = c.courseId == null
        ? null
        : ref.read(courseDetailProvider(c.courseId!)).valueOrNull;
    final summary = ClassSummary.of(
      c,
      sessionLabel: sessionLabel,
      price: c.priceAed ?? course?.dropInPriceAed,
    );
    final link = classSharePath(c.classId);
    if (o.isWaitlisted) {
      final choice = await showClassWaitlistScreen(
        context: context,
        summary: summary,
        sport: c.sport,
        position: o.position ?? 0,
        onShare: () => shareClassLink(ref, link, c.title),
      );
      if (choice == ClassOutcomeChoice.leaveWaitlist && mounted) {
        await _leave(c, waitlist: true);
      }
      return;
    }
    final choice = await showClassBookedScreen(
      context: context,
      summary: summary,
      sport: c.sport,
      leaveUntil: c.startAt.subtract(ClassTiming.leaveWindow),
      hasChat: c.conversationId != null,
      onShare: () => shareClassLink(ref, link, c.title),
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
      if (r.isFailure) return classErrorText(l, r.requireError);
      // The booked bar loses its status line once the class is read again;
      // place the toast above the bar it ends up as.
      await classToastAfterRefresh(
        ref.read(classDetailProvider(c.classId).future),
        () => mounted,
        () => classLeftToast(
          context,
          l.classes_toast_left_named(c.title),
          // KAN-1120: a Partner cannot book the place back.
          onUndo: waitlist || !ref.read(canOfferJoinProvider)
              ? null
              : () => _book(c),
          above: _barKey,
        ),
      );
      return null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(classDetailProvider(widget.classId));
    return async.when(
      skipError: isConnectionError(async.error),
      loading: () => const DabblerPageLayout(
        type: DabblerPageType.details,
        child: Center(child: DabblerSpinner()),
      ),
      error: (e, _) => DabblerPageLayout(
        type: DabblerPageType.details,
        topBar: DabblerNavigationTopBar.titled(
          title: l.classes_tag_class,
          backLabel: l.auth_back,
          onBack: () => backOrTab(context),
        ),
        child: Center(
          child: LoadError(
            error: e,
            title: isConnectionError(e)
                ? l.classes_load_failed
                : l.classes_err_not_found,
            retryLabel: l.classes_retry,
            onRetry: () => ref.invalidate(classDetailProvider(widget.classId)),
          ),
        ),
      ),
      data: (c) => _page(context, c),
    );
  }

  Widget _page(BuildContext context, ClassDetail c) {
    final l = AppLocalizations.of(context);
    final now = ref.watch(classesNowProvider)();
    final course = c.courseId == null
        ? null
        : ref.watch(courseDetailProvider(c.courseId!)).valueOrNull;
    _maybeShowCancelled(c);
    final sessionLabel = c.courseId != null && course != null
        ? l.classes_session_of(c.sessionIndex ?? 1, course.sessionCount)
        : null;
    final price = c.priceAed ?? course?.dropInPriceAed;
    final minutes = c.duration.inMinutes;
    final place = classPlaceLabel(l, c.placeLabel);
    final kind = classActionFor(c, now, mode: course?.bookingMode);
    final chat = classChatTapFor(c, kind);
    final hasPlace = c.myStatus != ClassMyStatus.none;
    final showBar = showsItemActions(
      ref,
      isOrganiser: c.isOwner,
      hasPlace: hasPlace,
    );
    final showPartnerNote = showsPartnerCantJoin(
      ref,
      isOrganiser: c.isOwner,
      hasPlace: hasPlace,
      canJoin:
          kind == ClassActionKind.book ||
          kind == ClassActionKind.joinWaitlist ||
          kind == ClassActionKind.courseOnly,
    );
    return DabblerDrawnType(
      child: DabblerDetailPage(
        sectionSpacing: DabblerSpacing.space4,
        topSpacing: DabblerSpacing.space4,
        header: ClassDetailBand(
          title: c.title,
          tags: classBandTags(
            context,
            isCourse: c.courseId != null,
            sport: c.sport,
            level: c.level,
            cancelled: c.isCancelled,
          ),
          hostName: c.partnerName,
          hostAvatarUrl: c.partnerAvatarUrl,
          hostProfileId: c.partnerProfileId,
          hostedByLabel: l.classes_hosted_by,
          verified: c.partnerVerified,
          onBack: () => backOrTab(context),
          onShare: () =>
              shareClassLink(ref, classSharePath(c.classId), c.title),
          showFavourite: true,
          favourite: _favourite ?? c.isFavourite,
          onFavourite: () => _toggleFavourite(c),
        ),
        cardFacts: <DabblerDetailFact>[
          DabblerDetailFact(
            icon: 'calendar',
            text:
                '${classDay(context, c.startAt)} · '
                '${classTime(context, c.startAt)}',
          ),
          DabblerDetailFact(
            icon: 'clock',
            text: l.classes_duration_min(minutes),
          ),
          if (place != null) DabblerDetailFact(icon: 'location', text: place),
        ],
        bottomBar: showPartnerNote
            ? PartnerCantJoinBar(
                key: _barKey,
                price: price == null ? null : classPrice(l, price),
                caption: (price ?? 0) == 0 ? null : l.classes_per_session,
              )
            : !showBar
            ? null
            : KeyedSubtree(
                key: ClassDetailScreen.actionKey,
                child: ClassBottomBar(
                  key: _barKey,
                  price: c.isCancelled || price == null
                      ? null
                      : classPrice(l, price),
                  priceCaption: c.isCancelled || (price ?? 0) == 0
                      ? null
                      : l.classes_per_session,
                  status: _status(l, c, now, kind),
                  // 2F: a cancelled class has no chat button. A booked player is
                  // never told to book to chat.
                  showChat: chat != ClassChatTap.hidden,
                  onChat: switch (chat) {
                    ClassChatTap.open => () => openClassChat(
                      context,
                      c.conversationId!,
                    ),
                    ClassChatTap.bookFirst => () => classToast(
                      context,
                      l.classes_chat_after_booking,
                      above: _barKey,
                    ),
                    ClassChatTap.hidden || ClassChatTap.unavailable => null,
                  },
                  action: _action(context, c, kind, sessionLabel),
                ),
              ),
        children: <Widget>[
          if (c.isCancelled)
            ClassCancelledBanner(
              title: l.classes_cancelled_title,
              reason: c.cancelReason,
            )
          else if (c.courseId != null && sessionLabel != null)
            ClassCourseStrip(
              title: sessionLabel,
              schedule: course == null
                  ? null
                  : l.classes_schedule_line(
                      classWeekdays(context, course.daysOfWeek),
                      classTime(context, c.startAt),
                      course.durationMinutes,
                      l.classes_sessions_count(course.sessionCount),
                      classShortDay(
                        context,
                        course.sessions.isEmpty
                            ? c.startAt
                            : course.sessions.first.startAt,
                      ),
                    ),
              onViewCourse: () =>
                  context.push(RoutePaths.courseDetail(c.courseId!)),
            ),
          ClassWhenRow(
            when:
                '${classDay(context, c.startAt)} · '
                '${classTime(context, c.startAt)}',
            length: l.classes_duration_min(minutes),
          ),
          if (place != null)
            ClassPlaceCard(
              place: place,
              lat: c.mapPoint?.lat,
              lng: c.mapPoint?.lng,
            ),
          if (!c.isCancelled && price != null)
            ClassPriceCard(
              price: classPrice(l, price),
              caption: price == 0 ? null : l.classes_per_session,
              payAtVenue: price > 0,
            ),
          if (!c.isCancelled)
            ClassPlayersCard(
              booked: c.bookedCount,
              capacity: c.capacity,
              players: c.players,
              more: c.morePlayers,
            ),
          if (!c.isCancelled && c.description != null)
            ClassAboutBlock(text: c.description!),
        ],
      ),
    );
  }

  /// The line over the action (§2B-2E).
  Widget? _status(
    AppLocalizations l,
    ClassDetail c,
    DateTime now,
    ClassActionKind kind,
  ) => switch (kind) {
    // `font-size:12px;line-height:17px;font-weight:600` (frame 2B).
    ClassActionKind.joinWaitlist => DabblerText(
      l.classes_full_waitlist,
      style: DabblerType.captionNotif,
      weight: DabblerTextWeight.semibold,
      tone: DabblerTextTone.error,
    ),
    ClassActionKind.onWaitlist => ClassStatusLine(
      icon: 'timer-1',
      text: l.classes_on_waitlist(c.myWaitlistPosition ?? 0),
      tone: DabblerTextTone.warning,
      extra: null,
      bold: false,
    ),
    ClassActionKind.booked => ClassStatusLine(
      icon: 'tick-circle',
      text: l.classes_booked_title,
      tone: DabblerTextTone.success,
      bold: true,
      extra: l.classes_hours_left(classHoursToLeave(c.startAt, now)),
    ),
    ClassActionKind.leaveLocked => ClassStatusLine(
      icon: 'lock',
      text: l.classes_leave_locked_note,
      tone: DabblerTextTone.tertiary,
    ),
    _ => null,
  };

  Widget _action(
    BuildContext context,
    ClassDetail c,
    ClassActionKind kind,
    String? sessionLabel,
  ) {
    final l = AppLocalizations.of(context);
    Widget button(
      String label, {
      DabblerButtonTone tone = DabblerButtonTone.primary,
      VoidCallback? onPressed,
      bool disabled = false,
    }) => DabblerButton(
      label: label,
      tone: tone,
      size: DabblerButtonSize.medium,
      fullWidth: true,
      loading: _busy,
      disabled: disabled || _busy,
      onPressed: onPressed,
    );
    return switch (kind) {
      ClassActionKind.manage => button(
        l.classes_manage_class,
        onPressed: () => context.go(RoutePaths.classManage(c.classId)),
      ),
      ClassActionKind.book => button(
        l.classes_book,
        onPressed: () => _book(c, sessionLabel: sessionLabel),
      ),
      ClassActionKind.joinWaitlist => button(
        l.classes_join_waitlist,
        onPressed: () => _book(c, sessionLabel: sessionLabel),
      ),
      ClassActionKind.onWaitlist => button(
        l.classes_leave_waitlist,
        tone: DabblerButtonTone.neutral,
        onPressed: () => _leave(c, waitlist: true),
      ),
      ClassActionKind.booked => button(
        l.classes_leave_class,
        tone: DabblerButtonTone.neutral,
        onPressed: () => _leave(c, waitlist: false),
      ),
      ClassActionKind.leaveLocked => button(
        l.classes_leave_locked,
        tone: DabblerButtonTone.neutral,
        disabled: true,
      ),
      ClassActionKind.cancelled =>
        c.isOwner
            ? button(l.classes_cancelled_title, disabled: true)
            : button(
                l.classes_find_another,
                onPressed: () => context.go(RoutePaths.classes),
              ),
      ClassActionKind.started => button(l.classes_started, disabled: true),
      ClassActionKind.courseOnly => button(
        l.classes_view_course,
        onPressed: () => context.push(RoutePaths.courseDetail(c.courseId!)),
      ),
    };
  }
}
