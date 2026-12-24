// KAN-1093 QA round 4, B1, B2 and B4: the creation flow against the
// Creation design at its 393x852 frame size.
// B1: the month link and the review's Schedule row draw the frame's
//     dot-grid calendar (`calendar-1`); the review's Sessions row draws
//     `repeat` two-tone.
// B2: in Arabic the course price card and the course review fit above the
//     footer (the creation text keeps the frame's line heights), and a
//     shorter screen scrolls rather than clips.
// B4: in Arabic the "Add if you like" chips wrap "Coach bio" to a second
//     row, as the frame does.

import 'package:dabbler/features/classes/domain/class_draft.dart';
import 'package:dabbler/features/classes/domain/class_models.dart';
import 'package:dabbler/features/classes/presentation/screens/class_composer_screen.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';
import 'classes_harness.dart';
import 'classes_render_support.dart';

const Size _frame = Size(393, 852);
final DateTime _now = DateTime(2026, 1, 5, 10);
const _padel = ClassSport(id: 's1', nameEn: 'Padel', nameAr: 'بادل');

ClassDraft _draft({bool course = true}) {
  final d = ClassDraft()
    ..type = course ? ClassDraftType.course : ClassDraftType.single
    ..sportId = _padel.id
    ..sport = _padel
    ..level = ClassLevel.beginner
    ..date = DateTime(2026, 1, 5)
    ..startMinutes = 18 * 60
    ..durationMinutes = 60
    ..sessionCount = 8
    ..capacity = 12
    ..priceAed = 60
    ..coursePriceAed = 400
    ..placeKind = ClassPlaceKind.venue
    ..venueSpaceId = 'vs1'
    ..placeLabel = 'بادل برو أبراج بحيرات جميرا';
  if (course) d.weekdays.addAll(<int>[1, 3]);
  return d;
}

Future<void> _pump(
  WidgetTester tester,
  int step, {
  Locale locale = const Locale('ar'),
  Size size = _frame,
  bool course = true,
}) => pumpFrame(
  tester,
  ClassComposerScreen(
    draft: _draft(course: course),
    initialStep: step,
    onPublished: (_, _) {},
  ),
  FakeClassesDataSource(),
  locale,
  partner: true,
  now: _now,
  size: size,
);

double _overflow(WidgetTester tester) => tester
    .state<ScrollableState>(find.byType(Scrollable).first)
    .position
    .maxScrollExtent;

/// Fits: at most the body's own bottom padding scrolls, never content (the
/// frame's content also runs into that padding).
final Matcher _fits = lessThanOrEqualTo(
  DabblerCreationFlowPage.defaultBodyPadding.bottom,
);

Iterable<String> _icons(WidgetTester tester) =>
    tester.widgetList<DabblerIcon>(find.byType(DabblerIcon)).map((i) => i.name);

void main() {
  setUpAll(loadRenderFonts);

  testWidgets('B1: the month link draws the dot-grid calendar', (tester) async {
    await _pump(tester, ClassStep.schedule, locale: const Locale('en'));
    expect(_icons(tester), contains('calendar-1'));
    expect(_icons(tester), isNot(contains('calendar')));
  });

  for (final ar in [false, true]) {
    final locale = Locale(ar ? 'ar' : 'en');
    testWidgets('B1/B2 ${locale.languageCode}: the course review fits, with '
        'the dot-grid calendar and a two-tone repeat', (tester) async {
      await _pump(tester, ClassStep.name, locale: locale);
      await tester.tap(classContinue());
      await settle(tester);
      expect(find.byKey(const ValueKey('class-create-review')), findsOne);
      expect(_overflow(tester), _fits);
      expect(_icons(tester), contains('calendar-1'));
      expect(_icons(tester), isNot(contains('calendar')));
      expect(
        find.byWidgetPredicate(
          (w) => w is DabblerTwoToneIcon && w.name == 'repeat',
        ),
        findsOneWidget,
      );
    });

    testWidgets('B2 ${locale.languageCode}: the course price card fits', (
      tester,
    ) async {
      await _pump(tester, ClassStep.price, locale: locale);
      expect(_overflow(tester), _fits);
    });
  }

  testWidgets('B2: a shorter screen scrolls the price step, not clips', (
    tester,
  ) async {
    await _pump(tester, ClassStep.price, size: const Size(393, 700));
    expect(_overflow(tester), greaterThan(0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('B2: Arabic creation text keeps the frame line heights', (
    tester,
  ) async {
    await _pump(tester, ClassStep.price);
    // "دورة أو حضور فردي" (15/21) over "الدورة كاملة أو حصة منها" (12/17).
    final title = tester.getSize(find.text('دورة أو حضور فردي'));
    expect(title.height, 21);
    final card = find.ancestor(
      of: find.text('دورة أو حضور فردي'),
      matching: find.byType(DabblerCreationRadioCard),
    );
    // Three rows of 7 + 21 + 17 + 7, two dividers and the card's border.
    expect(tester.getSize(card).height, lessThanOrEqualTo(3 * 52 + 2 + 2));
  });

  testWidgets('B4: the Arabic "Add if you like" chips wrap Coach bio', (
    tester,
  ) async {
    await _pump(tester, ClassStep.name, course: false);
    Rect chip(String name) =>
        tester.getRect(find.byKey(ValueKey<String>('class-create-add-$name')));
    expect(chip('ages').top, chip('whatToBring').top);
    expect(chip('coachBio').top, greaterThan(chip('ages').bottom));
  });
}
