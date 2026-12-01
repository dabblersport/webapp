// KAN-1065: server refusal keys to EN/AR messages, and the viewer's role.

import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/features/squads/domain/squad_error_text.dart';
import 'package:dabbler/features/squads/domain/squad_view.dart';
import 'package:dabbler/l10n/app_localizations_ar.dart';
import 'package:dabbler/l10n/app_localizations_en.dart';
import 'package:flutter_test/flutter_test.dart';

import 'squads_fakes.dart';

void main() {
  final en = AppLocalizationsEn();
  final ar = AppLocalizationsAr();
  Failure f(String m, {Object? cause}) =>
      ServerFailure(message: m, cause: cause);

  test('every server key maps to its message (EN)', () {
    final cases = {
      'profile_not_player': en.squads_err_not_player,
      'only_player_profiles_can_join': en.squads_err_not_player,
      'benched_or_frozen': en.squads_err_benched,
      'founder_limit_reached': en.squads_err_founder_limit,
      'duplicate key value violates unique constraint '
              '"squads_owner_user_id_sport_key"':
          en.squads_err_founder_limit,
      'invalid_sport': en.squads_err_invalid_sport,
      'not_authorized': en.squads_err_not_authorized,
      'not_owner': en.squads_err_not_owner,
      'squad_full': en.squads_err_full,
      'invite_only': en.squads_err_invite_only,
      'closed': en.squads_err_closed,
      'invite_not_found': en.squads_err_invite_gone,
      'invite_expired': en.squads_err_invite_gone,
      'not_member': en.squads_err_not_member,
      'requester_benched_or_frozen': en.squads_err_requester_benched,
      'request_not_found': en.squads_err_request_gone,
      'request_not_pending': en.squads_err_request_gone,
      'founder_cannot_leave': en.squads_err_founder_cannot_leave,
      'cannot_remove_founder': en.squads_err_cannot_remove_founder,
      'squad_not_found': en.squads_not_found,
      'profile_not_owned': en.squads_err_not_player,
      'boom': en.squads_err_generic,
    };
    cases.forEach(
      (key, msg) => expect(squadErrorText(en, f(key)), msg, reason: key),
    );
  });

  test('the key is also read from the cause, and AR has its own text', () {
    final failure = f('Server error', cause: 'PostgrestException(squad_full)');
    expect(squadErrorKey(failure), 'squad_full');
    expect(squadErrorText(ar, failure), ar.squads_err_full);
    expect(ar.squads_err_full, isNot(en.squads_err_full));
  });

  test('role: founder, captain, member, none', () {
    final s = squad(owner: 'u-owner');
    expect(squadRoleOf(squad(), const [], me), SquadRole.founder);
    expect(
      squadRoleOf(s, [member(me, myProfile, role: 'captain')], me),
      SquadRole.captain,
    );
    expect(squadRoleOf(s, [member(me, myProfile)], me), SquadRole.member);
    expect(squadRoleOf(s, [member('u-b', 'p-b')], me), SquadRole.none);
    expect(squadRoleOf(s, const [], null), SquadRole.none);
    expect(SquadRole.founder.isCaptain, isTrue);
    expect(SquadRole.member.isCaptain, isFalse);
  });
}
