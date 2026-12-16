// KAN-1065: the reads the Squads screens need beyond SquadsRepository: the
// signed-in user, their player profile, and names for a set of profile ids.

import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/core/data/supabase_remote_data_source.dart';
import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/core/fp/result.dart';
import 'package:dabbler/features/squads/domain/squad_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

abstract class SquadPeopleSource {
  /// The signed-in auth user id, or null.
  String? currentUserId();

  /// `public.actor_is_player(profileId)`: whether the squad RPCs accept
  /// [profileId] as a player (a player persona, or a contributor with a
  /// player row).
  Future<Result<bool, Failure>> actorIsPlayer(String profileId);

  /// Names and avatars for [profileIds], keyed by profile id.
  Future<Result<Map<String, SquadPerson>, Failure>> people(
    Iterable<String> profileIds,
  );

  /// A captain accepts join request [requestId] as [actorProfileId]
  /// (`rpc_squad_accept_join_request`); returns 'accepted'.
  Future<Result<String, Failure>> acceptJoinRequest(
    String requestId,
    String actorProfileId,
  );

  /// A captain declines join request [requestId] (`rpc_squad_decline_join_request`).
  Future<Result<String, Failure>> declineJoinRequest(
    String requestId,
    String actorProfileId,
  );
}

class SupabaseSquadPeopleSource implements SquadPeopleSource {
  SupabaseSquadPeopleSource(this.svc);

  final SupabaseService svc;

  @override
  String? currentUserId() => svc.authUserId();

  @override
  Future<Result<bool, Failure>> actorIsPlayer(String profileId) =>
      Result.guard(() async {
        final r = await svc.client.rpc(
          SupabaseConfig.rpcActorIsPlayer,
          params: {'p_profile_id': profileId},
        );
        return r == true;
      }, (e) => svc.mapPostgrestError(e));

  @override
  Future<Result<Map<String, SquadPerson>, Failure>> people(
    Iterable<String> profileIds,
  ) async {
    final ids = profileIds.where((id) => id.isNotEmpty).toSet();
    if (ids.isEmpty) return Ok(const <String, SquadPerson>{});
    return Result.guard(() async {
      final rows = await svc.client
          .from(SupabaseConfig.usersTable)
          .select('id, user_id, display_name, username, avatar_url')
          .inFilter('id', ids.toList());
      return {
        for (final r in rows as List)
          (r['id'] as String): SquadPerson.fromMap(
            Map<String, dynamic>.from(r as Map),
          ),
      };
    }, (e) => svc.mapPostgrestError(e));
  }

  @override
  Future<Result<String, Failure>> acceptJoinRequest(
    String requestId,
    String actorProfileId,
  ) => _decide(
    SupabaseConfig.rpcSquadAcceptJoinRequest,
    requestId,
    actorProfileId,
  );

  @override
  Future<Result<String, Failure>> declineJoinRequest(
    String requestId,
    String actorProfileId,
  ) => _decide(
    SupabaseConfig.rpcSquadDeclineJoinRequest,
    requestId,
    actorProfileId,
  );
}

extension on SupabaseSquadPeopleSource {
  Future<Result<String, Failure>> _decide(
    String fn,
    String requestId,
    String actorProfileId,
  ) => Result.guard(() async {
    final r = await svc.client.rpc(
      fn,
      params: {'p_request_id': requestId, 'p_actor_profile_id': actorProfileId},
    );
    return r is String ? r : 'ok';
  }, (e) => svc.mapPostgrestError(e));
}

final squadPeopleSourceProvider = Provider<SquadPeopleSource>(
  (ref) => SupabaseSquadPeopleSource(ref.watch(supabaseServiceProvider)),
);
