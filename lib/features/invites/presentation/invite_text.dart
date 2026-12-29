// KAN-1085: the words for an invite's outcome and for every refusal code.

import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/features/invites/data/invites_repository.dart';
import 'package:dabbler/l10n/app_localizations.dart';

/// The copy for a refused invite send (`rpc_invite_user`,
/// `rpc_meetup_invite_user`).
String inviteSendErrorText(AppLocalizations l, Failure f) => switch (f.code) {
  'invitee_not_player' => l.inv_err_not_player,
  'already_on_roster' => l.inv_err_on_roster,
  'blocked' => l.inv_err_blocked,
  'not_host' => l.inv_err_not_host,
  'auth_required' => l.inv_err_auth,
  _ => l.inv_failed,
};

/// The copy for a refused accept or decline.
String inviteAnswerErrorText(AppLocalizations l, Failure f) => switch (f.code) {
  'invite_not_found' => l.inv_err_not_found,
  'invite_declined' => l.inv_err_declined,
  'invite_withdrawn' => l.inv_err_withdrawn,
  'invite_expired' => l.inv_err_expired,
  'invite_accepted_left' => l.inv_err_accepted_left,
  'game_not_found' || 'meetup_not_found' => l.inv_err_not_found,
  'game_cancelled' || 'meetup_cancelled' => l.inv_err_cancelled,
  'game_started' || 'meetup_started' => l.inv_err_started,
  'frozen' => l.inv_err_frozen,
  'blocked' || 'banned' => l.inv_err_banned,
  'not_a_player' => l.inv_err_not_a_player,
  'no_active_profile' => l.inv_err_no_profile,
  'auth_required' => l.inv_err_auth,
  _ => l.inv_accept_failed,
};

/// The copy for a successful accept: joined, or waitlisted with its position.
String inviteAcceptText(AppLocalizations l, InviteAcceptResult r) {
  if (r.isWaitlisted) {
    final p = r.waitlistPosition;
    return p == null ? l.inv_waitlisted_plain : l.inv_waitlisted(p);
  }
  if (r.status == 'already_on_roster') return l.inv_already_in;
  return l.inv_joined;
}
