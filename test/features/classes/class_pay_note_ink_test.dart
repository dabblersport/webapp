// KAN-1111: the "Pay at venue" note reads in the amber tile's own ink, dark
// and light (design 2A: `color: var(--tile-amber-ink)` on the whole note).

import 'package:dabbler/features/classes/presentation/screens/class_detail_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/course_detail_screen.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_info_cards.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/contrast.dart';
import '../../support/render_mode.dart';
import 'classes_harness.dart';
import 'classes_render_support.dart';

void main() {
  setUpAll(loadRenderFonts);

  for (final brightness in Brightness.values) {
    for (final locale in locales) {
      final tag = '${brightness.name}-${locale.languageCode}';

      testWidgets('the note takes the amber ink — $tag', (tester) async {
        final ds = FakeClassesDataSource()..classes['c1'] = classRow();
        await pumpFrame(
          tester,
          const ClassDetailScreen(classId: 'c1'),
          ds,
          locale,
          size: const Size(390, 1100),
          brightness: brightness,
        );
        final note = find.byKey(PayAtVenueNote.noteKey);
        expect(note, findsOneWidget);
        final amber = DabblerColors.of(tester.element(note)).tileAmberTone;
        expect(tester.widget<DabblerSurface>(note).fill, amber.surface);
        // The glyph and both runs of the words.
        final inks = <Color?>[
          for (final t in tester.widgetList<RichText>(
            find.descendant(of: note, matching: find.byType(RichText)),
          ))
            ...textInks(t.text),
        ];
        expect(inks.length, 3);
        for (final ink in inks) {
          expect(ink, amber.ink);
          expect(contrastRatio(ink!, amber.surface), greaterThan(4.5));
        }
        await shootClasses(tester, 'class-player-$tag');
      });

      testWidgets('class as host, course: frames — $tag', (tester) async {
        final ds = FakeClassesDataSource()
          ..classes['c1'] = classRow(owner: true)
          ..courses['co1'] = courseRow();
        await pumpFrame(
          tester,
          const ClassDetailScreen(classId: 'c1'),
          ds,
          locale,
          partner: true,
          size: const Size(390, 1100),
          brightness: brightness,
        );
        expect(find.byKey(PayAtVenueNote.noteKey), findsOneWidget);
        await shootClasses(tester, 'class-host-$tag');
        await tester.pumpWidget(const SizedBox());
        await pumpFrame(
          tester,
          const CourseDetailScreen(courseId: 'co1'),
          ds,
          locale,
          size: const Size(390, 1100),
          brightness: brightness,
        );
        // On the course page the words sit on the page, not on amber.
        expect(find.byKey(PayAtVenueNote.noteKey), findsOneWidget);
        await shootClasses(tester, 'course-$tag');
      }, skip: classesShotsDir.isEmpty);
    }
  }
}
