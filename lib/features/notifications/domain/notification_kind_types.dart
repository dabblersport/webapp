// Part of the notification kind registry (notification_kinds.dart): the types
// a kind is described with.

import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/foundation.dart';

import 'package:dabbler/l10n/app_localizations.dart';

/// The icon tile tone of a kind (a design-system tone).
typedef NotifTone = DabblerIconTileTone;

/// `notification_kinds.category` (KAN-974).
enum NotificationCategory {
  social,
  messages,
  games,
  meetups,
  activities,
  system,
  security,
  booking;

  static NotificationCategory? parse(String? raw) {
    for (final c in values) {
      if (c.name == raw) return c;
    }
    return null;
  }
}

/// The Notification Center chips (W1-F3). [all], [unread] and [needsAction]
/// cut across kinds; every kind belongs to exactly one of the others.
enum NotificationChip {
  all,
  unread,
  needsAction,
  social,
  messages,
  games,
  meetups,
  system,
}

/// The settings row a kind is toggled with (the settings screen and the
/// Notifications prefs sheet).
enum NotificationSettingsGroup {
  gameInvites,
  gameReminders,
  gameUpdates,
  waitlist,
  booking,
  likes,
  comments,
  mentions,
  followers,
  friends,
  squads,
  meetups,
  meetupRsvps,
  meetupRequests,
  meetupApproved,
  meetupDeclined,
  meetupCancelled,
  messages,
  activities,
  system,
  security,
}

/// What a kind's tap opens; the builder lives in the registry.
enum NotificationRouteKind {
  none,
  post,
  comment,
  actorProfile,
  friendRequests,
  friendAccepted,
  game,
  gameJoinRequest,
  arena,
  rewards,
  meetupGuest,
  meetupHost,
  activity,

  /// KAN-998: the check-in notices open the G-04 check-in screen.
  checkIn,

  /// KAN-999: a review request opens the organiser's attendance list.
  attendanceList,

  /// KAN-999: the no-show and review outcome notices open the player's
  /// no-show screen.
  noShow,

  /// KAN-1000: the post-activity and rating reminder notices open G-02.
  postActivity,

  /// KAN-1000: the result notices open the G-03 result screen.
  resultApproval,

  /// KAN-1003: the security notices open their review screen.
  securityReview,

  /// KAN-1065: a squad invite opens the invites inbox.
  squadInvites,

  /// KAN-1093: a player's class notice opens the class or the course.
  classPlayer,

  /// KAN-1093: a Partner's class notice opens Manage class or Manage course.
  classPartner,
}

/// A row action. The first four are the live CTAs (they open the row); the
/// rest are wired by W1-F2.
enum NotificationActionId {
  respond,
  followBack,
  view,
  seeCircle,
  accept,
  approve,
  reject,
  going,
  notGoing,
  checkIn,
  requestReview,
  keepDecision,
  confirmEnd,
  enterScore,
  rate,
  thisWasMe,
  notMe,

  /// KAN-988: declining an invite or a join request.
  decline,

  /// KAN-988: giving up a place won from the waitlist (no penalty).
  cancelPlace,

  /// KAN-1000 (G-02): stop the post-activity prompts (rpc_rating_dismiss).
  dismissRating;

  String label(AppLocalizations l) => switch (this) {
    respond => l.notif_action_respond,
    followBack => l.notif_action_follow_back,
    view => l.notif_action_view,
    seeCircle => l.notif_action_see_circle,
    accept => l.notif_action_accept,
    approve => l.notif_action_approve,
    reject => l.notif_action_reject,
    going => l.notif_action_going,
    notGoing => l.notif_action_not_going,
    checkIn => l.notif_action_check_in,
    requestReview => l.notif_action_request_review,
    keepDecision => l.notif_action_keep_decision,
    confirmEnd => l.notif_action_confirm_end,
    enterScore => l.notif_action_enter_score,
    rate => l.notif_action_rate,
    thisWasMe => l.notif_action_this_was_me,
    notMe => l.notif_action_not_me,
    decline => l.notif_action_decline,
    cancelPlace => l.notif_action_cancel_place,
    dismissRating => l.notif_action_dismiss,
  };
}

/// One CTA of a kind; [filled] is the primary (filled) pill.
@immutable
class NotificationCta {
  const NotificationCta(this.action, {this.filled = false});

  final NotificationActionId action;
  final bool filled;

  String label(AppLocalizations l) => action.label(l);
}

/// What the client knows about one kind (the table row).
@immutable
class NotificationKindClient {
  const NotificationKindClient(
    this.key,
    this.visual,
    this.route,
    this.settingsGroup, {
    this.needsAction = false,
    this.ctas = const <NotificationCta>[],
    this.aliasOf,
    this.iconLeading = false,
    this.cardTone,
  });

  final String key;

  /// The icon (a design-system icon name) and the tile tone.
  final (String, NotifTone) visual;
  final NotificationRouteKind route;
  final NotificationSettingsGroup? settingsGroup;
  final bool needsAction;
  final List<NotificationCta> ctas;

  /// The canonical kind a legacy key stands for (`friend.*`, `game.updated`).
  final String? aliasOf;

  /// KAN-1093: the row leads with the kind's icon tile even when it names an
  /// actor (the class notices of frame 5D).
  final bool iconLeading;

  /// KAN-1093: the card tone of the icon tile when the tile tones have none
  /// for it (5D's success and warning tiles); null maps [visual]'s tone.
  final DabblerNotificationTone? cardTone;
}
