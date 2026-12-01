// KAN-1065 QA: a contributor persona (the unified persona) can use Squads:
// the Profile entry shows, the picker lists its sport cards, and create and
// every RPC act as the contributor's active profile.

import 'package:dabbler/data/models/squad_invite.dart';
import 'package:dabbler/features/squads/presentation/screens/create_squad_screen.dart';
import 'package:dabbler/features/squads/presentation/screens/squad_invites_screen.dart';
import 'package:dabbler/features/squads/presentation/widgets/profile_squads_entry.dart';
import 'package:dabbler/l10n/app_localizations_en.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'squads_fakes.dart';

const contributor = 'p-contrib';

void main() {
  final l = AppLocalizationsEn();

  testWidgets('Profile entry shows for a contributor the backend accepts', (
    tester,
  ) async {
    final people = FakePeople();
    await pumpSquads(
      tester,
      const ProfileSquadsEntry(),
      repo: FakeSquadsRepo(),
      people: people,
      persona: 'contributor',
      profileId: contributor,
    );
    expect(find.byKey(const ValueKey('profile-squads-entry')), findsOneWidget);
    expect(people.actorChecks, [contributor]);
  });

  testWidgets('no entry when actor_is_player says no, or for an organiser', (
    tester,
  ) async {
    await pumpSquads(
      tester,
      const ProfileSquadsEntry(),
      repo: FakeSquadsRepo(),
      people: FakePeople()..contributorIsPlayer = false,
      persona: 'contributor',
      profileId: contributor,
    );
    expect(find.byKey(const ValueKey('profile-squads-entry')), findsNothing);
    await pumpSquads(
      tester,
      const ProfileSquadsEntry(),
      repo: FakeSquadsRepo(),
      persona: 'organiser',
    );
    expect(find.byKey(const ValueKey('profile-squads-entry')), findsNothing);
  });

  testWidgets(
    'picker lists Football and Padel; create runs as the contributor',
    (tester) async {
      final repo = FakeSquadsRepo();
      await pumpSquads(
        tester,
        const CreateSquadScreen(),
        repo: repo,
        persona: 'contributor',
        profileId: contributor,
      );
      expect(find.text(l.squads_no_sports), findsNothing);
      expect(find.text('Football'), findsOneWidget);
      expect(find.text('Padel'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('squad-name')),
        'Night FC',
      );
      await tester.tap(find.byKey(const ValueKey('squad-sport-football')));
      await tester.tap(find.byKey(const ValueKey('squad-create-submit')));
      await tester.pumpAndSettle();
      // rpc_squad_create resolves the actor server-side from the caller.
      expect(repo.calls, ['create:football:Night FC:null:null']);
      expect(find.text('pushed:new-id'), findsOneWidget);
    },
  );

  testWidgets('accepting an invite acts as the contributor profile', (
    tester,
  ) async {
    final repo = FakeSquadsRepo()
      ..squads = [squad(owner: 'u-x')]
      ..invites = [
        SquadInvite(
          id: 'i1',
          squadId: 'sq1',
          toProfileId: contributor,
          toUserId: me,
          createdByProfileId: 'p-x',
          createdAt: DateTime(2026, 12),
          status: 'pending',
        ),
      ];
    await pumpSquads(
      tester,
      const SquadInvitesScreen(),
      repo: repo,
      persona: 'contributor',
      profileId: contributor,
    );
    await tester.tap(find.byKey(const ValueKey('squad-invite-accept-i1')));
    await tester.pumpAndSettle();
    expect(repo.calls, ['respond:i1:accept:$contributor']);
  });
}
