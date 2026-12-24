import 'package:dabbler/core/constants/timing/class_timing.dart';

import '../../domain/class_models.dart';

/// The one primary action the class detail shows (design §2).
enum ClassActionKind {
  /// The partner's own class: Manage.
  manage,

  /// Room left: Book.
  book,

  /// Full: Join waitlist.
  joinWaitlist,

  /// On the waitlist: "You're #n" and Leave waitlist.
  onWaitlist,

  /// Booked, more than 12 h to the start: Leave class.
  booked,

  /// Booked, under 12 h to the start: Leave locked.
  leaveLocked,

  /// Cancelled: the reason, and Find another class for a player (the owner
  /// sees the banner alone).
  cancelled,

  /// Started or over: nothing to do.
  started,

  /// A course session that is booked as a whole: View course.
  courseOnly,
}

/// The action state of [c] for the viewer at [now]. [mode] is the course's
/// booking mode for a course session, null for a single class.
ClassActionKind classActionFor(
  ClassDetail c,
  DateTime now, {
  CourseBookingMode? mode,
}) {
  // Cancelled wins over ownership: the owner sees the banner, not Manage.
  if (c.isCancelled) return ClassActionKind.cancelled;
  if (c.isOwner) return ClassActionKind.manage;
  switch (c.myStatus) {
    case ClassMyStatus.booked:
      if (!c.startAt.isAfter(now)) return ClassActionKind.started;
      return classHoursToLeave(c.startAt, now) > 0
          ? ClassActionKind.booked
          : ClassActionKind.leaveLocked;
    case ClassMyStatus.waitlisted:
      if (!c.startAt.isAfter(now)) return ClassActionKind.started;
      return ClassActionKind.onWaitlist;
    case ClassMyStatus.none:
      if (!c.startAt.isAfter(now)) return ClassActionKind.started;
      if (c.courseId != null && mode == CourseBookingMode.courseOnly) {
        return ClassActionKind.courseOnly;
      }
      return c.isFull ? ClassActionKind.joinWaitlist : ClassActionKind.book;
  }
}

/// Whole hours left before the leave window closes; 0 once it has.
int classHoursToLeave(DateTime startAt, DateTime now) {
  final left = startAt.subtract(ClassTiming.leaveWindow).difference(now);
  if (left.isNegative || left == Duration.zero) return 0;
  final h = left.inHours;
  return h < 1 ? 1 : h;
}

/// What the detail's round chat button does (design §2, §7A).
enum ClassChatTap {
  /// No chat button: a cancelled class (2F).
  hidden,

  /// The class chat exists and the viewer is in it: open it.
  open,

  /// The viewer is in the class (booked or the host) but the class has no
  /// chat yet: the button shows, disabled. Never "book to chat".
  unavailable,

  /// The viewer has not booked: tapping says to book first.
  bookFirst,
}

/// The chat button's behaviour for [c] in action state [kind].
ClassChatTap classChatTapFor(ClassDetail c, ClassActionKind kind) {
  if (kind == ClassActionKind.cancelled || c.isCancelled) {
    return ClassChatTap.hidden;
  }
  final member = c.isOwner || c.myStatus == ClassMyStatus.booked;
  if (!member) return ClassChatTap.bookFirst;
  return c.conversationId != null
      ? ClassChatTap.open
      : ClassChatTap.unavailable;
}
