import 'package:dabbler/features/profile/presentation/models/contributor_profile_data.dart';
import 'package:dabbler/features/profile/presentation/models/partner_profile_data.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/own_profile_sport_picker.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/own_profile_stats.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/partner/partner_boxes.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/partner/partner_sections.dart';
import 'package:dabbler/features/ratings/presentation/widgets/rating_summary.dart';
import 'package:dabbler/features/showup_rate/presentation/widgets/showup_rate_section.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_harness.dart';
import 'partner_frames_1115_support.dart';
import 'profile_frames_1113_support.dart' show frameTuesday;
import 'profile_render_support.dart';

/// KAN-1115: the Partner profile's rules.
void main() {
  setUpAll(() async {
    await initHomeTestSupabase();
    await loadProfileFonts();
  });

  DabblerStatTile tile(WidgetTester t, Key k) =>
      t.widget<DabblerStatTile>(find.byKey(k));

  Future<void> tapRow(WidgetTester t, String key) async {
    final Finder row = find.byKey(ValueKey<String>(key));
    await t.ensureVisible(row);
    await t.tap(row);
    await settleProfile(t);
  }

  group('the big box', () {
    testWidgets('is venues with an approved venue', (tester) async {
      await pumpPartner(tester, PartnerFrame.venuesFirst);
      final DabblerStatTile hero = tile(tester, PartnerBoxes.heroKey);
      expect(hero.value, '3');
      expect(hero.label, 'Venues I manage');
      expect(hero.sub, 'Al Quoz Pitches · Reform Padel Club · Safa Courts');
      expect(hero.tone, DabblerStatTileTone.amber);
    });

    testWidgets('is classes and courses without one', (tester) async {
      await pumpPartner(tester, PartnerFrame.classesFirst);
      final DabblerStatTile hero = tile(tester, PartnerBoxes.heroKey);
      expect(hero.value, '46');
      expect(hero.label, 'Classes & courses');
      expect(hero.sub, '38 classes · 8 courses');
      expect(find.byKey(PartnerBoxes.classesKey), findsNothing);
    });

    testWidgets('stays classes at 0 while the only venue is in review', (
      tester,
    ) async {
      await pumpPartner(
        tester,
        PartnerFrame.newAccount,
        payload: partnerJson(venueRows: <Map<String, dynamic>>[kReviewVenue]),
      );
      final DabblerStatTile hero = tile(tester, PartnerBoxes.heroKey);
      expect(hero.value, '0');
      expect(hero.label, 'Classes & courses');
      expect(hero.sub, isNull);
      expect(find.text('Marina Padel Courts'), findsOneWidget);
      expect(find.text('In review'), findsOneWidget);
      expect(find.byType(PartnerEmptyCard), findsNothing);
    });
  });

  group('the box grid', () {
    Future<void> pump(
      WidgetTester tester, {
      int venues = 0,
      int classes = 0,
      int people = 0,
      int games = 0,
    }) => tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: DabblerDesignSystemTheme.withTokens(ThemeData.light()),
        home: DabblerPage(
          body: PartnerBoxes(
            data: PartnerProfileData.fromJson(
              partnerJson(venues: venues, classes: classes, people: people),
            ),
            gamesOrganised: games,
            own: true,
          ),
        ),
      ),
    );

    testWidgets('none: the big box alone, full width', (tester) async {
      await pump(tester, venues: 3);
      expect(find.byType(DabblerStatTile), findsOneWidget);
      expect(tile(tester, PartnerBoxes.heroKey).span, 6);
    });
    testWidgets('one: full width', (tester) async {
      await pump(tester, classes: 46, people: 412);
      expect(find.byType(DabblerStatTile), findsNWidgets(2));
      expect(tile(tester, PartnerBoxes.peopleKey).span, 6);
    });
    testWidgets('two: a half each', (tester) async {
      await pump(tester, classes: 46, people: 412, games: 12);
      expect(tile(tester, PartnerBoxes.heroKey).span, 6);
      expect(tile(tester, PartnerBoxes.peopleKey).span, 3);
      expect(tile(tester, PartnerBoxes.gamesKey).span, 3);
    });
    testWidgets('three: People booked stands tall beside the big box', (
      tester,
    ) async {
      await pump(tester, venues: 3, classes: 46, people: 412, games: 12);
      expect(tile(tester, PartnerBoxes.heroKey).span, 4);
      final DabblerStatTile people = tile(tester, PartnerBoxes.peopleKey);
      expect((people.span, people.rows), (2, 2));
      expect(tile(tester, PartnerBoxes.classesKey).span, 3);
      expect(tile(tester, PartnerBoxes.gamesKey).span, 3);
    });
  });

  testWidgets('a section with nothing in it is not drawn', (tester) async {
    await pumpPartner(tester, PartnerFrame.venuesOnly);
    expect(find.byKey(PartnerSections.venuesKey), findsOneWidget);
    for (final Key k in <Key>[
      PartnerSections.upcomingKey,
      PartnerSections.classesKey,
      PartnerSections.gamesKey,
    ]) {
      expect(find.byKey(k), findsNothing);
    }
    expect(find.byType(OwnProfileSportPicker), findsNothing);
  });

  testWidgets('venues: our rating or New, never Google\'s', (tester) async {
    await pumpPartner(tester, PartnerFrame.venuesOnly);
    expect(find.text('4.7'), findsOneWidget);
    expect(find.text('New'), findsNWidgets(2));
    expect(find.text('3.3'), findsNothing);
  });

  testWidgets('a visitor gets no action and no venue in review', (
    tester,
  ) async {
    await pumpPartner(tester, PartnerFrame.venuesFirst, visitor: true);
    expect(find.text('Safa Courts'), findsOneWidget);
    expect(find.text('Marina Padel Courts'), findsNothing);
    expect(find.text('In review'), findsNothing);
    for (final String action in <String>[
      'Add venue',
      'Calendar',
      'Create class',
      'Create game',
      'Manage',
    ]) {
      expect(find.text(action), findsNothing, reason: action);
    }
    expect(find.text('Venues managed'), findsNWidgets(2));
    expect(find.text('Sports they play'), findsOneWidget);
  });

  testWidgets('a new account: 0, one card, both ways to start', (tester) async {
    final List<String> pushed = await pumpPartner(
      tester,
      PartnerFrame.newAccount,
    );
    expect(find.byType(DabblerStatTile), findsOneWidget);
    expect(find.byType(DabblerSection), findsNothing);
    await tester.tap(find.byKey(PartnerEmptyCard.createClassKey));
    await settleProfile(tester);
    expect(pushed, <String>[RoutePaths.createClass]);
  });

  testWidgets('a new account: Add venue opens the submission form', (
    tester,
  ) async {
    final List<String> pushed = await pumpPartner(
      tester,
      PartnerFrame.newAccount,
    );
    await tester.tap(find.byKey(PartnerEmptyCard.addVenueKey));
    await settleProfile(tester);
    expect(pushed, <String>[RoutePaths.createVenueSubmission]);
  });

  for (final bool visitor in <bool>[false, true]) {
    testWidgets('a failed read asks to retry, no zeros (visitor $visitor)', (
      tester,
    ) async {
      int reads = 0;
      await pumpPartner(
        tester,
        PartnerFrame.classesFirst,
        visitor: visitor,
        read: () async {
          if (reads++ == 0) throw StateError('down');
          return PartnerProfileData.fromJson(
            framePayload(PartnerFrame.classesFirst),
          );
        },
      );
      expect(find.byKey(PartnerBoxesFailed.retryKey), findsOneWidget);
      expect(find.byKey(PartnerBoxes.heroKey), findsNothing);
      expect(find.text('0'), findsNothing);
      await tester.tap(find.byKey(PartnerBoxesFailed.retryKey));
      await settleProfile(tester);
      expect(find.byKey(PartnerBoxes.heroKey), findsOneWidget);
    });
  }

  testWidgets('cancelled and unpublished classes are not listed', (
    tester,
  ) async {
    await pumpPartner(
      tester,
      PartnerFrame.classesFirst,
      payload: partnerJson(
        classes: 1,
        classRows: <Map<String, dynamic>>[
          classRow('a', 'Live', 19, 17, 'Park', 'حديقة', 1, 8),
          classRow(
            'b',
            'Called off',
            20,
            17,
            'Park',
            'حديقة',
            1,
            8,
            status: 'cancelled',
          ),
          classRow(
            'c',
            'Hidden',
            20,
            17,
            'Park',
            'حديقة',
            1,
            8,
            published: false,
          ),
        ],
      ),
      games: <ContributorEntity>[],
    );
    expect(find.text('Live'), findsWidgets);
    expect(
      find.descendant(
        of: find.byKey(PartnerSections.classesKey),
        matching: find.byType(DabblerProfileRow),
      ),
      findsOneWidget,
    );
  });

  test('Upcoming: classes and games together, until they have ended', () {
    final DateTime tue = frameTuesday();
    final DateTime now = DateTime(tue.year, tue.month, 19, 12, 30);
    ContributorEntity game(String id, DateTime at) => ContributorEntity(
      kind: ContributorEntityKind.game,
      id: id,
      startAt: at,
      endAt: at.add(const Duration(hours: 1)),
      isOrganiser: true,
    );
    PartnerSession session(String id, DateTime at) => PartnerSession(
      classId: id,
      title: id,
      startAt: at,
      endAt: at.add(const Duration(hours: 1)),
      capacity: 8,
      booked: 1,
    );
    PartnerLists lists({bool more = false}) => PartnerLists.of(
      data: PartnerProfileData(
        counts: const PartnerCounts(),
        upcoming: <PartnerSession>[
          session('over', now.subtract(const Duration(hours: 3))),
          session('on now', now.subtract(const Duration(minutes: 20))),
          session('later', now.add(const Duration(days: 2))),
        ],
        upcomingHasMore: more,
      ),
      games: <ContributorEntity>[
        game('ended game', now.subtract(const Duration(hours: 2))),
        game('running game', now.subtract(const Duration(minutes: 40))),
        game('next game', now.add(const Duration(days: 1))),
        game('far game', now.add(const Duration(days: 9))),
      ],
      own: true,
      now: now,
    );
    List<String> ids(PartnerLists l) => <String>[
      for (final PartnerUpcoming u in l.upcoming)
        u.session?.classId ?? u.game!.id,
    ];
    expect(ids(lists()), <String>[
      'running game',
      'on now',
      'next game',
      'later',
      'far game',
    ]);
    // With more sessions than the read holds, nothing past its last one.
    expect(ids(lists(more: true)).last, 'later');
    expect(lists().gamesOrganised, 4);
  });

  group('taps', () {
    const Map<String, (String, String)> own = <String, (String, String)>{
      'partner-venue-v1': ('/sports/venues/v1', '/sports/venues/v1'),
      'partner-session-c2': ('/classes/c2/manage', '/classes/c2'),
      'partner-class-c2': ('/classes/c2/manage', '/classes/c2'),
      'partner-class-c1': ('/courses/course-c1/manage', '/courses/course-c1'),
      'partner-game-thu': ('/sports/games/thu', '/sports/games/thu'),
    };
    for (final MapEntry<String, (String, String)> e in own.entries) {
      for (final bool visitor in <bool>[false, true]) {
        testWidgets('${e.key} (visitor $visitor)', (tester) async {
          final List<String> pushed = await pumpPartner(
            tester,
            PartnerFrame.venuesFirst,
            visitor: visitor,
          );
          await tapRow(tester, e.key);
          expect(pushed, <String>[visitor ? e.value.$2 : e.value.$1]);
        });
      }
    }
    testWidgets('a venue in review opens its submission', (tester) async {
      final List<String> pushed = await pumpPartner(
        tester,
        PartnerFrame.venuesFirst,
      );
      await tapRow(tester, 'partner-venue-v4');
      expect(pushed, <String>['/venue-submissions/v4']);
    });
  });

  testWidgets('a sport chip selects itself and changes nothing else', (
    tester,
  ) async {
    await pumpPartner(tester, PartnerFrame.classesFirst);
    await tester.tap(find.text('Football').first);
    await settleProfile(tester);
    expect(
      tester
          .widget<OwnProfileSportPicker>(find.byType(OwnProfileSportPicker))
          .selectedId,
      'sport-football',
    );
    expect(tile(tester, PartnerBoxes.heroKey).value, '46');
    expect(find.text('Junior Football Skills'), findsNWidgets(2));
  });

  for (final String persona in <String>['partner', 'host']) {
    testWidgets('$persona: the older Partner pieces are gone', (tester) async {
      await pumpPartner(tester, PartnerFrame.classesFirst, persona: persona);
      expect(find.byType(PartnerBoxes), findsOneWidget);
      expect(find.byType(OwnProfileStats), findsNothing);
      expect(find.byType(ShowUpRateSection), findsNothing);
      expect(find.byType(RatingSummary), findsNothing);
      expect(find.text('Partner'), findsNothing);
    });
  }
}
