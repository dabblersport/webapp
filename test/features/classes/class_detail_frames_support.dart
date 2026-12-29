// KAN-1118: the frames' own data for the class detail, course detail, manage
// and outcome frames (2A-3C, 5A-5D, 7A-7E), and the measuring helpers: the
// frames are 393x852 with a 50 status bar. A frame is written only with
// `--dart-define=CLASSES_FRAMES_DIR=<dir>`.

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dabbler/core/config/supabase_config.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';
import 'class_detail_frames_expected.dart';
import 'classes_harness.dart';

const String framesDir = String.fromEnvironment('CLASSES_FRAMES_DIR');

/// The design's phone, inside its 1px frame.
const Size frameSize = Size(393, 852);

/// Mon 5 Jan 2032: January 2032 has the days of the design's January 2026.
DateTime frameDay(int day, [int h = 18, int m = 0]) =>
    DateTime(2032, 1, day, h, m);

String jfsTitle(bool ar) =>
    ar ? 'مهارات كرة القدم للناشئين' : 'Junior Football Skills';

/// The data source of the frames: football, and what booking returns.
class FrameDs extends FakeClassesDataSource {
  bool waitlistOnBook = false;

  @override
  Future<Map<String, dynamic>> call(
    String fn,
    Map<String, dynamic> params,
  ) async {
    if (fn == SupabaseConfig.rpcBookClassFn && waitlistOnBook) {
      calls.add((fn, params));
      return {'status': 'waitlisted', 'position': 2};
    }
    return super.call(fn, params);
  }
}

const List<String> _seeds = <String>['a1', 'b2', 'c3', 'd4', 'e5', 'f6'];

/// Junior Football Skills, session 3 of 8 on Mon 5 Jan (§2).
Map<String, dynamic> frameClass(
  bool ar, {
  String id = 'c1',
  DateTime? start,
  int index = 3,
  int capacity = 12,
  int spotsLeft = 2,
  String? myStatus,
  int? position,
  bool cancelled = false,
  bool owner = false,
  bool verified = true,
  double? price = 60,
}) => <String, dynamic>{
  ...classRow(
    id: id,
    courseId: 'co1',
    sessionIndex: index,
    sessionCount: 8,
    title: jfsTitle(ar),
    start: start ?? frameDay(5),
    capacity: capacity,
    spotsLeft: spotsLeft,
    myStatus: myStatus,
    position: position,
    cancelled: cancelled,
    owner: owner,
    reason: cancelled
        ? (ar ? 'الملعب مغلق للصيانة' : 'Pitch closed for maintenance')
        : null,
    price: price,
    conversationId: 'cv1',
  ),
  'sport_id': 's2',
  'sport_name_en': 'Football',
  'sport_name_ar': 'كرة القدم',
  'partner_name': ar ? 'الكابتن كريم' : 'Coach Karim',
  'partner_avatar_url': 'ds:karim',
  'partner_verified': verified,
  'place_label': ar ? 'ملعب القوز 3' : 'Al Quoz Pitch 3',
  'description': ar
      ? 'أعمار 10–14. التحكم بالكرة والتمرير ومباريات مصغرة. أحضر واقي الساق.'
      : 'Ages 10–14. Ball control, passing, small-sided games. Bring shin pads.',
  'players': <Map<String, dynamic>>[
    for (final s in _seeds)
      {'profile_id': s, 'display_name': s, 'avatar_url': 'ds:$s'},
  ],
};

/// The frames' course: 8 sessions from 5 Jan, 400 or 60 a drop-in (§3).
/// The frames draw six rows; [rows] is how many are sent.
Map<String, dynamic> frameCourse(
  bool ar,
  String mode, {
  bool owner = false,
  int rows = 8,
}) => <String, dynamic>{
  ...courseRow(mode: mode, owner: owner),
  'title': jfsTitle(ar),
  'partner_name': ar ? 'الكابتن كريم' : 'Coach Karim',
  'partner_avatar_url': 'ds:karim',
  'place_label': ar ? 'ملعب القوز 3' : 'Al Quoz Pitch 3',
  'capacity': 16,
  'session_count': 8,
  'conversation_id': 'cv1',
  'course_price_aed': mode == 'drop_in_only' ? null : 400,
  'drop_in_price_aed': mode == 'course_only' ? null : 60,
  'sessions': <Map<String, dynamic>>[
    for (final (i, day) in <int>[5, 7, 12, 14, 19, 21, 26, 28].indexed)
      if (i < rows)
        frameClass(
          ar,
          id: 'k${i + 1}',
          start: frameDay(day),
          index: i + 1,
          capacity: 16,
          spotsLeft: 4,
          price: null,
        ),
  ],
};

