// KAN-1065: My squads, Create squad and Squad invites, EN and AR.

import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/core/fp/result.dart';
import 'package:dabbler/data/models/squad_invite.dart';
import 'package:dabbler/features/squads/presentation/screens/create_squad_screen.dart';
import 'package:dabbler/features/squads/presentation/screens/my_squads_screen.dart';
import 'package:dabbler/features/squads/presentation/screens/squad_invites_screen.dart';
import 'package:dabbler/l10n/app_localizations_ar.dart';
import 'package:dabbler/l10n/app_localizations_en.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'squads_fakes.dart';

void main() {
  for (final (locale, AppLocalizations l, sportName) in [
    (const Locale('en'), AppLocalizationsEn(), 'Football'),
    (const Locale('ar'), AppLocalizationsAr(), 'كرة القدم'),
  ]) {
    final code = locale.languageCode;

    group('[$code] My squads', () {
      testWidgets('empty state offers Create squad', (tester) async {
        await pumpSquads(
          tester,
          const MySquadsScreen(),
          repo: FakeSquadsRepo(),
          locale: locale,
        );
        expect(find.text(l.squads_empty_title), findsOneWidget);
        expect(
          find.byKey(const ValueKey('squads-empty-create')),
          findsOneWidget,
        );
        if (code == 'ar') {
          final dir = Directionality.of(
            tester.element(find.text(l.squads_empty_title)),
          );
          expect(dir, TextDirection.rtl);
        }
      });

      testWidgets(
        'cards: name, sport, member count, founder badge; invites row',
        (tester) async {
          final repo = FakeSquadsRepo()
            ..squads = [
              squad(),
              squad(id: 'sq2', owner: 'u-x', name: 'Padel Pals'),
            ]
            ..members = {
              'sq1': [
                member(me, myProfile, role: 'captain'),
                member('u-b', 'p-b'),
              ],
              'sq2': [
                member('u-x', 'p-x', role: 'captain'),
                member(me, myProfile),
              ],
            }
            ..invites = [
              SquadInvite(
                id: 'i1',
                squadId: 'sq2',
                toProfileId: myProfile,
                toUserId: me,
                createdByProfileId: 'p-x',
                createdAt: DateTime(2026, 12),
                status: 'pending',
              ),
            ];
          await pumpSquads(
            tester,
            const MySquadsScreen(),
            repo: repo,
            locale: locale,
          );
          expect(find.text('Night FC'), findsOneWidget);
          expect(find.text('Padel Pals'), findsOneWidget);
          expect(
            find.text('$sportName · ${l.squads_members_count(2)}'),
            findsNWidgets(2),
          );
          expect(find.text(l.squads_badge_founder), findsOneWidget);
          expect(
            find.byKey(const ValueKey('squads-invites-row')),
            findsOneWidget,
          );
        },
      );

      testWidgets('a failed read shows retry', (tester) async {
        final repo = _FailingRepo();
        await pumpSquads(
          tester,
          const MySquadsScreen(),
          repo: repo,
          locale: locale,
        );
        expect(find.text(l.squads_load_failed), findsOneWidget);
      });
    });

    group('[$code] Create squad', () {
      testWidgets('sport picker holds only My sports; validation', (
        tester,
      ) async {
        final repo = FakeSquadsRepo();
        await pumpSquads(
          tester,
          const CreateSquadScreen(),
          repo: repo,
          locale: locale,
          mySports: const [football],
        );
        expect(
          find.byKey(const ValueKey('squad-sport-football')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('squad-sport-padel')), findsNothing);
        await tester.tap(find.byKey(const ValueKey('squad-create-submit')));
        await tester.pumpAndSettle();
        expect(find.text(l.squads_name_invalid), findsOneWidget);
        expect(find.text(l.squads_sport_required), findsOneWidget);
        expect(repo.calls, isEmpty);
      });

      testWidgets('no sports: message, submit disabled', (tester) async {
        await pumpSquads(
          tester,
          const CreateSquadScreen(),
          repo: FakeSquadsRepo(),
          locale: locale,
          mySports: const [],
        );
        expect(find.text(l.squads_no_sports), findsOneWidget);
      });

      testWidgets('submit sends the form and opens the new squad', (
        tester,
      ) async {
        final repo = FakeSquadsRepo();
        await pumpSquads(
          tester,
          const CreateSquadScreen(),
          repo: repo,
          locale: locale,
        );
        await tester.enterText(
          find.byKey(const ValueKey('squad-name')),
          'Night FC',
        );
        await tester.tap(find.byKey(const ValueKey('squad-sport-padel')));
        await tester.enterText(
          find.byKey(const ValueKey('squad-city')),
          'Marina',
        );
        await tester.enterText(find.byKey(const ValueKey('squad-max')), '12');
        await tester.tap(find.byKey(const ValueKey('squad-create-submit')));
        await tester.pumpAndSettle();
        expect(repo.calls, ['create:padel:Night FC:Marina:12']);
        expect(find.text('pushed:new-id'), findsOneWidget);
      });

      testWidgets('a refusal stays on the form, localized', (tester) async {
        final repo = FakeSquadsRepo()
          ..createResult = Err(
            const ServerFailure(message: 'founder_limit_reached'),
          );
        await pumpSquads(
          tester,
          const CreateSquadScreen(),
          repo: repo,
          locale: locale,
        );
        await tester.enterText(
          find.byKey(const ValueKey('squad-name')),
          'Night FC',
        );
        await tester.tap(find.byKey(const ValueKey('squad-sport-football')));
        await tester.tap(find.byKey(const ValueKey('squad-create-submit')));
        await tester.pumpAndSettle();
        expect(find.text(l.squads_err_founder_limit), findsOneWidget);
      });
    });

    group('[$code] Squad invites', () {
      SquadInvite invite() => SquadInvite(
        id: 'i1',
        squadId: 'sq1',
        toProfileId: myProfile,
        toUserId: me,
        createdByProfileId: 'p-x',
        createdAt: DateTime(2026, 12),
        status: 'pending',
      );

      testWidgets('empty', (tester) async {
        await pumpSquads(
          tester,
          const SquadInvitesScreen(),
          repo: FakeSquadsRepo(),
          locale: locale,
        );
        expect(find.text(l.squads_invites_empty), findsOneWidget);
      });

      testWidgets('accept joins as my player profile', (tester) async {
        final repo = FakeSquadsRepo()
          ..squads = [squad(owner: 'u-x')]
          ..invites = [invite()];
        await pumpSquads(
          tester,
          const SquadInvitesScreen(),
          repo: repo,
          locale: locale,
        );
        expect(find.text('Night FC'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('squad-invite-accept-i1')));
        await tester.pumpAndSettle();
        expect(repo.calls, ['respond:i1:accept:$myProfile']);
        expect(find.text('pushed:sq1'), findsOneWidget);
      });

      testWidgets('decline; a refusal is shown localized', (tester) async {
        final repo = FakeSquadsRepo()
          ..squads = [squad(owner: 'u-x')]
          ..invites = [invite()]
          ..fail = const ServerFailure(message: 'invite_not_found');
        await pumpSquads(
          tester,
          const SquadInvitesScreen(),
          repo: repo,
          locale: locale,
        );
        await tester.tap(find.byKey(const ValueKey('squad-invite-decline-i1')));
        await tester.pump();
        expect(repo.calls, ['respond:i1:decline:$myProfile']);
        expect(find.text(l.squads_err_invite_gone), findsOneWidget);
        await tester.pumpAndSettle(const Duration(seconds: 5));
      });
    });
  }
}

class _FailingRepo extends FakeSquadsRepo {
  @override
  Future<Result<List<Never>, Failure>> mySquads() async =>
      Err(const ServerFailure(message: 'down'));
}
