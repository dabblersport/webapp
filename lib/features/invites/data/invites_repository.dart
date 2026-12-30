// KAN-1085: an organiser invites a player to a game or a meetup, and the
// player accepts or declines. Every call is an RPC; a refusal keeps the
// server's code (the P0001 message) as Failure.code.

import 'package:dabbler/core/services/connectivity_service.dart';
import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/core/data/supabase_client.dart';
import 'package:dabbler/core/errors/request_timeout.dart';
import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/core/fp/result.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// What an invite is for.
enum InviteKind {
  game('game'),
  meetup('meetup');

  const InviteKind(this.wire);
  final String wire;

  static InviteKind? parse(String? s) => switch (s) {
    'game' => InviteKind.game,
    'meetup' => InviteKind.meetup,
    _ => null,
  };
}

/// One pending invite addressed to the caller (`rpc_my_pending_invites`).
class PendingInvite {
  const PendingInvite({
    required this.kind,
    required this.inviteId,
    required this.entityId,
    this.title,
    this.organiserName,
    this.organiserAvatarUrl,
  });

  final InviteKind kind;
  final String inviteId;
  final String entityId;
  final String? title;
  final String? organiserName;
  final String? organiserAvatarUrl;

  static PendingInvite? fromRow(Map<String, dynamic> r) {
    final kind = InviteKind.parse(r['kind'] as String?);
    final id = r['invite_id'] as String?;
    final entity = r['entity_id'] as String?;
    if (kind == null || id == null || entity == null) return null;
    return PendingInvite(
      kind: kind,
      inviteId: id,
      entityId: entity,
      title: r['title'] as String?,
      organiserName: r['organiser_name'] as String?,
      organiserAvatarUrl: r['organiser_avatar_url'] as String?,
    );
  }
}

/// The outcome of an accept: `joined`, `waitlisted`, `already_on_roster` or
/// `already_waitlisted`, with the waitlist position when there is one.
class InviteAcceptResult {
  const InviteAcceptResult({required this.status, this.waitlistPosition});

  final String status;
  final int? waitlistPosition;

  bool get isWaitlisted =>
      status == 'waitlisted' || status == 'already_waitlisted';
}

/// One waitlisted player (`rpc_game_waitlist`).
class WaitlistEntry {
  const WaitlistEntry({
    required this.profileId,
    required this.position,
    this.displayName,
    this.avatarUrl,
  });

  final String profileId;
  final int position;
  final String? displayName;
  final String? avatarUrl;

  static WaitlistEntry fromRow(Map<String, dynamic> r) => WaitlistEntry(
    profileId: (r['profile_id'] ?? '') as String,
    position: (r['position'] as num?)?.toInt() ?? 0,
    displayName: r['display_name'] as String?,
    avatarUrl: r['avatar_url'] as String?,
  );
}

/// Keeps the raised code (the PostgrestException message) as [Failure.code].
Failure inviteFailure(Object error) {
  final base = Failure.from(error);
  if (error is PostgrestException) {
    return Failure(
      category: base.category,
      message: error.message,
      cause: error,
      code: error.message,
    );
  }
  return base;
}

abstract class InvitesRepository {
  Future<Result<String, Failure>> invite(
    InviteKind kind,
    String entityId,
    String toUserId,
  );
  Future<Result<InviteAcceptResult, Failure>> accept(
    InviteKind kind,
    String inviteId,
  );
  Future<Result<String, Failure>> decline(InviteKind kind, String inviteId);
  Future<Result<List<PendingInvite>, Failure>> myPending();
  Future<Result<List<WaitlistEntry>, Failure>> gameWaitlist(String gameId);
}

