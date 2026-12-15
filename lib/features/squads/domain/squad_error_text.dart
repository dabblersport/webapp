// KAN-1065: a refused squad RPC to the EN/AR line the user sees. The server
// raises a short key (`profile_not_player`, `squad_full`, ...) as the
// Postgres message; the key is looked up in the failure's message and cause.

import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/l10n/app_localizations.dart';

/// The server key carried by [f], or null when it holds none we know.
String? squadErrorKey(Failure f) {
  final haystack = '${f.message} ${f.cause ?? ''}';
  for (final key in _keys) {
    if (haystack.contains(key)) return key;
  }
  return null;
}

// Longest first, so `only_player_profiles_can_join` wins over shorter keys.
const List<String> _keys = <String>[
  'only_player_profiles_can_join',
  'requester_benched_or_frozen',
  'cannot_remove_founder',
  'founder_cannot_leave',
  'request_not_pending',
  'request_not_found',
  'squad_not_found',
  'profile_not_owned',
  'founder_limit_reached',
  'squads_owner_user_id_sport_key',
  'profile_not_player',
  'benched_or_frozen',
  'invite_not_pending',
  'invite_not_found',
  'invite_expired',
  'not_authorized',
  'invalid_sport',
  'not_invitee',
  'invite_only',
  'squad_full',
  'not_member',
  'not_owner',
  'closed',
];

/// The localized message for [f]; [squads_err_generic] when unknown.
String squadErrorText(AppLocalizations l, Failure f) {
  switch (squadErrorKey(f)) {
    case 'only_player_profiles_can_join':
    case 'profile_not_player':
      return l.squads_err_not_player;
    case 'requester_benched_or_frozen':
      return l.squads_err_requester_benched;
    case 'request_not_found':
    case 'request_not_pending':
      return l.squads_err_request_gone;
    case 'founder_cannot_leave':
      return l.squads_err_founder_cannot_leave;
    case 'founder_only_member':
      return l.squads_err_founder_only_member;
    case 'squad_has_members':
      return l.squads_err_has_members;
    case 'not_founder':
      return l.squads_err_not_owner;
    case 'cannot_remove_founder':
      return l.squads_err_cannot_remove_founder;
    case 'squad_not_found':
      return l.squads_not_found;
    case 'profile_not_owned':
      return l.squads_err_not_player;
    case 'benched_or_frozen':
      return l.squads_err_benched;
    case 'founder_limit_reached':
    case 'squads_owner_user_id_sport_key':
      return l.squads_err_founder_limit;
    case 'invalid_sport':
      return l.squads_err_invalid_sport;
    case 'not_authorized':
      return l.squads_err_not_authorized;
    case 'not_owner':
      return l.squads_err_not_owner;
    case 'squad_full':
      return l.squads_err_full;
    case 'invite_only':
      return l.squads_err_invite_only;
    case 'closed':
      return l.squads_err_closed;
    case 'invite_not_found':
    case 'invite_not_pending':
    case 'invite_expired':
    case 'not_invitee':
      return l.squads_err_invite_gone;
    case 'not_member':
      return l.squads_err_not_member;
    default:
      return l.squads_err_generic;
  }
}
