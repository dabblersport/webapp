import 'package:dabbler/features/profile/presentation/widgets/partner_cant_join_bar.dart';
import 'package:dabbler/core/errors/error_text.dart';
import 'package:dabbler/widgets/load_error.dart';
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
import '../widgets/class_bottom_bar.dart';
import '../widgets/class_detail_parts.dart';
import '../widgets/class_form_parts.dart';
import '../widgets/class_formatters.dart';
import '../widgets/class_frame_metrics.dart';
import '../widgets/class_info_cards.dart';
import '../widgets/class_outcome_sheets.dart';
import '../widgets/course_parts.dart';

/// A course (design §3): the accent band; the booking mode and Pay at venue;
/// the schedule card with enrolled and left; the full-course and drop-in
/// price tiles; the sessions (Done / Next); and the buttons its booking mode
/// allows in the bottom bar.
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

  /// The pinned action bar: toasts sit above it, not over it (7D).
  final GlobalKey _barKey = GlobalKey();

  Future<void> _run(Future<String?> Function(AppLocalizations l) body) async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    final msg = await body(l);
    if (!mounted) return;
    setState(() => _busy = false);
    if (msg != null) classToast(context, msg, above: _barKey);
  }

  Future<void> _bookCourse() => _run((l) async {
    final r = await ref.read(classActionsProvider).bookCourse(widget.courseId);
    if (r.isFailure) return classErrorText(l, r.requireError, course: true);
    final o = r.requireValue;
    // The bar changes once the course is read again; place the toast above
    // the bar it ends up as.
    await classToastAfterRefresh(
      ref.read(courseDetailProvider(widget.courseId).future),
      () => mounted,
      () {
        final course = ref
            .read(courseDetailProvider(widget.courseId))
            .valueOrNull;
        final next = course?.nextSession(ref.read(classesNowProvider)());
        final free = course?.coursePriceAed == 0;
        classToneToast(
          context,
          o.isWaitlisted
              ? l.classes_toast_waitlist_added(o.position ?? 0)
              : next == null
              ? (free ? l.classes_booked_title : l.classes_toast_booked)
              : l.classes_booked_see_you(
                  classWeekdayName(context, next.startAt),
                ),
          o.isWaitlisted ? DabblerToastTone.warning : DabblerToastTone.success,
          above: _barKey,
        );
      },
    );
    return null;
  });

  Future<void> _leaveCourse() async {
    final l = AppLocalizations.of(context);
    final course = ref.read(courseDetailProvider(widget.courseId)).valueOrNull;
    final ok = await showClassLeaveSheet(
      context: context,
      classTitle: course?.title ?? '',
      title: l.classes_leave_course,
    );
    if (ok != true || !mounted) return;
    await _run((l) async {
      final r = await ref
          .read(classActionsProvider)
          .leaveCourse(widget.courseId);
      if (r.isFailure) return classErrorText(l, r.requireError, course: true);
      // The bar changes once the course is read again; place the toast
      // above the bar it ends up as.
      await classToastAfterRefresh(
        ref.read(courseDetailProvider(widget.courseId).future),
        () => mounted,
        () => classLeftToast(
          context,
          l.classes_toast_left_named(course?.title ?? ''),
          // KAN-1120: a Partner cannot book the place back.
          onUndo: ref.read(canOfferJoinProvider) ? _bookCourse : null,
          above: _barKey,
        ),
      );
      return null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(courseDetailProvider(widget.courseId));
    return async.when(
      skipError: isConnectionError(async.error),
      loading: () => const DabblerPageLayout(
        type: DabblerPageType.details,
        child: Center(child: DabblerSpinner()),
      ),
      error: (e, _) => DabblerPageLayout(
        type: DabblerPageType.details,
        topBar: DabblerNavigationTopBar.titled(
          title: l.classes_tag_course,
          backLabel: l.auth_back,
          onBack: () => backOrTab(context),
        ),
        child: Center(
          child: LoadError(
            error: e,
            title: isConnectionError(e)
                ? l.classes_load_failed
                : l.classes_err_course_not_found,
            retryLabel: l.classes_retry,
            onRetry: () =>
                ref.invalidate(courseDetailProvider(widget.courseId)),
          ),
        ),
      ),
      data: (c) => _page(context, c),
    );
  }

  Widget _page(BuildContext context, CourseDetail c) {
    final l = AppLocalizations.of(context);
    final now = ref.watch(classesNowProvider)();
    final colors = DabblerColors.of(context);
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
    final paid =
        (c.bookingMode.allowsCourse && (c.coursePriceAed ?? 0) > 0) ||
        (c.bookingMode.allowsDropIn && (c.dropInPriceAed ?? 0) > 0);
    final hasPlace =
        c.myCourseBooked ||
        c.sessions.any((s) => s.myStatus != ClassMyStatus.none);
    final showBar = showsItemActions(
      ref,
      isOrganiser: c.isOwner,
      hasPlace: hasPlace,
    );
    final showPartnerNote = showsPartnerCantJoin(
      ref,
      isOrganiser: c.isOwner,
      hasPlace: hasPlace,
      // With no session left the page's buttons are disabled.
      canJoin: !c.isCancelled && next != null,
    );
    final shownPrice = c.isCancelled
        ? null
        : c.bookingMode.allowsCourse
        ? c.coursePriceAed
        : c.dropInPriceAed;
    final shownCaption = shownPrice == null
        ? null
        : c.bookingMode.allowsCourse
        ? l.classes_price_full_course
        : l.classes_price_drop_in;
    final actions = showBar ? _actions(context, c, next) : const <Widget>[];
    return DabblerDrawnType(
      child: DabblerDetailPage(
        sectionSpacing: DabblerSpacing.space4,
        topSpacing: DabblerSpacing.space4,
        header: ClassDetailBand(
          title: c.title,
          tags: classBandTags(
            context,
            isCourse: true,
            sport: c.sport,
            level: c.level,
          ),
          hostName: c.partnerName,
          hostAvatarUrl: c.partnerAvatarUrl,
          hostProfileId: c.partnerProfileId,
          onBack: () => backOrTab(context),
          onShare: () =>
              shareClassLink(ref, RoutePaths.courseDetail(c.courseId), c.title),
        ),
        cardFacts: <DabblerDetailFact>[
          if (schedule != null)
            DabblerDetailFact(icon: 'calendar', text: schedule),
          if (classPlaceLabel(l, c.placeLabel) case final place?)
            DabblerDetailFact(icon: 'location', text: place),
        ],
        bottomBar: showPartnerNote
            ? PartnerCantJoinBar(
                key: _barKey,
                price: shownPrice == null ? null : classPrice(l, shownPrice),
                caption: shownCaption,
              )
            : actions.isEmpty
            ? null
            : ClassBottomBar(
                key: _barKey,
                price: shownPrice == null ? null : classPrice(l, shownPrice),
                priceCaption: shownCaption,
                action: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: ClassFrame.gapLine,
                  children: actions,
                ),
              ),
        children: <Widget>[
          Row(
            spacing: ClassFrame.gapLine,
            children: <Widget>[
              ClassPill(
                label: classModeLabel(l, c.bookingMode),
                fill: colors.tileInfoTone.surface,
                ink: colors.tileInfoTone.ink,
              ),
              if (paid)
                Flexible(
                  child: DabblerText(
                    l.classes_pay_at_venue,
                    key: PayAtVenueNote.noteKey,
                    style: DabblerType.tag,
                    weight: DabblerTextWeight.regular,
                    tone: DabblerTextTone.tertiary,
                  ),
                ),
            ],
          ),
          if (c.isCancelled)
            ClassCancelledBanner(
              title: l.classes_course_cancelled,
              reason: c.cancelReason,
            ),
          CourseScheduleCard(
            schedule: schedule,
            place: classPlaceLabel(l, c.placeLabel),
            enrolled: l.classes_enrolled_left(enrolled, left),
          ),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DabblerSpacing.space3,
              children: <Widget>[
                if (c.bookingMode.allowsCourse && c.coursePriceAed != null)
                  Expanded(
                    child: CoursePriceTile(
                      label: l.classes_price_full_course,
                      price: classPrice(l, c.coursePriceAed!),
                      note: saving == null
                          ? null
                          : l.classes_save_vs_dropin(classAmount(saving)),
                    ),
                  ),
                if (c.bookingMode.allowsDropIn && c.dropInPriceAed != null)
                  Expanded(
                    child: CoursePriceTile(
                      label: l.classes_price_drop_in,
                      price: classPrice(l, c.dropInPriceAed!),
                    ),
                  ),
              ],
            ),
          ),
          CourseSessionsCard(
            sessions: c.sessions,
            next: next,
            now: now,
            onOpen: (s) => context.push(RoutePaths.classDetail(s.classId)),
          ),
          if (c.description != null) ClassAboutBlock(text: c.description!),
        ],
      ),
    );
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
        if (!c.isOwner)
          DabblerButton(
            label: l.classes_find_another,
            size: DabblerButtonSize.medium,
            fullWidth: true,
            onPressed: () => context.go(RoutePaths.classes),
          ),
      ];
    }
    if (c.isOwner) {
      return <Widget>[
        DabblerButton(
          label: l.classes_manage_course,
          size: DabblerButtonSize.medium,
          fullWidth: true,
          onPressed: () => context.go(RoutePaths.courseManage(c.courseId)),
        ),
        if (c.conversationId != null)
          DabblerButton(
            label: l.classes_open_chat,
            tone: DabblerButtonTone.neutral,
            size: DabblerButtonSize.medium,
            fullWidth: true,
            onPressed: () => openClassChat(context, c.conversationId!),
          ),
      ];
    }
    if (c.myCourseBooked) {
      return <Widget>[
        ClassStatusLine(
          icon: 'tick-circle',
          text: l.classes_course_booked,
          tone: DabblerTextTone.success,
          bold: true,
        ),
        if (c.conversationId != null)
          DabblerButton(
            label: l.classes_open_chat,
            size: DabblerButtonSize.medium,
            fullWidth: true,
            onPressed: () => openClassChat(context, c.conversationId!),
          ),
        DabblerButton(
          label: l.classes_leave_course,
          size: DabblerButtonSize.medium,
          tone: DabblerButtonTone.neutral,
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
          size: DabblerButtonSize.medium,
          fullWidth: true,
          loading: _busy,
          disabled: _busy || next == null,
          onPressed: _bookCourse,
        ),
      if (c.bookingMode.allowsDropIn)
        DabblerButton(
          key: CourseDetailScreen.dropInKey,
          label: l.classes_drop_in_session,
          tone: c.bookingMode.allowsCourse
              ? DabblerButtonTone.secondary
              : DabblerButtonTone.primary,
          size: DabblerButtonSize.medium,
          fullWidth: true,
          disabled: next == null,
          onPressed: dropIn,
        ),
    ];
  }
}
