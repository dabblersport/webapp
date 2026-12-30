// KAN-1114: the "New sign-in" alert (`security.new_signin`) never shows on the
// device it is about; every other device of the account keeps it. There is one
// notification row per account, so the rule is applied here, on what the app
// shows: [visibleNotificationsProvider] (the list and every unread count) and
// [isOwnSignInNotice] (the in-app pop-up).
//
// Until this device's own sign-ins are known, rows of that kind are held back.
// When they cannot be read, the rows show: a security alert is never lost.

import 'package:dabbler/core/utils/read_held.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dabbler/features/security/data/security_repository.dart';
import 'package:dabbler/features/security/domain/security_sign_in.dart';
import 'package:dabbler/services/notifications/push_installation_id.dart';

import '../../data/models/notification_model.dart';
import '../controllers/notifications_controller.dart';
import '../widgets/notif_actions.dart' show notifSignInId;
import 'notifications_providers.dart';

bool isNewSignInNotice(AppNotification n) =>
    n.kindKey == SecurityNoticeKind.newSignIn.key;

/// This device's own sign-ins, from the ledger.
@immutable
class OwnSignIns {
  const OwnSignIns({
    this.signInIds = const <String>{},
    this.noticeIds = const <String>{},
  });

  /// The rows of the current session, and of earlier sessions of this same
  /// installation ([installationId]). Null when the ledger does not hold the
  /// current session: which device this is stays unknown.
  static OwnSignIns? of(List<SecuritySignIn> rows, String? installationId) {
    if (!rows.any((r) => r.isCurrent)) return null;
    final own = rows.where(
      (r) =>
          r.isCurrent ||
          (PushInstallationId.isValid(installationId) &&
              r.installationId == installationId),
    );
    return OwnSignIns(
      signInIds: {for (final r in own) r.id},
      noticeIds: {
        for (final r in own)
          if (r.notificationId != null) r.notificationId!,
      },
    );
  }

  final Set<String> signInIds;

  /// The notifications sent about them.
  final Set<String> noticeIds;

  bool owns(AppNotification n) =>
      isNewSignInNotice(n) &&
      (signInIds.contains(notifSignInId(n)) || noticeIds.contains(n.id));
}

/// This installation's id; null when it cannot be read.
final installationIdProvider = FutureProvider<String?>((ref) async {
  try {
    return await PushInstallationId().read();
  } catch (_) {
    return null;
  }
});

/// This device's own sign-ins for the signed-in user; null when they cannot be
/// read. Read again after every sign-in, and after a failure when the inbox
/// next loads. Loading ([AsyncLoading]) means "not known yet".
final ownSignInsProvider = FutureProvider<OwnSignIns?>((ref) async {
  final userId = ref.watch(notificationUserIdProvider);
  if (userId == null) return null;
  var failed = false;
  ref.listen(
    notificationsControllerProvider(userId).select((s) => s.loadedAt),
    (_, _) {
      if (failed) ref.invalidateSelf();
    },
  );
  final repository = ref.watch(securityRepositoryProvider);
  final installationId = await ref.watch(installationIdProvider.future);
  final result = await repository.signIns();
  final own = result.fold(
    (_) => null,
    (rows) => OwnSignIns.of(rows, installationId),
  );
  failed = own == null;
  return own;
});

/// Whether [n] is about this device's own sign-in, waiting for the lookup.
/// False when the lookup fails.
Future<bool> isOwnSignInNotice(WidgetRef ref, AppNotification n) async {
  if (!isNewSignInNotice(n)) return false;
  try {
    return (await ref.readHeld(ownSignInsProvider.future))?.owns(n) ?? false;
  } catch (_) {
    return false;
  }
}

/// [raw] as this device shows it: without its own sign-in notices, in the list
/// and in the unread count. While [pending], every new-sign-in row is held
/// back. [unreadOwnNoticeIds] are the own notices the server says are unread:
/// the count is the server's, so it also holds those on pages not loaded yet.
NotificationsState visibleNotifications(
  NotificationsState raw, {
  required OwnSignIns? own,
  bool pending = false,
  Set<String> unreadOwnNoticeIds = const <String>{},
}) {
  bool hidden(AppNotification n) =>
      isNewSignInNotice(n) && (pending || (own?.owns(n) ?? false));

  final shown = <AppNotification>[];
  final loadedIds = <String>{};
  var unread = raw.unreadCount;
  for (final n in raw.notifications) {
    loadedIds.add(n.id);
    if (!hidden(n)) {
      shown.add(n);
    } else if (!n.isRead) {
      unread--;
    }
  }
  unread -= unreadOwnNoticeIds.difference(loadedIds).length;
  if (unread < 0) unread = 0;
  if (shown.length == raw.notifications.length && unread == raw.unreadCount) {
    return raw;
  }
  return NotificationsState(
    notifications: shown,
    // Nothing to show yet, but there may be: a held-back row, or the next page.
    isLoading:
        raw.isLoading ||
        (shown.isEmpty && (pending || (raw.hasMore && raw.error == null))),
    hasMore: raw.hasMore,
    error: raw.error,
    unreadCount: unread,
    loadedAt: raw.loadedAt,
  );
}

/// Whether the inbox can hold a new-sign-in row: one is loaded, or an unread
/// row is not loaded. Otherwise the ledger is not read at all.
bool _needsOwnSignIns(NotificationsState s) =>
    s.notifications.any(isNewSignInNotice) ||
    s.unreadCount > s.unreadNotifications.length;

/// The own notices that are unread but not in the loaded pages.
final _unreadOwnNoticeIdsProvider = FutureProvider.family<Set<String>, String>((
  ref,
  userId,
) async {
  final own = ref.watch(ownSignInsProvider).valueOrNull;
  if (own == null || own.noticeIds.isEmpty) return const <String>{};
  final inbox = notificationsControllerProvider(userId);
  // A read or a new row changes the count: ask again.
  final unread = ref.watch(inbox.select((s) => s.unreadCount));
  final allLoaded = ref.watch(
    inbox.select(
      (s) =>
          own.noticeIds.every((id) => s.notifications.any((n) => n.id == id)),
    ),
  );
  if (unread == 0 || allLoaded) return const <String>{};
  final result = await ref
      .watch(notificationsRepositoryProvider)
      .getUnreadIds(own.noticeIds);
  return result.fold((_) => const <String>{}, (ids) => ids);
});

/// The inbox as this device shows it. Every screen, badge and count reads
/// this; the mutations stay on [notificationsControllerProvider].
final visibleNotificationsProvider =
    Provider.family<NotificationsState, String>((ref, userId) {
      final raw = ref.watch(notificationsControllerProvider(userId));
      if (!_needsOwnSignIns(raw)) return raw;
      final own = ref.watch(ownSignInsProvider);
      // AsyncLoading: the first read, or another session's (a re-read after a
      // failure keeps its AsyncData and holds nothing back).
      final pending = own is AsyncLoading;
      return visibleNotifications(
        raw,
        own: pending ? null : own.valueOrNull,
        pending: pending,
        unreadOwnNoticeIds: pending
            ? const <String>{}
            : ref.watch(_unreadOwnNoticeIdsProvider(userId)).valueOrNull ??
                  const <String>{},
      );
    });

/// How many of the server's unread rows this device hides; a count that comes
/// with a push is corrected by it.
final hiddenUnreadCountProvider = Provider<int>((ref) {
  final userId = ref.watch(notificationUserIdProvider);
  if (userId == null) return 0;
  return ref.watch(notificationsControllerProvider(userId)).unreadCount -
      ref.watch(visibleNotificationsProvider(userId)).unreadCount;
});
