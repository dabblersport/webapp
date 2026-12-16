// KAN-1065: what the Squads screens show, built from the repository rows.

import 'package:dabbler/data/models/squad.dart';
import 'package:dabbler/data/models/squad_member.dart';

/// The viewer's place in a squad. A founder is also a captain.
enum SquadRole { founder, captain, member, none }

extension SquadRoleX on SquadRole {
  bool get isCaptain => this == SquadRole.founder || this == SquadRole.captain;
  bool get isMember => this != SquadRole.none;
}

/// The viewer's role in [squad], from the active [members].
SquadRole squadRoleOf(Squad squad, List<SquadMember> members, String? uid) {
  if (uid == null) return SquadRole.none;
  if (squad.ownerUserId == uid) return SquadRole.founder;
  for (final m in members) {
    if (m.userId == uid && m.status == 'active') {
      return m.role == 'captain' ? SquadRole.captain : SquadRole.member;
    }
  }
  return SquadRole.none;
}

/// A player's public face: name, handle and avatar.
class SquadPerson {
  const SquadPerson({
    required this.profileId,
    this.userId,
    this.displayName,
    this.username,
    this.avatarUrl,
  });

  factory SquadPerson.fromMap(Map<String, dynamic> m) => SquadPerson(
    profileId: m['id'] as String? ?? '',
    userId: m['user_id'] as String?,
    displayName: m['display_name'] as String?,
    username: m['username'] as String?,
    avatarUrl: m['avatar_url'] as String?,
  );

  final String profileId;
  final String? userId;
  final String? displayName;
  final String? username;
  final String? avatarUrl;
}

/// One roster row.
class SquadRosterEntry {
  const SquadRosterEntry({
    required this.member,
    required this.person,
    required this.isFounder,
  });

  final SquadMember member;
  final SquadPerson? person;
  final bool isFounder;

  bool get isCaptain => isFounder || member.role == 'captain';
}

/// A pending join request, for the captains.
class SquadRequestEntry {
  const SquadRequestEntry({
    required this.requestId,
    required this.profileId,
    required this.person,
  });

  final String requestId;
  final String profileId;
  final SquadPerson? person;
}

/// A card on My squads.
class SquadCardView {
  const SquadCardView({
    required this.squad,
    required this.memberCount,
    required this.role,
  });

  final Squad squad;
  final int memberCount;
  final SquadRole role;
}

/// Everything Squad detail shows.
class SquadDetailView {
  const SquadDetailView({
    required this.squad,
    required this.roster,
    required this.role,
    required this.requestPending,
    this.requests = const <SquadRequestEntry>[],
  });

  final Squad squad;
  final List<SquadRosterEntry> roster;
  final SquadRole role;

  /// The viewer (not a member) has a pending join request.
  final bool requestPending;

  /// Pending join requests; filled for captains only.
  final List<SquadRequestEntry> requests;
}

/// An incoming invite, with its squad when readable.
class SquadInviteView {
  const SquadInviteView({required this.inviteId, required this.squad});

  final String inviteId;
  final Squad? squad;
}
