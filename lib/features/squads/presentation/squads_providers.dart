// KAN-1065: the Squads screens' state. Reads go through SquadsRepository and
// SquadPeopleSource; every write is an RPC call that returns a Failure or null.

import 'package:dabbler/core/utils/read_held.dart';
import 'package:dabbler/core/errors/error_text.dart';
import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/core/fp/result.dart';
import 'package:dabbler/data/models/squad.dart';
import 'package:dabbler/data/models/squad_member.dart';
import 'package:dabbler/data/repositories/squads_repository.dart';
import 'package:dabbler/features/social/providers.dart'
    show squadsRepositoryProvider;
import 'package:dabbler/features/squads/data/squad_people_source.dart';
import 'package:dabbler/features/squads/domain/squad_view.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart'
    show
        initializeProfileDataProvider,
        profileControllerProvider,
        sportsProfileControllerProvider;
import 'package:flutter_riverpod/flutter_riverpod.dart';

T _orThrow<T>(Result<T, Failure> r) => r.fold((f) => throw f, (v) => v);

/// [other] for a refusal. With no connection there is no answer at all, and
/// standing in for it would show a member count or a "not found" that is not
/// so (KAN-1135).
T _orElse<T>(Result<T, Failure> r, T other) =>
    r.fold((f) => isConnectionError(f) ? throw f : other, (v) => v);

/// The signed-in auth user id.
final squadCurrentUserIdProvider = Provider.autoDispose<String?>(
  (ref) => ref.watch(squadPeopleSourceProvider).currentUserId(),
);

/// The active profile, as the squad screens need it.
typedef SquadActiveProfile = ({String id, String userId, String? persona});

/// The signed-in user's active profile (the one Profile shows).
final squadActiveProfileProvider = Provider.autoDispose<SquadActiveProfile?>((
  ref,
) {
  final p = ref.watch(profileControllerProvider.select((s) => s.profile));
  if (p == null) return null;
  return (id: p.id, userId: p.userId, persona: p.personaType ?? p.profileType);
});

/// The profile the squad RPCs act as: the active profile when the backend
/// treats it as a player (mirrors `actor_is_player`: a `player` persona, or
/// a `contributor` with a player row, which the RPC itself checks). Null
/// for any other persona.
final squadPlayerProfileIdProvider = FutureProvider.autoDispose<String?>((
  ref,
) async {
  final active = ref.watch(squadActiveProfileProvider);
  if (active == null) return null;
  switch (active.persona) {
    case 'player':
      return active.id;
    case 'contributor':
      final ok = await ref
          .watch(squadPeopleSourceProvider)
          .actorIsPlayer(active.id);
      return ok.fold((_) => null, (v) => v) == true ? active.id : null;
    default:
      return null;
  }
});

/// My sports for the squad sport picker: the active profile's sport cards
/// (`sport_profiles`, `hidden_at IS NULL`, loaded by the sports profile
/// controller, as on Profile), as their text keys.
final squadSportCardsProvider =
    Provider.autoDispose<({bool loading, List<String> keys})>((ref) {
      final s = ref.watch(sportsProfileControllerProvider);
      // KAN-1077: never loaded yet (a cold /squads/create waits for the
      // profile id) is still loading, not "no sports".
      return (
        loading:
            s.isLoading ||
            (s.profiles.isEmpty &&
                s.lastSyncTime == null &&
                s.errorMessage == null),
        keys: {for (final p in s.profiles) p.sportId.toLowerCase()}.toList(),
      );
    });

/// Loads the active profile's sport cards when nothing loaded them yet
/// (e.g. /squads/create opened directly).
final squadLoadSportCardsProvider = Provider.autoDispose<void Function()>((
  ref,
) {
  // KAN-1077: on a cold URL the profile id is not known yet; the profile
  // bootstrap (which loads the cards too) runs first, then this checks again.
  final cards = ref.read(sportsProfileControllerProvider.notifier);
  void load(SquadActiveProfile a) {
    final s = ref.read(sportsProfileControllerProvider);
    if (s.isLoading || s.profiles.isNotEmpty) return;
    cards.loadSportsProfiles(a.userId, profileId: a.id);
  }

  return () {
    final a = ref.read(squadActiveProfileProvider);
    if (a != null) return load(a);
    final link = ref.keepAlive();
    ref.readHeld(initializeProfileDataProvider.future).whenComplete(() {
      try {
        final a = ref.read(squadActiveProfileProvider);
        if (a != null) load(a);
      } finally {
        link.close();
      }
    });
  };
});

