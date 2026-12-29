import 'package:dabbler/features/games/presentation/controllers/game_counts.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/own_profile_stats.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'profile_render_support.dart';

const GameCounts _zeros = GameCounts(played: 0, organised: 0, upcoming: 0);
const GameCounts _some = GameCounts(played: 3, organised: 1, upcoming: 2);

/// The Contributor bento's own states (retry, dash, zero) are covered in
/// `profile_followups_1101_test.dart`.
void main() {
  setUpAll(loadProfileFonts);

  testWidgets('the other personas draw no Contributor tiles', (tester) async {
    await pumpProfileScreen(
      tester,
      const Scaffold(
        body: SingleChildScrollView(
          child: OwnProfileStats(posts: 7, sportsCount: 2),
        ),
      ),
      const Locale('en'),
    );
    expect(find.text('Organised'), findsNothing);
    expect(find.text('Upcoming'), findsNothing);
    expect(find.text('0'), findsNothing);
  });

  test('only a real answer of zero is a new contributor', () {
    expect(ownProfileIsNewContributor(const AsyncData(_zeros)), isTrue);
    expect(ownProfileIsNewContributor(const AsyncData(_some)), isFalse);
    expect(
      ownProfileIsNewContributor(
        AsyncError<GameCounts>(Exception('boom'), StackTrace.empty),
      ),
      isFalse,
    );
    expect(ownProfileIsNewContributor(const AsyncLoading()), isFalse);
    expect(ownProfileIsNewContributor(null), isFalse);
  });
}
