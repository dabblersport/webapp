// KAN-1101: the Contributor profile follows `Profiles.dc.html` for the bento
// grid, the followed sports, Needs attention, the name's face, the Squads row
// and an owner with a history but nothing coming.
import 'package:dabbler/features/games/presentation/controllers/game_counts.dart';
import 'package:dabbler/features/profile/presentation/models/contributor_profile_data.dart';
import 'package:dabbler/features/profile/presentation/providers/contributor_profile_provider.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/own_profile_followed_sports.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/profile_game_cards.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/visitor/contributor_visitor_sections.dart';
import 'package:dabbler/features/showup_rate/domain/showup_rate.dart';
import 'package:dabbler/features/social/providers/post_providers.dart'
    show sportsProvider;
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';
import '../home/home_test_harness.dart';
import 'profile_followups_1101_support.dart';
import 'profile_render_support.dart';

const ShowUpRate _rate = ShowUpRate(
  confirmed: 25,
  attended: 24,
  noShows: 1,
  rate: 96,
  enough: true,
);

void main() {
  setUpAll(() async {
    await initHomeTestSupabase();
    await loadRenderFonts();
  });

  final DateTime now = DateTime.now();

  Finder tile(String label) => find.ancestor(
    of: find.text(label),
    matching: find.byType(DabblerStatTile),
  );

  group('Needs attention', () {
    GameCountRow row(
      String id,
      DateTime at, {
      bool org = true,
      bool cancelled = false,
      int? n = 7,
      int? cap = 8,
    }) => GameCountRow(
      id: id,
      startAt: at,
      isCancelled: cancelled,
      isOrganiser: org,
      rosterCount: n,
      capacity: cap,
    );

    test('lists only organised, unfilled games within three days', () {
      final DateTime at = DateTime(2027, 1, 19, 9, 41);
      final List<GameCountRow> got = gamesNeedingPlayers(<GameCountRow>[
        // The frame's Thursday and Saturday games.
        row('thu', DateTime(2027, 1, 21, 20), n: 10, cap: 12),
        row('sat', DateTime(2027, 1, 23, 9)),
        row('soon', DateTime(2027, 1, 19, 16)),
        row('full', DateTime(2027, 1, 20, 9), n: 8),
        row('unknown', DateTime(2027, 1, 20, 9), n: null),
        row('joined', DateTime(2027, 1, 20, 9), org: false),
        row('cancelled', DateTime(2027, 1, 20, 9), cancelled: true),
        row('past', DateTime(2027, 1, 18, 9)),
      ], now: at);
      expect(got.map((GameCountRow r) => r.id), <String>['soon', 'thu']);
    });

    testWidgets('one row, in the frame\'s words, on the error tone', (
      tester,
    ) async {
      await pumpOwnProfile1101(
        tester,
        data: () async => data1101(frameGames1101(now)),
      );
      expect(find.text('Needs attention'), findsOneWidget);
      expect(find.text('Only you can see this'), findsOneWidget);
      expect(find.byType(ProfileAttentionGameRow), findsOneWidget);
      final DabblerProfileRow r = tester.widget(
        find.descendant(
          of: find.byType(ProfileAttentionGameRow),
          matching: find.byType(DabblerProfileRow),
        ),
      );
      expect(r.title, endsWith('day football is two players short'));
      expect(r.subtitle, 'Invite people you have played with');
      expect(r.tag, 'Needs players');
      expect(r.lead, '2d');
      expect(r.leadCaption, 'left');
      expect(r.tone, DabblerProfileRowTone.error);
    });

    testWidgets('no short game, no section', (tester) async {
      await pumpOwnProfile1101(
        tester,
        data: () async => data1101(<ContributorEntity>[
          game1101(
            'full',
            now.add(const Duration(days: 1)),
            org: true,
            n: 8,
            cap: 8,
          ),
        ]),
      );
      expect(find.text('Needs attention'), findsNothing);
      expect(find.text('Games I organise'), findsOneWidget);
    });
  });

  group('Followed sports', () {
    testWidgets('own: the sports followed and not played, above Upcoming', (
      tester,
    ) async {
      await pumpOwnProfile1101(
        tester,
        data: () async => data1101(frameGames1101(now)),
      );
      expect(find.text('Follows — news and results, no stats'), findsOneWidget);
      final OwnProfileFollowedSports w = tester.widget(
        find.byType(OwnProfileFollowedSports),
      );
      expect(w.sports.map((s) => s.nameEn), <String>['Basketball', 'Running']);
      expect(
        tester.getBottomLeft(find.byType(OwnProfileFollowedSports)).dy + 12,
        tester
            .getTopLeft(
              find.ancestor(
                of: find.text('Upcoming'),
                matching: find.byType(DabblerSection),
              ),
            )
            .dy,
      );
    });

    testWidgets('a visitor sees them too, never without the played list', (
      tester,
    ) async {
      for (final bool known in <bool>[true, false]) {
        await pumpProfileScreen(
          tester,
          SingleChildScrollView(
            key: ValueKey<bool>(known),
            child: ContributorVisitorSections(
              userId: known ? 'u' : 'u2',
              profileId: 'p',
              interests: kSports1101,
            ),
          ),
          const Locale('en'),
          overrides: [
            sportsProvider.overrideWith((ref) async => kSports1101),
            contributorProfileProvider.overrideWith(
              (ref, args) async => ContributorProfileData(
                profileId: 'p',
                isOwner: false,
                games: const SourceData<List<ContributorEntity>>(
                  <ContributorEntity>[],
                ),
                meetups: const SourceData<List<ContributorEntity>>(
                  <ContributorEntity>[],
                ),
                sports: args.userId == 'u'
                    ? const SourceData<List<ContributorSport>>(
                        <ContributorSport>[
                          ContributorSport(sportId: 'sport-padel'),
                          ContributorSport(sportId: 'sport-football'),
                        ],
                      )
                    : SourceFailed<List<ContributorSport>>(StateError('x')),
              ),
            ),
          ],
        );
        expect(
          find.byType(OwnProfileFollowedSports),
          known ? findsOneWidget : findsNothing,
        );
        if (known) {
          expect(find.text('Basketball'), findsOneWidget);
          expect(find.text('Running'), findsOneWidget);
        }
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });
  });

  group('The name keeps its display face', () {
    for (final (String locale, String name, String face)
        in const <(String, String, String)>[
          ('en', 'Moataz', 'Gloock'),
          ('ar', 'Moataz', 'Gloock'),
          ('ar', 'معتز مصطفى', 'Wingx'),
          ('en', 'معتز مصطفى', 'Wingx'),
        ]) {
      testWidgets('$name in $locale is $face', (tester) async {
        await pumpOwnProfile1101(
          tester,
          locale: Locale(locale),
          name: name,
          data: () async => data1101(<ContributorEntity>[]),
        );
        final RichText t = tester.widget(
          find
              .descendant(of: find.text(name), matching: find.byType(RichText))
              .first,
        );
        expect(t.text.style!.fontFamily, endsWith('/$face'));
        // Still at the page's inline start, beside the avatar.
        final Rect box = tester.getRect(find.text(name));
        final Rect avatar = tester.getRect(find.byType(DabblerAvatar).first);
        expect(
          locale == 'ar' ? avatar.left - box.right : box.left - avatar.right,
          closeTo(DabblerSpacing.space5, 0.5),
        );
      });
    }
  });

  testWidgets('no Squads row and no My classes action (KAN-1113)', (
    tester,
  ) async {
    await pumpOwnProfile1101(
      tester,
      data: () async => data1101(frameGames1101(now)),
    );
    expect(tester.getTopLeft(find.text('Upcoming')).dx, DabblerSpacing.space6);
    expect(find.text('Squads'), findsNothing);
    expect(find.bySemanticsLabel('My classes'), findsNothing);
    // The bar holds Back and Settings, nothing else.
    expect(
      find.descendant(
        of: find.byType(DabblerNavigationTopBar),
        matching: find.byType(DabblerIcon),
      ),
      findsNWidgets(2),
    );
  });

  group('The bento grid', () {
    testWidgets('Played over Organised beside the hero, then a full row', (
      tester,
    ) async {
      await pumpOwnProfile1101(
        tester,
        rate: _rate,
        data: () async => data1101(frameGames1101(now)),
      );
      final Rect hero = tester.getRect(tile('Games & meetups'));
      final Rect played = tester.getRect(tile('Played'));
      final Rect organised = tester.getRect(tile('Organised'));
      final Rect show = tester.getRect(tile('Show-up rate').first);
      final Rect sports = tester.getRect(tile('Sport profiles'));
      // Four games and one meetup.
      expect(
        find.descendant(of: tile('Games & meetups'), matching: find.text('5')),
        findsOneWidget,
      );
      expect(played.top, hero.top);
      expect(organised.bottom, hero.bottom);
      expect(show.top, sports.top);
      expect(show.left, hero.left);
      expect(sports.right, closeTo(organised.right, 0.01));
      expect(show.width, closeTo(sports.width, 0.01));
      expect(find.text('Sports played'), findsNothing);
      // KAN-1113: Minutes played sits between them.
      final Rect minutes = tester.getRect(tile('Minutes played'));
      expect(minutes.top, show.top);
      expect(minutes.left, greaterThan(show.right));
      expect(minutes.right, lessThan(sports.left));
    });

    testWidgets('no rate yet is a dash, and the row stays whole', (
      tester,
    ) async {
      await pumpOwnProfile1101(
        tester,
        data: () async => data1101(frameGames1101(now)),
      );
      expect(
        find.descendant(
          of: tile('Show-up rate').first,
          matching: find.text('\u2014'),
        ),
        findsOneWidget,
      );
      expect(tile('Sport profiles'), findsOneWidget);
    });

    testWidgets('a chosen sport narrows the tiles', (tester) async {
      await pumpOwnProfile1101(
        tester,
        data: () async => data1101(frameGames1101(now)),
      );
      await tester.tap(find.text('Football').first);
      await settleProfile(tester);
      expect(tile('Football games & meetups'), findsOneWidget);
      expect(
        find.descendant(of: tile('Organised'), matching: find.text('1')),
        findsOneWidget,
      );
      // KAN-1113: the row keeps its three tiles. Partners replaces Sport
      // profiles; it and the rate have no per-sport source, so a dash.
      expect(find.byType(DabblerStatTile), findsNWidgets(6));
      expect(tile('Sport profiles'), findsNothing);
      for (final String label in <String>['Show-up rate', 'Partners']) {
        expect(
          find.descendant(of: tile(label), matching: find.text('\u2014')),
          findsOneWidget,
        );
      }
    });

    testWidgets('a failed read is a retry that reads again', (tester) async {
      int reads = 0;
      await pumpOwnProfile1101(
        tester,
        data: () async {
          reads++;
          if (reads > 1) return data1101(frameGames1101(now));
          return ContributorProfileData(
            profileId: 'profile-c',
            isOwner: true,
            games: SourceFailed<List<ContributorEntity>>(StateError('x')),
            meetups: const SourceData<List<ContributorEntity>>(
              <ContributorEntity>[],
            ),
            sports: const SourceData<List<ContributorSport>>(
              <ContributorSport>[],
            ),
          );
        },
      );
      expect(find.byType(DabblerStatTile), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await settleProfile(tester);
      expect(reads, 2);
      expect(tile('Played'), findsOneWidget);
    });
  });

  group('Nothing upcoming', () {
    const String copy = 'No games yet. Join one nearby or create your own.';

    testWidgets('a new user sees the invitation', (tester) async {
      await pumpOwnProfile1101(
        tester,
        data: () async => data1101(<ContributorEntity>[]),
      );
      expect(find.text(copy), findsOneWidget);
      expect(find.text('Find a game'), findsOneWidget);
    });

    testWidgets('an account that has played does not', (tester) async {
      await pumpOwnProfile1101(
        tester,
        data: () async => data1101(<ContributorEntity>[
          game1101('old', DateTime(2026), play: true),
        ]),
      );
      expect(find.text(copy), findsNothing);
      expect(find.text('Upcoming'), findsNothing);
    });
  });

  testWidgets('Arabic draws every new string', (tester) async {
    await pumpOwnProfile1101(
      tester,
      locale: const Locale('ar'),
      rate: _rate,
      data: () async => data1101(frameGames1101(now)),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('محتاج انتباهك'), findsOneWidget);
    expect(find.text('يومين'), findsOneWidget);
    expect(find.textContaining('ناقصك لاعبين في ماتش'), findsOneWidget);
    expect(
      find.text('رياضات متابَعة — أخبار ونتايج، من غير إحصائيات'),
      findsOneWidget,
    );
  });
}
