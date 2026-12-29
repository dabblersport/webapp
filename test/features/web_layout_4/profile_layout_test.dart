// Web layout 4 (KAN-1131): the profile pages, one column up to 1023 and the
// person beside the content from 1024.
import 'package:dabbler/features/profile/presentation/widgets/profile/contributor_games_sections.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/own_profile_feed.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/own_profile_header.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/partner/partner_profile_body.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/visitor/contributor_visitor_sections.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';
import '../home/home_test_harness.dart';
import '../profile/partner_frames_1115_support.dart' as partner;
import '../profile/profile_frames_1113_support.dart';

const _phone = Size(390, 844);
const _medium = Size(768, 1024);
const _laptop = Size(1024, 768);
const _wide = Size(1440, 900);

Future<void> _to(WidgetTester t, Size size) async {
  t.view.physicalSize = size;
  for (var i = 0; i < 10; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
  expect(t.takeException(), isNull);
}

ScrollPosition _scrollOf(WidgetTester t, Finder inside) =>
    Scrollable.of(t.element(inside), axis: Axis.vertical).position;

double _top(WidgetTester t, Finder f) => t.getTopLeft(f).dy;

void main() {
  setUpAll(() async {
    await initHomeTestSupabase();
    await loadRenderFonts();
  });

  final header = find.byType(OwnProfileHeader);
  final feed = find.byType(OwnProfileFeed);

  for (final frame in [ProfileFrame.own, ProfileFrame.visitor]) {
    testWidgets('$frame: the person in 360 beside the content', (t) async {
      await pumpProfileFrame(t, frame);
      for (final size in [_laptop, _wide]) {
        await _to(t, size);
        expect(t.getSize(header).width, 360, reason: '$size');
        expect(
          _scrollOf(t, header),
          isNot(same(_scrollOf(t, find.text('Upcoming').first))),
        );
        expect(
          t.getTopLeft(find.text('Upcoming').first).dx,
          greaterThan(t.getTopRight(header).dx),
        );
      }
      await _to(t, _medium);
      expect(t.getSize(header).width, 640);
      await _to(t, _phone);
      expect(t.getSize(header).width, 390);
    });
  }

  testWidgets('Arabic puts the person on the right', (t) async {
    await pumpProfileFrame(t, ProfileFrame.visitor, locale: const Locale('ar'));
    await _to(t, _wide);
    expect(_top(t, feed), greaterThan(0));
    expect(t.getTopLeft(header).dx, greaterThan(t.getTopRight(feed).dx - 1));
  });

  testWidgets('nothing on the page is drawn twice', (t) async {
    await pumpProfileFrame(t, ProfileFrame.own);
    await _to(t, _wide);
    expect(find.byType(ContributorGamesSections), findsOneWidget);
    expect(find.text('Basketball'), findsOneWidget);
    await pumpProfileFrame(t, ProfileFrame.visitor);
    await _to(t, _wide);
    expect(find.byType(ContributorVisitorSections), findsNWidgets(2));
    expect(find.text('Upcoming'), findsOneWidget);
    expect(find.text('Basketball'), findsOneWidget);
  });

  testWidgets('a sport picked beside filters the content', (t) async {
    await pumpProfileFrame(t, ProfileFrame.visitor);
    await _to(t, _wide);
    expect(find.text('6-a-side football'), findsOneWidget);
    final padel = find.descendant(
      of: find.byType(ContributorVisitorSections).first,
      matching: find.text('Padel'),
    );
    await t.tap(padel.first);
    for (final size in [_wide, _medium, _wide]) {
      await _to(t, size);
      expect(find.text('Padel doubles'), findsOneWidget);
      expect(find.text('6-a-side football'), findsNothing);
    }
  });

  testWidgets('both Partner views keep one of each section', (t) async {
    for (final visitor in [false, true]) {
      await partner.pumpPartner(
        t,
        partner.PartnerFrame.venuesFirst,
        visitor: visitor,
      );
      await _to(t, _wide);
      expect(find.byType(PartnerProfileBody), findsNWidgets(2));
      expect(find.text('Al Quoz Pitches'), findsOneWidget);
      expect(find.text('Marina Padel Courts'), findsNWidgets(visitor ? 0 : 1));
      expect(find.text('Follow'), findsNWidgets(visitor ? 1 : 0));
    }
  });

  testWidgets('a failed Partner read says so once', (t) async {
    await partner.pumpPartner(
      t,
      partner.PartnerFrame.venuesFirst,
      read: () async => throw Exception('no'),
    );
    await _to(t, _wide);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('resizing keeps the open tab and the place in it', (t) async {
    await pumpProfileFrame(t, ProfileFrame.own);
    await _to(t, _wide);
    final games = find.byType(ContributorGamesSections);
    _scrollOf(t, games).jumpTo(150);
    await t.pump();
    await t.tap(find.text('Liked'));
    await _to(t, _wide);
    var at = _top(t, feed);
    for (final size in [_medium, _wide]) {
      await _to(t, size);
      final tabs = t.widget<DabblerTabs>(
        find.descendant(of: feed, matching: find.byType(DabblerTabs)),
      );
      expect(tabs.value, '2');
      final scroll = _scrollOf(t, feed);
      final now = _top(t, feed);
      // The end of the page may stop it a little short.
      final atEnd = scroll.pixels == scroll.maxScrollExtent;
      expect(now, atEnd ? greaterThan(at - 1) : closeTo(at, 1));
      at = now;
    }
  });

  testWidgets('the wheel over the person leaves the content alone', (t) async {
    await pumpProfileFrame(t, ProfileFrame.own);
    await _to(t, const Size(1024, 500));
    final mouse = TestPointer(1, PointerDeviceKind.mouse);
    mouse.hover(t.getCenter(header));
    await t.sendEventToBinding(mouse.scroll(const Offset(0, 80)));
    await _to(t, const Size(1024, 500));
    expect(_scrollOf(t, header).pixels, greaterThan(0));
    expect(_scrollOf(t, find.byType(ContributorGamesSections)).pixels, 0);
  });
}
