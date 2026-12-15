// KAN-1065: Squad detail by role, and Invite players, EN and AR.

import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/data/models/squad_join_request.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart'
    show followersListProvider, myProfileIdProvider, searchProfilesProvider;
import 'package:dabbler/features/squads/presentation/screens/squad_detail_screen.dart';
import 'package:dabbler/features/squads/presentation/screens/squad_invite_screen.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/l10n/app_localizations_ar.dart';
import 'package:dabbler/l10n/app_localizations_en.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'squads_fakes.dart';

void main() {
  for (final (locale, AppLocalizations l) in [
    (const Locale('en'), AppLocalizationsEn()),
    (const Locale('ar'), AppLocalizationsAr()),
  ]) {
    final code = locale.languageCode;
    const detail = SquadDetailScreen(squadId: 'sq1');

    group('[$code] Squad detail', () {
      testWidgets('founder: roster, badges, invite, set captain', (
        tester,
      ) async {
        final repo = FakeSquadsRepo()
          ..squads = [squad()]
          ..members = {
            'sq1': [
              member(me, myProfile, role: 'captain'),
              member('u-b', 'p-b'),
            ],
          };
        await pumpSquads(tester, detail, repo: repo, locale: locale);
        expect(find.text(l.squads_role_founder), findsOneWidget);
        expect(find.text('Mona'), findsOneWidget);
        expect(find.text('Basel'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('squad-captain-p-me')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('squad-captain-p-b')), findsNothing);
        expect(find.byKey(const ValueKey('squad-invite')), findsOneWidget);
        // A founder may leave too (server refuses with founder_cannot_leave
        // while no other captain exists).
        expect(find.byKey(const ValueKey('squad-leave')), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('squad-member-p-b')));
        await tester.pumpAndSettle();
        expect(find.text(l.squads_make_captain), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('squad-member-captain')));
        await tester.pumpAndSettle();
        expect(repo.calls, ['captain:p-b:true']);
      });

      testWidgets('captain (not founder): remove only, approves requests', (
        tester,
      ) async {
        final repo = FakeSquadsRepo()
          ..squads = [squad(owner: 'u-x')]
          ..members = {
            'sq1': [
              member('u-x', 'p-x', role: 'captain'),
              member(me, myProfile, role: 'captain'),
              member('u-b', 'p-b'),
            ],
          }
          ..requests = [
            SquadJoinRequest(
              id: 'r1',
              squadId: 'sq1',
              userId: 'u-c',
              profileId: 'p-c',
              status: 'pending',
              createdAt: DateTime(2026, 12),
            ),
          ];
        final people = FakePeople();
        await pumpSquads(
          tester,
          detail,
          repo: repo,
          people: people,
          locale: locale,
        );
        expect(find.text(l.squads_role_captain), findsOneWidget);
        expect(find.text(l.squads_requests_title), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('squad-request-accept-r1')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('squad-request-decline-r1')),
        );
        await tester.pumpAndSettle();
        expect(people.calls, ['accept:r1:$myProfile', 'decline:r1:$myProfile']);

        await tester.tap(find.byKey(const ValueKey('squad-member-p-b')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('squad-member-captain')),
          findsNothing,
        );
        await tester.tap(find.byKey(const ValueKey('squad-member-remove')));
        await tester.pumpAndSettle();
        expect(repo.calls.last, 'remove:p-b');
      });

      testWidgets('a refused accept shows its message', (tester) async {
        final repo = FakeSquadsRepo()
          ..squads = [squad()]
          ..members = {
            'sq1': [member(me, myProfile, role: 'captain')],
          }
          ..requests = [
            SquadJoinRequest(
              id: 'r1',
              squadId: 'sq1',
              userId: 'u-c',
              profileId: 'p-c',
              status: 'pending',
              createdAt: DateTime(2026, 12),
            ),
          ];
        final people = FakePeople()
          ..fail = const ServerFailure(message: 'requester_benched_or_frozen');
        await pumpSquads(
          tester,
          detail,
          repo: repo,
          people: people,
          locale: locale,
        );
        await tester.tap(find.byKey(const ValueKey('squad-request-accept-r1')));
        await tester.pump();
        expect(find.text(l.squads_err_requester_benched), findsOneWidget);
        await tester.pumpAndSettle(const Duration(seconds: 5));
      });

      testWidgets('member: leave', (tester) async {
        final repo = FakeSquadsRepo()
          ..squads = [squad(owner: 'u-x')]
          ..members = {
            'sq1': [
              member('u-x', 'p-x', role: 'captain'),
              member(me, myProfile),
            ],
          };
        await pumpSquads(tester, detail, repo: repo, locale: locale);
        expect(find.text(l.squads_role_member), findsOneWidget);
        expect(find.byKey(const ValueKey('squad-invite')), findsNothing);
        await tester.tap(find.byKey(const ValueKey('squad-leave')));
        await tester.pumpAndSettle();
        expect(repo.calls, ['remove:$myProfile']);
      });

      testWidgets('non-member: request to join, then pending', (tester) async {
        final repo = FakeSquadsRepo()
          ..squads = [squad(owner: 'u-x')]
          ..members = {
            'sq1': [member('u-x', 'p-x', role: 'captain')],
          };
        await pumpSquads(tester, detail, repo: repo, locale: locale);
        expect(find.text(l.squads_role_none), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('squad-request-join')));
        await tester.pump();
        expect(repo.calls, ['join:sq1:$myProfile']);
        await tester.pumpAndSettle(const Duration(seconds: 5));
        expect(
          find.byKey(const ValueKey('squad-request-pending')),
          findsOneWidget,
        );
      });

      testWidgets('missing squad', (tester) async {
        await pumpSquads(
          tester,
          detail,
          repo: FakeSquadsRepo(),
          locale: locale,
        );
        expect(find.text(l.squads_not_found), findsOneWidget);
      });
    });

    group('[$code] Invite players', () {
      testWidgets('followers minus members and hosts; invite sends', (
        tester,
      ) async {
        final repo = FakeSquadsRepo()
          ..squads = [squad()]
          ..members = {
            'sq1': [
              member(me, myProfile, role: 'captain'),
              member('u-c', 'p-c'),
            ],
          };
        await pumpSquads(
          tester,
          const SquadInviteScreen(squadId: 'sq1'),
          repo: repo,
          locale: locale,
          extra: [
            myProfileIdProvider.overrideWith((ref) async => myProfile),
            followersListProvider.overrideWith(
              (ref, id) async => [
                {
                  'id': 'p-b',
                  'display_name': 'Basel',
                  'persona_type': 'player',
                },
                {
                  'id': 'p-c',
                  'display_name': 'Carim',
                  'persona_type': 'player',
                },
                {
                  'id': 'p-h',
                  'display_name': 'Court Co',
                  'persona_type': 'host',
                },
              ],
            ),
          ],
        );
        expect(find.text(l.squads_invite_followers), findsOneWidget);
        expect(find.text('Basel'), findsOneWidget);
        expect(find.text('Carim'), findsNothing);
        expect(find.text('Court Co'), findsNothing);
        await tester.tap(find.byKey(const ValueKey('squad-invite-send-p-b')));
        await tester.pump();
        expect(repo.calls, ['invite:p-b']);
        expect(find.text(l.squads_invite_sent), findsWidgets);
        await tester.pumpAndSettle(const Duration(seconds: 5));
      });

      // KAN-1074 D2: typed text shows in the field, and 2+ chars search.
      testWidgets('typing shows the text and searches people', (tester) async {
        final repo = FakeSquadsRepo()
          ..squads = [squad()]
          ..members = {
            'sq1': [member(me, myProfile, role: 'captain')],
          };
        await pumpSquads(
          tester,
          const SquadInviteScreen(squadId: 'sq1'),
          repo: repo,
          locale: locale,
          extra: [
            myProfileIdProvider.overrideWith((ref) async => myProfile),
            followersListProvider.overrideWith((ref, id) async => []),
            searchProfilesProvider.overrideWith(
              (ref, p) async => [
                {
                  'id': 'p-z',
                  'display_name': 'Zaid ${p.query}',
                  'persona_type': 'player',
                },
              ],
            ),
          ],
        );
        final field = find.byKey(const ValueKey('squad-invite-search'));
        await tester.tap(field);
        await tester.enterText(
          find.descendant(of: field, matching: find.byType(EditableText)),
          'za',
        );
        await tester.pumpAndSettle();
        final editable = tester.widget<EditableText>(
          find.descendant(of: field, matching: find.byType(EditableText)),
        );
        expect(editable.controller.text, 'za');
        expect(find.text('Zaid za'), findsOneWidget);
      });
    });
  }
}
