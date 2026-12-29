import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// KAN-1084 (CEO): partners show in people search; only the player-only
/// search (invite a player) leaves them, and legacy hosts, out.
void main() {
  test('searchPlayerProfilesProvider drops partners and hosts only', () async {
    final c = ProviderContainer(
      overrides: [
        searchProfilesProvider.overrideWith(
          (ref, params) async => [
            {'id': 'a', 'persona_type': 'contributor'},
            {'id': 'b', 'persona_type': 'partner'},
            {'id': 'c', 'persona_type': 'host'},
            {'id': 'd', 'persona_type': 'player'},
          ],
        ),
      ],
    );
    addTearDown(c.dispose);
    const params = (query: 'ab', currentProfileId: 'me');
    final all = await c.read(searchProfilesProvider(params).future);
    expect(all.map((p) => p['id']), ['a', 'b', 'c', 'd']);
    final players = await c.read(searchPlayerProfilesProvider(params).future);
    expect(players.map((p) => p['id']), ['a', 'd']);
  });
}
