import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/core/fp/result.dart';

import 'models/notification_model.dart';
import 'notifications_repository.dart';

/// Supabase-backed implementation of [NotificationsRepository].
///
/// Targets `public.notifications` directly (no views).
/// RLS ensures only rows where `to_user_id = auth.uid()` are visible.
class NotificationsRepositoryImpl implements NotificationsRepository {
  NotificationsRepositoryImpl(this._client);

  final SupabaseClient _client;

  // ── Table constant ───────────────────────────────────────────────────

  static const _table = SupabaseConfig.notificationsTable;

  // ── Read ─────────────────────────────────────────────────────────────

  @override
  Future<Result<List<AppNotification>, Failure>> getPage({
    int limit = 20,
    DateTime? cursor,
  }) {
    return Result.guard(() async {
      var query = _client.from(_table).select();

      if (cursor != null) {
        query = query.lt('created_at', cursor.toUtc().toIso8601String());
      }

      final rows = await query
          .order('created_at', ascending: false)
          .limit(limit);

      return rows
          .map((row) => AppNotification.fromJson(row))
          .toList(growable: false);
    }, Failure.from);
  }

  @override
  Future<Result<int, Failure>> getUnreadCount() {
    return Result.guard(() async {
      // KAN-987: a HEAD count query (`Prefer: count=exact`) — the server's
      // number, not the loaded pages. RLS scopes it to the recipient; the
      // explicit to_user_id filter keeps it exact on another session's cache.
      final userId = _client.auth.currentUser?.id;
      var query = _client
          .from(_table)
          .count(CountOption.exact)
          .eq('is_read', false);
      if (userId != null) query = query.eq('to_user_id', userId);
      return await query;
    }, Failure.from);
  }

  @override
  Future<Result<Set<String>, Failure>> getUnreadIds(Set<String> ids) {
    return Result.guard(() async {
      final rows = await _client
          .from(_table)
          .select('id')
          .eq('is_read', false)
          .inFilter('id', ids.toList());
      return {for (final r in rows) '${r['id']}'};
    }, Failure.from);
  }

  // ── Write ────────────────────────────────────────────────────────────

  @override
  Future<Result<void, Failure>> markAsRead(String id) {
    return Result.guard(() async {
      await _client
          .from(_table)
          .update({
            'is_read': true,
            'read_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', id);
    }, Failure.from);
  }

  @override
  Future<Result<void, Failure>> markClicked(String id) {
    return Result.guard(() async {
      // Atomic `clicked_at = now(), interaction_count = interaction_count + 1`
      // via RPC — PostgREST can't express `column = column + 1`, and a
      // read-then-write would under-count concurrent taps.
      await _client.rpc(
        SupabaseConfig.incrementNotificationInteractionFn,
        params: {'p_id': id},
      );
    }, Failure.from);
  }

  @override
  Future<Result<void, Failure>> markAllRead() {
    return Result.guard(() async {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      await _client
          .from(_table)
          .update({
            'is_read': true,
            'read_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('to_user_id', userId)
          .eq('is_read', false);
    }, Failure.from);
  }
}
