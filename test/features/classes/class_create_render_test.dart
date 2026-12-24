// KAN-1093: renders every frame of the Creation design's class flow (step 0
// and class flow 2-7) at 390x844, DPR 2, EN and AR, with the frames' own
// data, for a side-by-side check against the design renders. Writes PNGs
// only with `--dart-define=CLASSES_SHOTS_DIR=<dir>`; otherwise it only pumps.

import 'package:dabbler/features/classes/domain/class_draft.dart';
import 'package:dabbler/features/classes/domain/class_models.dart';
import 'package:dabbler/features/classes/presentation/screens/class_composer_screen.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';
import 'classes_harness.dart';
import 'classes_render_support.dart';

/// The Creation frames are 393x852 (`Creation.dc.html`); the flow is also
/// pumped at 390x844 by the other class tests.
const Size _frameSize = Size(393, 852);

/// The frames' day: Monday 5 January, in the morning.
final DateTime _now = DateTime(2026, 1, 5, 10);

const _padel = ClassSport(id: 's1', nameEn: 'Padel', nameAr: 'بادل');

ClassDraft _draft(
  bool ar, {
  bool course = false,
  bool pin = false,
  bool priced = true,
}) {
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
    ..priceAed = priced ? 60 : null
    ..coursePriceAed = priced ? 400 : null;
  if (course) d.weekdays.addAll(<int>[1, 3]);
  if (pin) {
    d
      ..placeKind = ClassPlaceKind.pin
      ..pinLat = 25.18
      ..pinLng = 55.24
      ..placeLabel = ar ? 'حديقة الصفا، بوابة 2' : 'Safa Park Gate 2';
  } else {
    d
      ..placeKind = ClassPlaceKind.venue
      ..venueSpaceId = 'vs1'
      ..placeLabel = ar ? 'بادل برو أبراج بحيرات جميرا' : 'Padel Pro JLT';
  }
  return d;
}

/// "Class flow 3 · Place": the tiles' column `gap:8px` plus the card's
/// `margin-top:6px` (14px) above the card, and the page's `gap:16px` from the
/// card to Level.
void _expectPlaceGaps(WidgetTester tester) {
  final Rect tile = tester.getRect(
    find.byKey(const ValueKey<String>('class-create-venue')),
  );
  final Rect card = tester.getRect(
    find.byKey(const ValueKey<String>('class-create-place-card')),
  );
  final Rect level = tester.getRect(
    find.ancestor(
      of: find.byKey(const ValueKey<String>('class-create-level')),
      matching: find.byType(DabblerCreationSection),
    ),
  );
  expect(card.top - tile.bottom, 14);
  expect(level.top - card.bottom, 16);
}

void main() {
  setUpAll(loadRenderFonts);

  for (final locale in locales) {
    final ar = locale.languageCode == 'ar';
    final tag = ar ? 'AR' : 'EN';

    Future<void> frame(
      WidgetTester tester,
      String name,
      int step, {
      ClassDraft? draft,
    }) async {
      final d = draft ?? ClassDraft();
      await pumpFrame(
        tester,
        ClassComposerScreen(
          // A new flow per frame, not the last frame's state.
          key: ValueKey<String>(name),
          draft: d,
          initialStep: step,
          onPublished: (_, _) {},
        ),
        FakeClassesDataSource(),
        locale,
        partner: true,
        now: _now,
        size: _frameSize,
      );
      await shootClasses(tester, '${name}_$tag');
    }

    testWidgets('step 0 and type ($tag)', (tester) async {
      await frame(tester, 'C0_sport', ClassStep.sport);
      await frame(
        tester,
        'C2_type',
        ClassStep.type,
        draft: _draft(ar, course: true)..placeKind = null,
      );
    });

    testWidgets('place ($tag)', (tester) async {
      await frame(
        tester,
        'C3_venue',
        ClassStep.place,
        draft: _draft(ar, course: true),
      );
      _expectPlaceGaps(tester);
      await frame(
        tester,
        'C3_pin',
        ClassStep.place,
        draft: _draft(ar, pin: true),
      );
      _expectPlaceGaps(tester);
    });

    testWidgets('schedule ($tag)', (tester) async {
      await frame(tester, 'C4_class', ClassStep.schedule, draft: _draft(ar));
      await frame(
        tester,
        'C4_course',
        ClassStep.schedule,
        draft: _draft(ar, course: true),
      );
    });

    testWidgets('spots and price ($tag)', (tester) async {
      await frame(tester, 'C5_class', ClassStep.price, draft: _draft(ar));
      await frame(
        tester,
        'C5_class_empty',
        ClassStep.price,
        draft: _draft(ar, priced: false),
      );
      await frame(
        tester,
        'C5_course',
        ClassStep.price,
        draft: _draft(ar, course: true),
      );
      await frame(
        tester,
        'C5_course_empty',
        ClassStep.price,
        draft: _draft(ar, course: true, priced: false),
      );
      await frame(
        tester,
        'C5_course_changed',
        ClassStep.price,
        draft: _draft(ar, course: true)..sessionPriceOverride = 60,
      );
    });

    testWidgets('name and review ($tag)', (tester) async {
      for (final course in <bool>[false, true]) {
        final kind = course ? 'course' : 'class';
        final d = _draft(ar, course: course);
        await frame(tester, 'C6_$kind', ClassStep.name, draft: d);
        // The review shows what the name step suggested.
        await tester.tap(classContinue());
        await settle(tester);
        await shootClasses(tester, 'C7_${kind}_$tag');
      }
    });
  }
}
