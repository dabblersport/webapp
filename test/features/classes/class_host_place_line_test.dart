import 'package:dabbler/features/classes/presentation/widgets/class_tags.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'classes_harness.dart';

/// KAN-1118, frames 1A and 1B: the organiser's name stays whole and only the
/// place is cut, with the dots at the end of its own reading direction.
void main() {
  const name = 'Gym Pro';
  const place = 'Hamdan Sports Complex · Main Gym Hall, second floor, room 4';

  for (final locale in const [Locale('en'), Locale('ar')]) {
    for (final compact in const [true, false]) {
      testWidgets('$locale compact=$compact', (tester) async {
        await pumpClasses(
          tester,
          Center(
            child: SizedBox(
              width: 245,
              child: ClassHostPlaceLine(
                partnerName: name,
                placeLabel: place,
                compact: compact,
              ),
            ),
          ),
          FakeClassesDataSource(),
          locale: locale,
        );
        RenderParagraph paragraph(String text) =>
            tester.renderObject<RenderParagraph>(
              find.descendant(
                of: find.text(text),
                matching: find.byType(RichText),
                matchRoot: true,
              ),
            );
        expect(tester.takeException(), isNull);
        expect(paragraph(name).didExceedMaxLines, isFalse);
        expect(paragraph(place).didExceedMaxLines, isTrue);
        expect(paragraph(place).textDirection, TextDirection.ltr);
      });
    }
  }
}