/// My squads: founded or joined, with member counts and my role.
final mySquadCardsProvider = FutureProvider.autoDispose<List<SquadCardView>>((
  ref,
) async {
  final repo = ref.watch(squadsRepositoryProvider);
  final uid = ref.watch(squadPeopleSourceProvider).currentUserId();
  final squads = _orThrow(await repo.mySquads());
  final cards = <SquadCardView>[];
  for (final s in squads.where((s) => s.isActive)) {
    final members = _orElse(
      await repo.listMembers(s.id),
      const <SquadMember>[],
    );
    cards.add(
      SquadCardView(
        squad: s,
        // The founder always counts, even before the roster is readable.
        memberCount: members.isEmpty ? 1 : members.length,
        role: squadRoleOf(s, members, uid),
      ),
    );
  }
  cards.sort((a, b) => a.squad.name.compareTo(b.squad.name));
  return cards;
});

/// KAN-1080: squads deleted in this session. Kept outside the auto-disposed
/// list so a refetch that still holds the old value never shows them.
final deletedSquadIdsProvider = StateProvider<Set<String>>((ref) => const {});

/// My squads as the list shows them: [mySquadCardsProvider] (previous value
/// included while it refetches) without the squads deleted in this session.
final visibleSquadCardsProvider =
    Provider.autoDispose<AsyncValue<List<SquadCardView>>>((ref) {
      final gone = ref.watch(deletedSquadIdsProvider);
      return ref
          .watch(mySquadCardsProvider)
          .whenData(
            (cards) => gone.isEmpty
                ? cards
                : [
                    for (final c in cards)
                      if (!gone.contains(c.squad.id)) c,
                  ],
          );
    });

/// Squad detail; null when the squad is missing or not readable.
final squadDetailViewProvider = FutureProvider.autoDispose
    .family<SquadDetailView?, String>((ref, squadId) async {
      final repo = ref.watch(squadsRepositoryProvider);
      final people = ref.watch(squadPeopleSourceProvider);
      final uid = people.currentUserId();
      final squadResult = await repo.getSquadById(squadId);
      final Squad? squad = squadResult.fold(
        (f) => isConnectionError(f) ? throw f : null,
        (s) => s,
      );
      if (squad == null || !squad.isActive) return null;
      final members = _orThrow(await repo.listMembers(squadId));
      final role = squadRoleOf(squad, members, uid);

      var requests = <SquadRequestEntry>[];
      final memberIds = {for (final m in members) m.profileId};
      if (role.isCaptain) {
        final rows = (await repo.squadJoinRequests(
          squadId,
        )).fold((f) => isConnectionError(f) ? throw f : const [], (v) => v);
        requests = [
          for (final r in rows)
            if (r.status == 'pending')
              SquadRequestEntry(
                requestId: r.id,
                profileId: r.profileId,
                person: null,
              ),
        ];
      }
      var pending = false;
      if (!role.isMember) {
        final mine = (await repo.listMyJoinRequests()).fold(
          (f) => isConnectionError(f) ? throw f : const [],
          (v) => v,
        );
        pending = mine.any(
          (r) => r.squadId == squadId && r.status == 'pending',
        );
      }

      final names = _orElse(
        await people.people([
          ...memberIds,
          for (final r in requests) r.profileId,
        ]),
        const <String, SquadPerson>{},
      );

      final roster =
          [
            for (final m in members)
              SquadRosterEntry(
                member: m,
                person: names[m.profileId],
                isFounder: m.userId == squad.ownerUserId,
              ),
          ]..sort((a, b) {
            if (a.isCaptain != b.isCaptain) return a.isCaptain ? -1 : 1;
            return a.member.joinedAt.compareTo(b.member.joinedAt);
          });
      return SquadDetailView(
        squad: squad,
        roster: roster,
        role: role,
        requestPending: pending,
        requests: [
          for (final r in requests)
            SquadRequestEntry(
              requestId: r.requestId,
              profileId: r.profileId,
              person: names[r.profileId],
            ),
        ],
      );
    });

/// My pending squad invites, newest first.
final mySquadInvitesViewProvider =
    FutureProvider.autoDispose<List<SquadInviteView>>((ref) async {
      final repo = ref.watch(squadsRepositoryProvider);
      final invites = _orThrow(await repo.mySquadInvites());
      final out = <SquadInviteView>[];
      for (final i in invites.where((i) => i.status == 'pending')) {
        final squad = (await repo.getSquadById(
          i.squadId,
        )).fold((f) => isConnectionError(f) ? throw f : null, (s) => s);
        out.add(SquadInviteView(inviteId: i.id, squad: squad));
      }
      return out;
    });

