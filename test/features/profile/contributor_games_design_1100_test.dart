import 'package:dabbler/features/games/presentation/controllers/game_counts.dart';
import 'package:dabbler/features/profile/presentation/models/contributor_profile_data.dart';
import 'package:dabbler/features/profile/presentation/providers/contributor_profile_provider.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/contributor_games_sections.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/profile_game_cards.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'profile_render_support.dart';

/// KAN-1100: the Contributor game lists follow `Profiles.dc.html` — date
/// cards with time, place and headcount; organiser rows with how full they
/// are and Open / Full; the owner's live games only.
void main() {
  setUpAll(loadProfileFonts);

  final DateTime now = DateTime(2027, 1, 18, 12);

  GameCountRow row(
    String id,
    DateTime at, {
    bool org = false,
    bool play = false,
    int? n,
    int? cap,
    String? series,
  }) => GameCountRow(
    id: id,
    title: 'Game $id',
    startAt: at,
    isCancelled: false,
    isOrganiser: org,
    participation: play ? GameParticipation.joined : null,
    venueName: 'Al Quoz Pitches',
    rosterCount: n,
    capacity: cap,
    seriesFrequency: series,
  );

  Future<void> pump(
    WidgetTester tester,
    List<GameCountRow> rows, {
    Locale locale = const Locale('en'),
  }) => pumpProfileScreen(
    tester,
    SingleChildScrollView(
      child: ContributorGamesSections(
        counts: computeGameCounts(rows, now: now),
        now: now,
      ),
    ),
    locale,
    height: 1400,
  );

  testWidgets('Upcoming cards carry time, venue, headcount and the role', (
    tester,
  ) async {
    await pump(tester, <GameCountRow>[
      row('a', DateTime(2027, 1, 19, 19), play: true, n: 3, cap: 4),
      row('b', DateTime(2027, 1, 21, 20), org: true, n: 10, cap: 12),
    ]);
    expect(find.text('Games you joined and games you organise'), findsOne);
    expect(find.text('Calendar'), findsOne);
    expect(find.text('7:00 PM · Al Quoz Pitches · 3/4'), findsOne);
    expect(find.text('Playing'), findsOne);
    expect(find.text('Organising'), findsOne);
    expect(find.text('Tue'), findsOne);
    expect(find.text('19'), findsOne);
  });

  testWidgets('Games I organise: filled, Open / Full, schedule, past kept', (
    tester,
  ) async {
    await pump(tester, <GameCountRow>[
      row(
        'w',
        DateTime(2027, 1, 21, 20),
        org: true,
        n: 10,
        cap: 12,
        series: 'weekly',
      ),
      row('f', DateTime(2027, 1, 22, 20), org: true, n: 8, cap: 8),
      row('old', DateTime(2027, 1, 1, 20), org: true, n: 2, cap: 8),
    ]);
    expect(find.text('Recurring and one-off'), findsOne);
    expect(find.text('Create game'), findsNothing);
    // KAN-1119: three rows fit, so there is nothing more to view.
    expect(find.text('View all'), findsNothing);
    expect(find.text('Ended'), findsOne);
    expect(find.text('10/12'), findsOne);
    expect(find.text('filled'), findsNWidgets(3));
    expect(find.text('Open'), findsOne);
    expect(find.text('Full'), findsOne);
    expect(find.text('Weekly, Thu 8:00 PM · Al Quoz Pitches'), findsOne);
    expect(find.text('Fri 22 Jan, 8:00 PM · Al Quoz Pitches'), findsOne);
    expect(find.text('Fri 1 Jan, 8:00 PM · Al Quoz Pitches'), findsOne);
    expect(
      find.byKey(const ValueKey<String>('contributor-organised-old')),
      findsOne,
    );
  });

  List<GameCountRow> mixed() => <GameCountRow>[
    row('p1', DateTime(2027, 1, 1, 20), org: true, n: 2, cap: 8),
    row('u2', DateTime(2027, 1, 25, 20), org: true, n: 2, cap: 8),
    row('p2', DateTime(2027, 1, 10, 20), org: true, n: 8, cap: 8),
    row('u1', DateTime(2027, 1, 20, 20), org: true, n: 3, cap: 8),
  ];

  Future<void> expectOrder(WidgetTester tester, Locale locale) async {
    await pump(tester, mixed(), locale: locale);
    double y(String id) => tester
        .getTopLeft(find.byKey(ValueKey<String>('contributor-organised-$id')))
        .dy;
    expect(y('u1') < y('u2'), isTrue);
    expect(y('u2') < y('p2'), isTrue);
    // KAN-1119: three rows, the oldest left to View all.
    expect(
      find.byKey(const ValueKey<String>('contributor-organised-p1')),
      findsNothing,
    );
    expect(find.byType(ProfileOrganisedGameRow), findsNWidgets(3));
    expect(
      find.text(locale.languageCode == 'ar' ? 'عرض الكل' : 'View all'),
      findsOne,
    );
    expect(find.text(locale.languageCode == 'ar' ? 'خلصت' : 'Ended'), findsOne);
  }

  testWidgets('organised order: upcoming soonest, then past newest (EN)', (
    tester,
  ) async {
    await expectOrder(tester, const Locale('en'));
    // Two upcoming open rows carry the pill; the past one says Ended.
    expect(find.text('Open'), findsNWidgets(2));
    expect(find.text('Full'), findsNothing);
  });

  testWidgets('organised order: upcoming soonest, then past newest (AR)', (
    tester,
  ) async {
    await expectOrder(tester, const Locale('ar'));
  });

  for (final Locale l in const <Locale>[Locale('en'), Locale('ar')]) {
    testWidgets('only past organised games: rows, no empty state ($l)', (
      tester,
    ) async {
      await pump(tester, <GameCountRow>[
        row('p1', DateTime(2027, 1, 1, 20), org: true, n: 8, cap: 8),
      ], locale: l);
      expect(
        find.byKey(const ValueKey<String>('contributor-organised-p1')),
        findsOne,
      );
      expect(
        find.byKey(const ValueKey<String>('contributor-upcoming-empty')),
        findsNothing,
      );
    });
  }

  test('v_game_card rows carry venue (area as fallback), capacity, roster '
      'and series', () {
    final List<ContributorEntity> e = gameRowsToEntities(
      <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'g',
          'start_at': '2027-01-21T16:00:00Z',
          'is_creator': true,
          'area_name': 'Al Quoz',
          'capacity': 12,
          'roster_count': 10,
          'series_frequency': 'weekly',
        },
      ],
      isOwn: true,
      profileId: 'p',
      rostered: const <String>{},
    );
    expect(e.single.venueName, 'Al Quoz');
    expect(e.single.capacity, 12);
    expect(e.single.rosterCount, 10);
    expect(e.single.seriesFrequency, 'weekly');
  });
}
