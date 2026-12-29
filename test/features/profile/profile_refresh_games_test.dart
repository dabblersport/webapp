// Pull to refresh on the own profile reads the person's games again.
import 'package:dabbler/data/models/profile/user_profile.dart';
import 'package:dabbler/features/profile/presentation/controllers/organiser_profile_controller.dart';
import 'package:dabbler/features/profile/presentation/models/contributor_profile_data.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';
import '../home/home_test_harness.dart';
import 'profile_followups_1101_support.dart';

class _Organiser extends StateNotifier<OrganiserProfileState>
    implements OrganiserProfileController {
  _Organiser() : super(const OrganiserProfileState());
  @override
  Future<void> loadOrganiserProfiles(String u, {String? profileId}) async {}
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  setUpAll(() async {
    await initHomeTestSupabase();
    await loadRenderFonts();
  });

  testWidgets('pull to refresh reloads the games', (tester) async {
    var reads = 0;
    var games = <ContributorEntity>[];
    await pumpOwnProfile1101(
      tester,
      data: () async {
        reads++;
        return data1101(games);
      },
      overrides: <Override>[
        currentUserProvider.overrideWithValue(
          UserProfile(
            id: 'user-1',
            userId: 'user-1',
            displayName: 'Moataz',
            createdAt: DateTime(2026),
            updatedAt: DateTime(2026),
          ),
        ),
        organiserProfileControllerProvider.overrideWith((ref) => _Organiser()),
      ],
    );
    expect(find.text('Needs attention'), findsNothing);
    final before = reads;

    // A game of theirs now needs players.
    games = frameGames1101(DateTime.now());
    await tester
        .widget<DabblerRefresh>(find.byType(DabblerRefresh))
        .onRefresh();
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(reads, before + 1);
    expect(find.text('Needs attention'), findsOneWidget);
  });
}
