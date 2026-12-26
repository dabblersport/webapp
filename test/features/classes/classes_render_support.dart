// KAN-1093: the shared parts of the Classes & Courses render tests. A render
// is written only with `--dart-define=CLASSES_SHOTS_DIR=<dir>` (outside the
// repo's build/test_shots, which the test config discards); otherwise the
// tests only pump the frames.

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';
import 'classes_harness.dart';

const String classesShotsDir = String.fromEnvironment('CLASSES_SHOTS_DIR');

/// Writes the screen as `<name>.png` at DPR 2.
Future<void> shootClasses(WidgetTester tester, String name) async {
  if (classesShotsDir.isEmpty) return;
  await settleImages(tester);
  await tester.runAsync(() async {
    final RenderView view = tester.binding.renderViews.first;
    final OffsetLayer layer = view.debugLayer! as OffsetLayer;
    final ui.Image image = await layer.toImage(
      Offset.zero & view.size,
      pixelRatio: 2,
    );
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    Directory(classesShotsDir).createSync(recursive: true);
    File(
      '$classesShotsDir/$name.png',
    ).writeAsBytesSync(png!.buffer.asUint8List());
  });
}

/// Pumps [home] at the frames' 390x844 with the status bar and home
/// indicator insets, under the section theme.
Future<void> pumpFrame(
  WidgetTester tester,
  Widget home,
  FakeClassesDataSource ds,
  Locale locale, {
  bool partner = false,
  DateTime? now,
  Size size = const Size(390, 844),
  Brightness brightness = Brightness.light,
}) async {
  tester.view.padding = const FakeViewPadding(top: 50, bottom: 34);
  await pumpClasses(
    tester,
    home,
    ds,
    locale: locale,
    partner: partner,
    size: size,
    sectionTheme: true,
    now: now,
    brightness: brightness,
  );
}