Map<String, dynamic> _person(
  String seed,
  String en,
  String arName,
  bool ar, {
  bool paid = false,
  String? kind,
  int? rank,
}) => <String, dynamic>{
  'booking_id': 'b$seed',
  'profile_id': seed,
  'display_name': ar ? arName : en,
  'avatar_url': 'ds:$seed',
  'paid': paid,
  'kind': kind,
  'rank': rank,
};

/// The roster of 5A, or of a course session (5C).
Map<String, dynamic> frameRoster(bool ar, {bool course = false}) =>
    <String, dynamic>{
      'class_id': 'c1',
      'course_id': course ? 'co1' : null,
      'title': jfsTitle(ar),
      'start_at': iso(frameDay(5)),
      'capacity': 12,
      'booked_count': 10,
      'paid_count': 7,
      'waitlist_count': course ? 0 : 2,
      'is_cancelled': false,
      'booked': <Map<String, dynamic>>[
        for (final (seed, en, arName, paid, kind)
            in <(String, String, String, bool, String)>[
              ('a1', 'Sara M.', 'سارة م.', true, 'course'),
              ('b2', 'Omar K.', 'عمر ك.', true, 'course'),
              ('c3', 'Lina H.', 'لينا ح.', false, 'course'),
              if (!course) ('d4', 'Youssef A.', 'يوسف أ.', true, 'course'),
              if (!course) ('e5', 'Maya R.', 'مايا ر.', false, 'course'),
              if (course) ('k9', 'Adam S.', 'آدم س.', false, 'drop_in'),
              if (course) ('m1', 'Noor T.', 'نور ت.', true, 'drop_in'),
            ])
          _person(seed, en, arName, ar, paid: paid, kind: course ? kind : null),
      ],
      'waitlist': <Map<String, dynamic>>[
        if (!course) _person('g7', 'Adam S.', 'آدم س.', ar, rank: 1),
        if (!course) _person('h8', 'Noor T.', 'نور ت.', ar, rank: 2),
      ],
    };

/// Pumps [home] at the frame's width, [height] tall, under the status bar.
Future<void> pumpDetailFrame(
  WidgetTester tester,
  Widget home,
  FakeClassesDataSource ds,
  Locale locale, {
  DateTime? now,
  double? height,
  bool partner = false,
}) async {
  tester.view.padding = const FakeViewPadding(top: 50, bottom: 34);
  await pumpClasses(
    tester,
    home,
    ds,
    locale: locale,
    partner: partner,
    size: Size(frameSize.width, height ?? frameSize.height),
    sectionTheme: true,
    now: now ?? frameDay(5, 10),
  );
}

/// One drawn text: its words and where its first line sits.
class FrameText {
  const FrameText(this.text, this.left, this.right, this.baseline, this.style);

  final String text;
  final double left;
  final double right;
  final double baseline;
  final TextStyle style;
}

/// Every text on screen, line by line, in paint coordinates.
List<FrameText> frameTexts(WidgetTester tester) {
  final out = <FrameText>[];
  void visit(RenderObject o) {
    if (o is RenderParagraph && o.attached && o.hasSize) {
      final plain = o.text.toPlainText();
      if (plain.trim().isNotEmpty) {
        final p = TextPainter(
          text: o.text,
          textAlign: o.textAlign,
          textDirection: o.textDirection,
          maxLines: o.maxLines,
          locale: o.locale,
          strutStyle: o.strutStyle,
          textWidthBasis: o.textWidthBasis,
          textHeightBehavior: o.textHeightBehavior,
          ellipsis: o.overflow == TextOverflow.ellipsis ? '…' : null,
        );
        if (plain.contains('\uFFFC')) return;
        p.layout(minWidth: o.size.width, maxWidth: o.size.width);
        TextStyle style = o.text.style ?? const TextStyle();
        o.text.visitChildren((s) {
          if (s.style != null) style = style.merge(s.style);
          return s is TextSpan && s.text == null;
        });
        for (final m in p.computeLineMetrics()) {
          final at = p.getPositionForOffset(
            Offset(m.left + m.width / 2, m.baseline - 1),
          );
          final b = p.getLineBoundary(at);
          final g = o.localToGlobal(Offset(m.left, m.baseline));
          out.add(
            FrameText(
              plain.substring(b.start, b.end).trim(),
              g.dx,
              g.dx + m.width,
              g.dy,
              style,
            ),
          );
        }
        p.dispose();
      }
    }
    if (o is RenderOffstage && o.offstage) return;
    o.visitChildren(visit);
  }

  visit(tester.binding.renderViews.first);
  return out;
}

