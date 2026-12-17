// KAN-1080: a deleted squad leaves the Squads list at once, not after the
// refetch; a refused delete leaves it there.

import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/features/social/providers.dart'
    show squadsRepositoryProvider;
import 'package:dabbler/features/squads/data/squad_people_source.dart';
import 'package:dabbler/features/squads/presentation/squads_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'squads_fakes.dart';

void main() {
  Future<(ProviderContainer, FakeSquadsRepo)> setUpList() async {
    final repo = FakeSquadsRepo()
      ..squads = [squad()]
      ..members = {
        'sq1': [member(me, myProfile, role: 'captain')],
      };
    final c = ProviderContainer(
      overrides: [
        squadsRepositoryProvider.overrideWithValue(repo),
        squadPeopleSourceProvider.overrideWithValue(FakePeople()),
      ],
    );
    c.listen(visibleSquadCardsProvider, (_, _) {});
    await c.read(mySquadCardsProvider.future);
    return (c, repo);
  }

  List<String> ids(ProviderContainer c) => [
    for (final v in c.read(visibleSquadCardsProvider).value!) v.squad.id,
  ];

  test('successful delete drops the squad before any refetch', () async {
    final (c, repo) = await setUpList();
    addTearDown(c.dispose);
    expect(ids(c), ['sq1']);

    final f = await c.read(squadActionsProvider).delete('sq1', myProfile);
    expect(f, isNull);
    // The backend still returns it (the refetch has not landed yet).
    expect(repo.squads.map((s) => s.id), ['sq1']);
    expect(ids(c), isEmpty);
  });

  test('failed delete keeps the squad', () async {
    final (c, repo) = await setUpList();
    addTearDown(c.dispose);
    repo.fail = const ServerFailure(message: 'nope');

    final f = await c.read(squadActionsProvider).delete('sq1', myProfile);
    expect(f, isNotNull);
    await c.read(mySquadCardsProvider.future);
    expect(ids(c), ['sq1']);
  });
}
