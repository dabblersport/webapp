/// KAN-1093 (design 5D): the class and course kinds (KAN-1082), part of the
/// notification kind registry (notification_kinds.dart).
///
/// The server writes them through `kan1082_notify` (notify_v2) with the args
/// `title`, `actor`, `booked`, `capacity`, `n`, `moved`, `reason_line` and
/// `when_<lang>`; `class.booked` also carries `is_free` ("true") when the
/// booking's own price is 0. Their server facts live here, beside the client rows,
/// because they are not in the KAN-974 migration the generated tables read.
///
/// The four Partner notices are drawn as frame 5D draws them: a short title
/// ("New booking", "Class is full", "Waitlist", "Mark payments"), the line
/// under it, and the kind's icon tile in front (not the actor's avatar). The
/// player notices keep the server's own templates, in the app's language.
library;

import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';

import 'notification_kind_bodies.dart';
import 'notification_kind_titles.dart';
import 'notification_kind_types.dart';

typedef _R = NotificationRouteKind;
typedef _T = DabblerNotificationTone;

/// The class and course kinds.
const List<NotificationKindClient> notificationClassKindTable =
    <NotificationKindClient>[
      // Partner (5D).
      NotificationKindClient(
        'class.joined',
        ('user-add', NotifTone.brand),
        _R.classPartner,
        null,
        iconLeading: true,
      ),
      NotificationKindClient(
        'class.full',
        ('people', NotifTone.amber),
        _R.classPartner,
        null,
        iconLeading: true,
        cardTone: _T.warn,
      ),
      NotificationKindClient(
        'class.partner_waitlist_moved',
        ('repeat', NotifTone.brand),
        _R.classPartner,
        null,
        iconLeading: true,
      ),
      NotificationKindClient(
        'class.payments_pending',
        ('money', NotifTone.brand),
        _R.classPartner,
        null,
        iconLeading: true,
        cardTone: _T.ok,
      ),
      NotificationKindClient(
        'class.left',
        ('repeat', NotifTone.brand),
        _R.classPartner,
        null,
        iconLeading: true,
      ),
      // Player.
      NotificationKindClient(
        'class.booked',
        ('tick-circle', NotifTone.brand),
        _R.classPlayer,
        null,
        iconLeading: true,
        cardTone: _T.ok,
      ),
      NotificationKindClient(
        'class.waitlist_promoted',
        ('tick-circle', NotifTone.brand),
        _R.classPlayer,
        null,
        iconLeading: true,
        cardTone: _T.ok,
      ),
      NotificationKindClient(
        'class.cancelled',
        ('close-circle', NotifTone.accent),
        _R.classPlayer,
        null,
        iconLeading: true,
      ),
      NotificationKindClient(
        'class.course_cancelled',
        ('close-circle', NotifTone.accent),
        _R.classPlayer,
        null,
        iconLeading: true,
      ),
      NotificationKindClient(
        'class.reminder',
        ('clock', NotifTone.brand),
        _R.classPlayer,
        null,
        iconLeading: true,
      ),
      // KAN-1123: the Partner moved the class; the server's line says when.
      NotificationKindClient(
        'class.rescheduled',
        ('clock', NotifTone.brand),
        _R.classPlayer,
        null,
        iconLeading: true,
      ),
    ];

/// The server facts of the class kinds (category, is_active, breaks_quiet,
/// can_mute), from the KAN-1082 and KAN-1123 migrations.
const Map<String, (String, bool, bool, bool)> notificationClassServerKinds =
    <String, (String, bool, bool, bool)>{
      'class.joined': ('booking', true, false, true),
      'class.full': ('booking', true, false, true),
      'class.partner_waitlist_moved': ('booking', true, false, true),
      'class.payments_pending': ('booking', true, false, true),
      'class.left': ('booking', true, false, true),
      'class.booked': ('booking', true, false, true),
      'class.waitlist_promoted': ('booking', true, true, true),
      'class.cancelled': ('booking', true, true, true),
      'class.course_cancelled': ('booking', true, true, true),
      'class.reminder': ('booking', true, true, true),
      'class.rescheduled': ('booking', true, true, true),
    };

int _count(String v) => int.tryParse(v) ?? 0;