/// Every painted box and icon glyph on screen: its rect, fill, border and
/// corner radius.
List<Map<String, Object?>> frameBoxes(WidgetTester tester) {
  final out = <Map<String, Object?>>[];
  String? hex(Color? c) => c?.toARGB32().toRadixString(16).padLeft(8, '0');
  void visit(RenderObject o) {
    if (o is RenderOffstage && o.offstage) return;
    if (o is RenderBox && o.hasSize && o.attached) {
      final at = MatrixUtils.transformRect(
        o.getTransformTo(null),
        Offset.zero & o.size,
      );
      final rect = <String, Object?>{
        'l': at.left,
        'y': at.top,
        'w': at.width,
        'h': at.height,
      };
      if (o is RenderDecoratedBox) {
        final d = o.decoration;
        if (d is BoxDecoration) {
          final b = d.border;
          final r = d.borderRadius;
          out.add(<String, Object?>{
            ...rect,
            'bg': hex(d.color),
            'bd': b is Border ? '${b.top.width} ${hex(b.top.color)}' : '',
            'rad': r is BorderRadius ? r.topLeft.x : 0,
          });
        }
      } else if (o is RenderParagraph) {
        final code = o.text.toPlainText().runes;
        if (code.length == 1 && code.first >= 0xE000 && code.first < 0xF900) {
          out.add(<String, Object?>{
            ...rect,
            'icon': code.first.toRadixString(16),
            'col': hex((o.text as TextSpan).style?.color),
          });
        }
      } else if (o.runtimeType.toString() == 'RenderSvgPicture' ||
          o.runtimeType.toString().contains('VectorGraphic')) {
        out.add(<String, Object?>{...rect, 'svg': true});
      }
    }
    o.visitChildren(visit);
  }

  visit(tester.binding.renderViews.first);
  return out;
}

/// Writes the frame as `<name>.img` (a PNG at DPR 2) and its texts as JSON.
Future<void> shootFrame(WidgetTester tester, String name) async {
  for (final (text, left, baseline)
      in frameExpected[name] ?? const <(String, double, double)>[]) {
    final near = frameTexts(tester).any(
      (t) =>
          t.text == text &&
          (t.left - left).abs() < 1.5 &&
          (t.baseline - baseline).abs() < 1.6,
    );
    expect(near, isTrue, reason: '$name: "$text" at $left, $baseline');
  }
  if (framesDir.isEmpty) return;
  await settleImages(tester);
  await tester.runAsync(() async {
    final RenderView view = tester.binding.renderViews.first;
    final OffsetLayer layer = view.debugLayer! as OffsetLayer;
    final ui.Image image = await layer.toImage(
      Offset.zero & view.size,
      pixelRatio: 2,
    );
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$framesDir/$name.img').writeAsBytesSync(png!.buffer.asUint8List());
    File(
      '$framesDir/$name.boxes',
    ).writeAsStringSync(jsonEncode(frameBoxes(tester)));
    File('$framesDir/$name.json').writeAsStringSync(
      jsonEncode(<Map<String, Object?>>[
        for (final t in frameTexts(tester))
          {
            's': t.text,
            'l': t.left,
            'r': t.right,
            'base': t.baseline,
            'size': t.style.fontSize,
            'w': t.style.fontWeight?.value,
            'ls': t.style.letterSpacing,
            'fam': t.style.fontFamily,
            'color': t.style.color?.toARGB32().toRadixString(16),
          },
      ]),
    );
  });
}
