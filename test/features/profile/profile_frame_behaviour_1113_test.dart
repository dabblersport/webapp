import 'package:dabbler/features/profile/presentation/models/contributor_profile_data.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/contributor_bento.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/own_profile_header.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/visitor/contributor_visitor_mutuals.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_harness.dart';
import 'profile_frames_1113_support.dart';
import 'profile_render_support.dart';

/// KAN-1113: what the agreed profile frames add, checked as behaviour.
void main() {
  setUpAll(() async {
    await initHomeTestSupabase();
    await loadProfileFonts();
  });

  testWidgets('owner: the hero opens Games history', (tester) async {
    final List<String> pushed = await pumpProfileFrame(
      tester,
      ProfileFrame.own,
    );
    await tester.tap(find.byKey(ContributorBento.heroKey));
    await settleProfile(tester);
    expect(pushed.single, RoutePaths.gamesHistory);
  });

  testWidgets('owner: Show-up rate opens "How it\'s counted"', (tester) async {
    await pumpProfileFrame(tester, ProfileFrame.own);
    expect(find.text('25 confirmed'), findsNothing);
    await tester.tap(find.byKey(ContributorBento.showUpKey));
    await settleProfile(tester);
    expect(find.byType(DabblerSheet), findsOneWidget);
  });

  testWidgets('new user: the hero opens too and the second row is not drawn', (
    tester,
  ) async {
    final List<String> pushed = await pumpProfileFrame(
      tester,
      ProfileFrame.newUser,
    );
    expect(find.byType(DabblerStatTile), findsNWidgets(3));
    expect(find.text('Your first post shows up here.'), findsOneWidget);
    await tester.tap(find.byKey(ContributorBento.heroKey));
    await settleProfile(tester);
    expect(pushed, <String>[RoutePaths.gamesHistory]);
  });

  testWidgets('the city pill goes when there is no city', (tester) async {
    await pumpProfileFrame(
      tester,
      ProfileFrame.own,
      withPosts: false,
      city: null,
    );
    expect(find.text('Dubai'), findsNothing);
  });

  testWidgets('the city pill names the city', (tester) async {
    await pumpProfileFrame(tester, ProfileFrame.own, withPosts: false);
    expect(find.text('Dubai'), findsOneWidget);
  });

  testWidgets('the city pill names the city in Arabic', (tester) async {
    await pumpProfileFrame(
      tester,
      ProfileFrame.own,
      withPosts: false,
      locale: const Locale('ar'),
    );
    expect(find.text('دبي'), findsOneWidget);
    expect(find.text('Dubai'), findsNothing);
  });

  testWidgets('copy link writes the link and confirms', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (MethodCall call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map<Object?, Object?>)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await pumpProfileFrame(tester, ProfileFrame.own);
    await tester.tap(find.byKey(OwnProfileHeader.copyLinkKey));
    await tester.pump(const Duration(milliseconds: 50));
    expect(copied, contains('http'));
    expect(
      find.descendant(
        of: find.byKey(OwnProfileHeader.copyLinkKey),
        matching: find.byType(Text),
      ),
      findsOneWidget,
    );
    await tester.pump(DabblerMotion.toastShort);
    await tester.pump();
    expect(
      find.descendant(
        of: find.byKey(OwnProfileHeader.copyLinkKey),
        matching: find.byType(Text),
      ),
      findsNothing,
    );
  });

  testWidgets('visitor sees who they both know, the owner does not', (
    tester,
  ) async {
    await pumpProfileFrame(tester, ProfileFrame.visitor);
    expect(
      find.text('Followed by Aisha, Rami and 4 others you know'),
      findsOneWidget,
    );
    await pumpProfileFrame(tester, ProfileFrame.own);
    expect(find.byType(ContributorVisitorMutuals), findsNothing);
  });

  test('mutuals keep the followers the viewer follows, in order', () {
    Map<String, dynamic> p(String id) => <String, dynamic>{
      'user_id': id,
      'display_name': id,
    };
    final List<Map<String, dynamic>> out = ContributorVisitorMutuals.mutualsOf(
      <Map<String, dynamic>>[p('a'), p('b'), p('c')],
      <Map<String, dynamic>>[p('c'), p('a'), p('z')],
    );
    expect(out.map((Map<String, dynamic> e) => e['user_id']), <String>[
      'a',
      'c',
    ]);
  });

  group('minutesPlayedOf', () {
    final DateTime now = DateTime(2026, 5, 19, 9);
    ContributorEntity game(
      DateTime start,
      Duration? length, {
      bool play = true,
      ContributorEntityKind kind = ContributorEntityKind.game,
    }) => ContributorEntity(
      kind: kind,
      id: '$start$play$kind',
      title: 'g',
      sportId: 's',
      startAt: start,
      endAt: length == null ? null : start.add(length),
      isOrganiser: !play,
      takesPart: play,
    );
    final DateTime past = now.subtract(const Duration(days: 2));

    test('adds finished games the person took part in, nothing else', () {
      expect(
        minutesPlayedOf(<ContributorEntity>[
          game(past, const Duration(minutes: 90)),
          game(past, const Duration(minutes: 60)),
          game(past, const Duration(minutes: 45), play: false),
          game(
            past,
            const Duration(minutes: 45),
            kind: ContributorEntityKind.meetup,
          ),
          game(now.add(const Duration(days: 1)), const Duration(minutes: 90)),
          // Still being played.
          game(
            now.subtract(const Duration(minutes: 10)),
            const Duration(minutes: 60),
          ),
        ], now: now),
        150,
      );
    });

    test('a past game with no end time is unknown, not zero', () {
      expect(
        minutesPlayedOf(<ContributorEntity>[game(past, null)], now: now),
        isNull,
      );
      expect(minutesPlayedOf(const <ContributorEntity>[], now: now), 0);
    });
  });
}
