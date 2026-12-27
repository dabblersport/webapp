import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/geometry_dump.dart';
import '../home/home_test_harness.dart';
import 'profile_frames_1113_support.dart';
import 'profile_render_support.dart';

const String _out = String.fromEnvironment('FRAMES_DIR');
const String _tag = String.fromEnvironment('FRAMES_TAG', defaultValue: 'en');
const bool _ar = bool.fromEnvironment('FRAMES_AR');

void main() {
  setUpAll(() async {
    await initHomeTestSupabase();
    await loadProfileFonts();
  });
  for (final (ProfileFrame f, double h) in <(ProfileFrame, double)>[
    (ProfileFrame.own, 1790),
    (ProfileFrame.visitor, 1480),
    (ProfileFrame.newUser, 1090),
  ]) {
    testWidgets('renders ${f.name}', (tester) async {
      await pumpProfileFrame(
        tester,
        f,
        height: h,
        locale: Locale(_ar ? 'ar' : 'en'),
      );
      await tester.runAsync(() async {
        for (final Element e in find.byType(Image).evaluate()) {
          await precacheImage((e.widget as Image).image, e);
        }
      });
      await tester.pump(const Duration(milliseconds: 400));
      expect(tester.takeException(), isNull);
      dumpGeometry(tester, '${f.name}_$_tag');
      if (_out.isEmpty) return;
      final RenderRepaintBoundary b = tester.renderObject(
        find.byKey(kFrameShot),
      );
      await tester.runAsync(() async {
        final ui.Image img = await b.toImage(pixelRatio: 1.5);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        File(
          '$_out/${f.name}_$_tag.img',
        ).writeAsBytesSync(bytes!.buffer.asUint8List());
      });
    });
  }
}