/// The squad writes. Each returns null on success or the refusal.
class SquadActions {
  SquadActions(this._ref);

  final Ref _ref;

  SquadsRepository get _repo => _ref.read(squadsRepositoryProvider);

  Future<Result<String?, Failure>> _profile() async {
    try {
      return Ok(await _ref.read(squadPlayerProfileIdProvider.future));
    } on Failure catch (f) {
      return Err(f);
    }
  }

  Failure? _done<T>(Result<T, Failure> r) => r.fold((f) => f, (_) => null);

  void _refresh(String? squadId) {
    _ref.invalidate(mySquadCardsProvider);
    _ref.invalidate(mySquadInvitesViewProvider);
    if (squadId != null) _ref.invalidate(squadDetailViewProvider(squadId));
  }

  /// Creates the squad; the new id, or the refusal.
  Future<Result<String, Failure>> create({
    required String sportKey,
    required String name,
    String? city,
    int? maxMembers,
  }) async {
    final r = await _repo.createSquad(
      sport: sportKey,
      name: name,
      city: city,
      maxMembers: maxMembers,
    );
    if (r.isSuccess) _refresh(null);
    return r;
  }

  Future<Failure?> invite(String squadId, String toProfileId) async => _done(
    await _repo.inviteToSquad(squadId: squadId, toProfileId: toProfileId),
  );

  /// [accept] true to join, false to decline.
  Future<Failure?> respond(String inviteId, {required bool accept}) async {
    final p = await _profile();
    final profileId = p.fold((_) => null, (v) => v);
    if (accept && profileId == null) {
      return p.fold(
        (f) => f,
        (_) => const ValidationFailure(message: 'profile_not_player'),
      );
    }
    final r = await _repo.respondToInvite(
      inviteId: inviteId,
      action: accept ? 'accept' : 'decline',
      profileId: profileId ?? '',
    );
    _refresh(null);
    return _done(r);
  }

  /// 'joined', 'pending', or the refusal.
  Future<Result<String, Failure>> requestJoin(String squadId) async {
    final p = await _profile();
    final profileId = p.fold((_) => null, (v) => v);
    if (profileId == null) {
      return Err(
        p.fold(
          (f) => f,
          (_) => const ValidationFailure(message: 'profile_not_player'),
        ),
      );
    }
    final r = await _repo.requestJoin(squadId: squadId, profileId: profileId);
    _refresh(squadId);
    return r;
  }

  /// Accepts ([accept] true) or declines join request [requestId].
  Future<Failure?> decideRequest(
    String squadId,
    String requestId, {
    required bool accept,
  }) async {
    final p = await _profile();
    final actor = p.fold((_) => null, (v) => v);
    if (actor == null) {
      return p.fold(
        (f) => f,
        (_) => const ValidationFailure(message: 'profile_not_player'),
      );
    }
    final src = _ref.read(squadPeopleSourceProvider);
    final r = accept
        ? await src.acceptJoinRequest(requestId, actor)
        : await src.declineJoinRequest(requestId, actor);
    _refresh(squadId);
    return _done(r);
  }

  Future<Failure?> remove(String squadId, String profileId) async {
    final r = await _repo.removeMember(squadId: squadId, profileId: profileId);
    _refresh(squadId);
    return _done(r);
  }

  Future<Failure?> setCaptain(
    String squadId,
    String profileId, {
    required bool captain,
  }) async {
    final r = await _repo.setCaptain(
      squadId: squadId,
      profileId: profileId,
      isCaptain: captain,
    );
    _refresh(squadId);
    return _done(r);
  }

  /// Leaves [squadId] as the caller's own roster entry [myProfileId].
  Future<Failure?> leave(String squadId, String myProfileId) =>
      remove(squadId, myProfileId);

  /// KAN-1075: the sole founder [myProfileId] deletes [squadId].
  Future<Failure?> delete(String squadId, String myProfileId) async {
    final r = await _repo.deleteSquad(
      squadId: squadId,
      actorProfileId: myProfileId,
    );
    // KAN-1080: hide it from the list now, before the refetch lands.
    if (r.isSuccess) {
      final n = _ref.read(deletedSquadIdsProvider.notifier);
      n.state = {...n.state, squadId};
    }
    // KAN-1078: on success the detail is NOT re-read (it would render "This
    // squad isn't available." under the leaving screen); the list is.
    _refresh(r.fold((_) => squadId, (_) => null));
    return _done(r);
  }
}

final squadActionsProvider = Provider<SquadActions>(SquadActions.new);
