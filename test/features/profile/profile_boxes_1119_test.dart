import 'dart:io';
import 'dart:ui' as ui;

import 'package:dabbler/features/profile/presentation/providers/sport_levels_provider.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/contributor_bento.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/partner/partner_boxes.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/partner/partner_sections.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/profile_game_cards.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/sport_profiles_sheet.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_harness.dart';
import 'partner_frames_1115_support.dart';
import 'profile_frames_1113_support.dart';
import 'profile_render_support.dart';

const String _out = String.fromEnvironment('FRAMES_DIR');
const Locale _ar = Locale('ar');
const Locale _en = Locale('en');

/// KAN-1119: the boxes that open things, their two sheets, and the short
/// "I organise" and "I created" lists.
void main() {
  setUpAll(() async {
    await initHomeTestSupabase();
    await loadProfileFonts();
  });

  final List<Override> levels = <Override>[
    sportLevelsProvider.overrideWith(
      (ref, args) async => <String, SportLevel>{
        'padel': (level: 3.2, tier: 'challenger'),
        'football': (level: 2.0, tier: 'rookie'),
      },
    ),
  ];

  Future<void> tapBox(WidgetTester t, Key key) async {
    await t.ensureVisible(find.byKey(key));
    await t.tap(find.byKey(key));
    await settleProfile(t);
  }

  /// The boxes that take a tap, which are the ones that draw a chevron.
  Set<Key?> open(WidgetTester t) {
    final Iterable<DabblerStatTile> tiles = t.widgetList<DabblerStatTile>(
      find.byType(DabblerStatTile),
    );
    for (final DabblerStatTile tile in tiles) {
      expect(tile.chevron, tile.onTap != null, reason: '${tile.key}');
    }
    return <Key?>{
      for (final DabblerStatTile tile in tiles)
        if (tile.onTap != null) tile.key,
    };
  }

  Future<void> shot(WidgetTester t, String name) async {
    await t.pump(const Duration(milliseconds: 400));
    expect(t.takeException(), isNull);
    if (_out.isEmpty) return;
    final RenderRepaintBoundary b = t.renderObject(find.byKey(kFrameShot));
    await t.runAsync(() async {
      final ui.Image img = await b.toImage(pixelRatio: 1.5);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$_out/$name.img').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  group('Contributor, own profile', () {
    final Map<Key, String> to = <Key, String>{
      ContributorBento.heroKey: RoutePaths.gamesHistory,
      ContributorBento.playedKey: '${RoutePaths.gamesHistory}?filter=played',
      ContributorBento.minutesKey: '${RoutePaths.gamesHistory}?filter=played',
      ContributorBento.organisedKey:
          '${RoutePaths.gamesHistory}?filter=organised',
    };
    for (final MapEntry<Key, String> e in to.entries) {
      for (final bool sport in <bool>[false, true]) {
        testWidgets('${e.key} opens ${e.value} (sport chosen: $sport)', (
          t,
        ) async {
          final List<String> pushed = await pumpProfileFrame(
            t,
            ProfileFrame.own,
          );
          if (sport) {
            await t.tap(find.text('Padel').first);
            await settleProfile(t);
          }
          await tapBox(t, e.key);
          expect(pushed, <String>[e.value]);
        });
      }
    }

    testWidgets('every box opens something; with a sport, not Partners', (
      t,
    ) async {
      await pumpProfileFrame(t, ProfileFrame.own);
      expect(open(t), hasLength(6));
      await t.tap(find.text('Padel').first);
      await settleProfile(t);
      expect(open(t), hasLength(5));
      expect(open(t), isNot(contains(ContributorBento.partnersKey)));
    });

    testWidgets('a box is a button that reads its figure', (t) async {
      final SemanticsHandle handle = t.ensureSemantics();
      await pumpProfileFrame(t, ProfileFrame.own);
      expect(
        t.getSemantics(find.byKey(ContributorBento.playedKey)),
        matchesSemantics(
          label: '64, Played',
          isButton: true,
          hasTapAction: true,
        ),
      );
      for (final Key k in open(t).nonNulls) {
        final Size s = t.getSize(find.byKey(k));
        expect(s.shortestSide, greaterThanOrEqualTo(44));
      }
      handle.dispose();
    });

    testWidgets('a new user: the three zeros open too', (t) async {
      final List<String> pushed = await pumpProfileFrame(
        t,
        ProfileFrame.newUser,
      );
      expect(open(t), hasLength(3));
      await tapBox(t, ContributorBento.organisedKey);
      expect(pushed, <String>['${RoutePaths.gamesHistory}?filter=organised']);
    });

    for (final Locale l in <Locale>[_en, _ar]) {
      final bool ar = l == _ar;
      testWidgets('Sport profiles: the sheet, a row opens its sport ($l)', (
        t,
      ) async {
        final List<String> pushed = await pumpProfileFrame(
          t,
          ProfileFrame.own,
          locale: l,
          height: 852,
          extra: levels,
        );
        await tapBox(t, ContributorBento.sportsKey);
        expect(find.byType(DabblerSheet), findsOneWidget);
        expect(
          find.text(ar ? 'المستوى 3.2 · تشالنجر' : 'Level 3.2 · Challenger'),
          findsOneWidget,
        );
        expect(
          find.text(ar ? 'المستوى 2.0 · روكي' : 'Level 2.0 · Rookie'),
          findsOneWidget,
        );
        await shot(t, 'sports_sheet_${l.languageCode}');
        await tapBox(t, SportProfilesSheet.rowKey('sport-football'));
        await settleProfile(t);
        expect(find.byType(DabblerSheet), findsNothing);
        final Uri uri = Uri.parse(pushed.single);
        expect(uri.path, RoutePaths.sportProfile);
        expect(uri.queryParameters['sportId'], 'sport-football');
        expect(uri.queryParameters['profileId'], 'profile-c');
      });

      testWidgets("How it's counted: the figure and the rule ($l)", (t) async {
        await pumpProfileFrame(t, ProfileFrame.own, locale: l, height: 852);
        await tapBox(t, ContributorBento.showUpKey);
        expect(find.text(ar ? 'بتتحسب إزاي' : "How it's counted"), findsOne);
        expect(find.text('96%'), findsNWidgets(2));
        expect(
          find.textContaining(ar ? 'فترة المراجعة (48 ساعة)' : '48h review'),
          findsOne,
        );
        await shot(t, 'counted_sheet_${l.languageCode}');
      });
    }

    testWidgets('no level read: the sports are still listed', (t) async {
      await pumpProfileFrame(
        t,
        ProfileFrame.own,
        extra: <Override>[
          sportLevelsProvider.overrideWith(
            (ref, args) => throw StateError('down'),
          ),
        ],
      );
      await tapBox(t, ContributorBento.sportsKey);
      expect(
        find.byKey(SportProfilesSheet.rowKey('sport-padel')),
        findsOneWidget,
      );
      expect(find.textContaining('Level'), findsNothing);
    });

    testWidgets('Games I organise: three rows, View all', (t) async {
      final List<String> pushed = await pumpProfileFrame(t, ProfileFrame.own);
      expect(find.byType(ProfileOrganisedGameRow), findsNWidgets(3));
      expect(find.text('Ended'), findsOneWidget);
      await tapBox(t, const ValueKey<String>('contributor-view-all'));
      expect(pushed, <String>['${RoutePaths.gamesHistory}?filter=organised']);
    });
  });

  testWidgets('Contributor, visited: only Sport profiles opens', (t) async {
    await pumpProfileFrame(t, ProfileFrame.visitor, extra: levels);
    expect(open(t), <Key>{ContributorBento.sportsKey});
    await tapBox(t, ContributorBento.sportsKey);
    expect(find.byType(DabblerSheet), findsOneWidget);
    expect(find.text('Level 3.2 · Challenger'), findsOneWidget);
  });

  group('Partner', () {
    for (final (PartnerFrame f, Key box, String path)
        in const <(PartnerFrame, Key, String)>[
          (
            PartnerFrame.classesFirst,
            PartnerBoxes.heroKey,
            RoutePaths.classHistory,
          ),
          (
            PartnerFrame.classesFirst,
            PartnerBoxes.peopleKey,
            RoutePaths.classHistory,
          ),
          (
            PartnerFrame.venuesFirst,
            PartnerBoxes.classesKey,
            RoutePaths.classHistory,
          ),
          (
            PartnerFrame.venuesFirst,
            PartnerBoxes.gamesKey,
            RoutePaths.gamesHistory,
          ),
        ]) {
      testWidgets('${f.name}: $box opens $path', (t) async {
        final List<String> pushed = await pumpPartner(t, f);
        await tapBox(t, box);
        expect(pushed, <String>[path]);
      });
    }

    testWidgets('Venues I manage scrolls to its section', (t) async {
      final List<String> pushed = await pumpPartner(
        t,
        PartnerFrame.venuesFirst,
        height: 700,
      );
      final Finder venues = find.byKey(PartnerSections.venuesKey);
      final double before = t.getTopLeft(venues).dy;
      await tapBox(t, PartnerBoxes.heroKey);
      await settleProfile(t);
      expect(pushed, isEmpty);
      expect(t.getTopLeft(venues).dy, lessThan(before));
      expect(t.getTopLeft(venues).dy, inInclusiveRange(0, 200));
    });

    testWidgets('visited: no box opens anything', (t) async {
      await pumpPartner(t, PartnerFrame.venuesFirst, visitor: true);
      expect(open(t), isEmpty);
      expect(find.text('View all'), findsNothing);
    });

    testWidgets('own lists: three rows and View all, only past three', (
      t,
    ) async {
      List<Map<String, dynamic>> rows(int n) => <Map<String, dynamic>>[
        for (int i = 0; i < n; i++)
          classRow('k$i', 'Class $i', 19, 17, 'Park', 'حديقة', 1, 8),
      ];
      for (final int n in <int>[3, 4]) {
        final List<String> pushed = await pumpPartner(
          t,
          PartnerFrame.classesFirst,
          payload: partnerJson(classes: n, classRows: rows(n)),
          games: const [],
          locale: n == 4 ? _ar : _en,
        );
        final Finder section = find.byKey(PartnerSections.classesKey);
        expect(
          find.descendant(
            of: section,
            matching: find.byType(DabblerProfileRow),
          ),
          findsNWidgets(3),
        );
        expect(find.text('Create class'), findsNothing);
        final Finder all = find.text('عرض الكل');
        expect(all, n == 4 ? findsOneWidget : findsNothing);
        expect(find.text('View all'), findsNothing);
        if (n == 4) {
          await t.ensureVisible(all);
          await t.tap(all);
          await settleProfile(t);
          expect(pushed, <String>[RoutePaths.classHistory]);
        }
      }
    });
  });
}
