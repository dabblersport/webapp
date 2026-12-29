import 'dart:io';
import 'dart:ui' as ui;

import 'package:dabbler/features/profile/presentation/models/partner_profile_data.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/partner/partner_boxes.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';
import '../home/home_test_harness.dart';
import 'partner_frames_1115_support.dart';
import 'profile_frames_1113_support.dart' show kFrameShot;
import 'profile_render_support.dart';

const String _out = String.fromEnvironment('FRAMES_DIR');
const String _tag = String.fromEnvironment('FRAMES_TAG', defaultValue: 'en');
const bool _ar = bool.fromEnvironment('FRAMES_AR');
const Locale _locale = Locale(_ar ? 'ar' : 'en');

Future<void> _shot(WidgetTester tester, String name) async {
  await tester.runAsync(() async {
    for (final Element e in find.byType(Image).evaluate()) {
      await precacheImage((e.widget as Image).image, e);
    }
  });
  await tester.pump(const Duration(milliseconds: 400));
  expect(tester.takeException(), isNull);
  if (_out.isEmpty) return;
  final RenderRepaintBoundary b = tester.renderObject(find.byKey(kFrameShot));
  await tester.runAsync(() async {
    final ui.Image img = await b.toImage();
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    File(
      '$_out/${name}_$_tag.img',
    ).writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

/// KAN-1115: the fourteen Partner frames, drawn by the real screens.
void main() {
  setUpAll(() async {
    await initHomeTestSupabase();
    await loadProfileFonts();
  });
  for (final (PartnerFrame f, bool visitor, double h)
      in <(PartnerFrame, bool, double)>[
        (PartnerFrame.classesFirst, false, 2190),
        (PartnerFrame.classesFirst, true, 2140),
        (PartnerFrame.venuesFirst, false, 2650),
        (PartnerFrame.venuesFirst, true, 2480),
        (PartnerFrame.venuesOnly, false, 1180),
        (PartnerFrame.newAccount, false, 940),
      ]) {
    final String name = '${f.name}${visitor ? '_visitor' : '_own'}';
    testWidgets('renders $name', (tester) async {
      await pumpPartner(
        tester,
        f,
        visitor: visitor,
        height: h,
        locale: _locale,
      );
      await _shot(tester, name);
    });
  }

  testWidgets('renders the box grid', (tester) async {
    tester.view.physicalSize = const Size(393, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    PartnerBoxes grid(int venues, int classes, int people, int games) =>
        PartnerBoxes(
          data: PartnerProfileData.fromJson(
            partnerJson(
              venues: venues,
              classes: classes == 0 ? 0 : 38,
              courses: classes == 0 ? 0 : 8,
              people: people,
              venueRows: venues == 0
                  ? const <Map<String, dynamic>>[]
                  : frameVenues(),
            ),
          ),
          gamesOrganised: games,
          own: true,
          onVenues: () {},
          onClasses: () {},
          onGames: () {},
        );
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: _locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: DabblerDesignSystemTheme.withFonts(
          DabblerDesignSystemTheme.withTokens(renderThemeBase()),
          locale: _locale,
        ),
        home: RepaintBoundary(
          key: kFrameShot,
          child: DabblerPage(
            body: ListView(
              children: <Widget>[
                for (final PartnerBoxes g in <PartnerBoxes>[
                  grid(3, 0, 0, 0),
                  grid(0, 46, 412, 0),
                  grid(0, 46, 412, 12),
                  grid(3, 46, 412, 12),
                ])
                  Padding(padding: const EdgeInsets.only(bottom: 24), child: g),
              ],
            ),
          ),
        ),
      ),
    );
    await _shot(tester, 'grid');
  });
}
