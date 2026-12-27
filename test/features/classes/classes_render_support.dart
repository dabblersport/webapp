// KAN-1093: the shared parts of the Classes & Courses render tests. A render
// is written only with `--dart-define=CLASSES_SHOTS_DIR=<dir>` (outside the
// repo's build/test_shots, which the test config discards); otherwise the
// tests only pump the frames.

import 'dart:convert';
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
  final geometry = jsonEncode(classesGeometry(tester));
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
    File('$classesShotsDir/$name.json').writeAsStringSync(geometry);
  });
}

/// Every text and painted box on the screen with its place and style, for a
/// measured comparison with the frame's own elements.
Map<String, List<Map<String, Object?>>> classesGeometry(WidgetTester tester) {
  final texts = <Map<String, Object?>>[];
  final boxes = <Map<String, Object?>>[];
  Map<String, Object?> at(RenderBox b, [Rect? part]) {
    final r = MatrixUtils.transformRect(
      b.getTransformTo(null),
      part ?? Offset.zero & b.size,
    );
    return <String, Object?>{
      'x': r.left,
      'y': r.top,
      'w': r.width,
      'h': r.height,
    };
  }

  String? hex(Color? c) => c?.toARGB32().toRadixString(16);
  void visit(RenderObject o) {
    if (o is RenderParagraph && o.hasSize) {
      TextStyle? style = o.text.style;
      o.text.visitChildren((s) {
        if (s is TextSpan && (s.text ?? '').isNotEmpty) {
          style = s.style ?? style;
          return false;
        }
        return true;
      });
      // The drawn glyphs, not the paragraph's box, which may be wider.
      final plain = o.text.toPlainText();
      final lines = o.getBoxesForSelection(
        TextSelection(baseOffset: 0, extentOffset: plain.length),
      );
      final drawn = lines.isEmpty
          ? null
          : lines.map((b) => b.toRect()).reduce((a, b) => a.expandToInclude(b));
      texts.add(<String, Object?>{
        't': plain,
        ...at(o, drawn),
        'ff': style?.fontFamily?.split('/').last,
        'fs': style?.fontSize,
        'lh': (style?.height ?? 0) * (style?.fontSize ?? 0),
        'fw': style?.fontWeight?.value,
        'c': hex(style?.color),
        'ls': style?.letterSpacing,
      });
    } else if (o is RenderDecoratedBox && o.hasSize) {
      final d = o.decoration;
      if (d is BoxDecoration) {
        final border = d.border;
        boxes.add(<String, Object?>{
          'k': 'box',
          ...at(o),
          'bg': hex(d.color),
          'bw': border is Border ? border.top.width : null,
          'bc': border is Border ? hex(border.top.color) : null,
          'r': d.shape == BoxShape.circle
              ? 'circle'
              : (d.borderRadius is BorderRadius)
              ? (d.borderRadius! as BorderRadius).topLeft.x
              : null,
        });
      }
    } else if (o is RenderCustomPaint || o is RenderImage) {
      boxes.add(<String, Object?>{
        'k': '${o.runtimeType}',
        ...at(o as RenderBox),
      });
    }
    o.visitChildren(visit);
  }

  visit(tester.binding.renderViews.first);
  return <String, List<Map<String, Object?>>>{'T': texts, 'B': boxes};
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