/// A class kind's title in the app's language, or null for another kind.
String? classNotificationTitle(AppLocalizations l, String kind, NotifArg a) =>
    switch (kind) {
      'class.joined' => l.notif_t_class_joined,
      'class.full' => l.notif_t_class_full,
      'class.partner_waitlist_moved' => l.notif_t_class_waitlist_moved,
      'class.payments_pending' => l.notif_t_class_payments_pending,
      'class.left' => l.notif_t_class_left(a('actor'), a('title')),
      'class.booked' => l.notif_t_class_booked(a('title')),
      'class.waitlist_promoted' => l.notif_t_class_waitlist_promoted(
        a('title'),
      ),
      'class.cancelled' ||
      'class.course_cancelled' => l.notif_t_class_cancelled(a('title')),
      'class.reminder' => l.notif_t_class_reminder(a('title'), a('when')),
      'class.rescheduled' => l.notif_t_class_rescheduled(a('title')),
      _ => null,
    };

/// The arguments [classNotificationTitle] reads, per kind.
const Map<String, List<String>> classNotificationTitleArgs =
    <String, List<String>>{
      'class.left': <String>['actor', 'title'],
      'class.booked': <String>['title'],
      'class.waitlist_promoted': <String>['title'],
      'class.cancelled': <String>['title'],
      'class.course_cancelled': <String>['title'],
      'class.reminder': <String>['title', 'when'],
      'class.rescheduled': <String>['title'],
    };

/// The body arguments a row may leave out: a paid booking has no `is_free`,
/// and it keeps the app's line, not the server's.
const Set<String> notificationOptionalBodyArgs = <String>{'is_free'};

/// A class kind's body line in the app's language, or null for another kind
/// and for the cancellations, whose server line carries the partner's reason.
/// A missing argument makes the caller keep the server's line, except the
/// [notificationOptionalBodyArgs].
String? classNotificationBody(AppLocalizations l, String kind, NotifArg a) =>
    switch (kind) {
      'class.joined' => l.notif_b_class_joined(
        a('actor'),
        a('title'),
        a('booked'),
        a('capacity'),
      ),
      'class.full' => l.notif_b_class_full(a('title'), _count(a('n'))),
      'class.partner_waitlist_moved' => l.notif_b_class_waitlist_moved(
        a('actor'),
        a('moved'),
      ),
      'class.payments_pending' => l.notif_b_class_payments_pending(
        _count(a('n')),
      ),
      'class.left' => l.notif_b_class_left,
      'class.booked' =>
        a('is_free') == 'true'
            ? l.notif_b_class_booked_free
            : l.notif_b_class_booked,
      'class.waitlist_promoted' => l.notif_b_class_waitlist_promoted,
      'class.reminder' => l.notif_b_class_reminder,
      'class.rescheduled' => l.notif_b_class_rescheduled(
        a('when'),
        a('old_when'),
        a('leave_line'),
      ),
      _ => null,
    };

/// Where a class notice opens: the Partner's go to Manage class or Manage
/// course, the player's to the class or the course. Null without an id.
String? classNotificationRoute(
  String? id, {
  required bool course,
  required bool partner,
}) {
  if (id == null) return null;
  if (partner) {
    return course ? RoutePaths.courseManage(id) : RoutePaths.classManage(id);
  }
  return course ? RoutePaths.courseDetail(id) : RoutePaths.classDetail(id);
}

// ── The registry's lookups over the generated tables and these ──────────

/// A kind's server facts (category, active, breaks_quiet, can_mute).
(String, bool, bool, bool) serverKindOf(String key) =>
    notificationServerKinds[key] ?? notificationClassServerKinds[key]!;

/// The argument names a kind's title reads.
List<String> titleArgsOf(String kind) =>
    notificationTitleArgs[kind] ??
    classNotificationTitleArgs[kind] ??
    const <String>[];

/// A kind's title template in the app's language, or null.
String? titleTemplateOf(AppLocalizations l, String kind, NotifArg a) =>
    notificationTitleTemplate(l, kind, a) ?? classNotificationTitle(l, kind, a);

/// A kind's body template in the app's language, or null.
String? bodyTemplateOf(AppLocalizations l, String kind, NotifArg a) =>
    notificationBodyTemplate(l, kind, a) ?? classNotificationBody(l, kind, a);