class SupabaseInvitesRepository implements InvitesRepository {
  SupabaseInvitesRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Result<String, Failure>> invite(
    InviteKind kind,
    String entityId,
    String toUserId,
  ) => guardWithTimeout(() async {
    final data = kind == InviteKind.game
        ? await _client.rpc(
            SupabaseConfig.rpcInviteUserFn,
            params: {'p_game_id': entityId, 'p_to_user_id': toUserId},
          )
        : await _client.rpc(
            SupabaseConfig.rpcMeetupInviteUserFn,
            params: {'p_meetup_id': entityId, 'p_to_user_id': toUserId},
          );
    return '${data ?? ''}';
  }, mapError: inviteFailure);

  @override
  Future<Result<InviteAcceptResult, Failure>> accept(
    InviteKind kind,
    String inviteId,
  ) => guardWithTimeout(() async {
    final data = await _client.rpc(
      kind == InviteKind.game
          ? SupabaseConfig.rpcAcceptGameInviteFn
          : SupabaseConfig.rpcAcceptMeetupInviteFn,
      params: {'p_invite_id': inviteId},
    );
    final m = data is Map ? Map<String, dynamic>.from(data) : const {};
    return InviteAcceptResult(
      status: (m['status'] as String?) ?? 'joined',
      waitlistPosition: (m['waitlist_position'] as num?)?.toInt(),
    );
  }, mapError: inviteFailure);

  @override
  Future<Result<String, Failure>> decline(InviteKind kind, String inviteId) =>
      guardWithTimeout(() async {
        final data = await _client.rpc(
          kind == InviteKind.game
              ? SupabaseConfig.rpcDeclineGameInviteFn
              : SupabaseConfig.rpcDeclineMeetupInviteFn,
          params: {'p_invite_id': inviteId},
        );
        return '${data ?? ''}';
      }, mapError: inviteFailure);

  @override
  Future<Result<List<PendingInvite>, Failure>> myPending() =>
      guardWithTimeout(() async {
        final rows = await _client.rpc(SupabaseConfig.rpcMyPendingInvitesFn);
        return <PendingInvite>[
          for (final r in (rows as List? ?? const []))
            ?PendingInvite.fromRow(Map<String, dynamic>.from(r as Map)),
        ];
      }, mapError: inviteFailure);

  @override
  Future<Result<List<WaitlistEntry>, Failure>> gameWaitlist(String gameId) =>
      guardWithTimeout(() async {
        final rows = await _client.rpc(
          SupabaseConfig.rpcGameWaitlistFn,
          params: {'p_game_id': gameId},
        );
        final list = <WaitlistEntry>[
          for (final r in (rows as List? ?? const []))
            WaitlistEntry.fromRow(Map<String, dynamic>.from(r as Map)),
        ]..sort((a, b) => a.position.compareTo(b.position));
        return list;
      }, mapError: inviteFailure);
}

final invitesRepositoryProvider = Provider<InvitesRepository>(
  (ref) => SupabaseInvitesRepository(ref.watch(supabaseClientProvider)),
);

/// The caller's pending invites; empty on failure, until the link returns.
final myPendingInvitesProvider =
    FutureProvider.autoDispose<List<PendingInvite>>((ref) async {
      final r = await ref.watch(invitesRepositoryProvider).myPending();
      return r.fold((_) {
        ref.forgetWhenBack();
        return const <PendingInvite>[];
      }, (v) => v);
    });

/// The caller's pending invite to [key]'s entity, if any.
final pendingInviteForProvider = Provider.autoDispose
    .family<PendingInvite?, ({InviteKind kind, String entityId})>((ref, key) {
      final list = ref.watch(myPendingInvitesProvider).valueOrNull;
      if (list == null) return null;
      for (final i in list) {
        if (i.kind == key.kind && i.entityId == key.entityId) return i;
      }
      return null;
    });

/// A game's waitlist, for its organiser.
final gameWaitlistProvider = FutureProvider.autoDispose
    .family<List<WaitlistEntry>, String>((ref, gameId) async {
      final r = await ref.watch(invitesRepositoryProvider).gameWaitlist(gameId);
      return r.fold((f) => throw f, (v) => v);
    });
