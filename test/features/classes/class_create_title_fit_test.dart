// "Name and description" shows whole on a 360-wide phone, and every title
// keeps its size where it already fits.
import 'package:dabbler/features/classes/domain/class_draft.dart';
import 'package:dabbler/features/classes/presentation/screens/class_composer_screen.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';
import 'class_composer_test.dart' show filledDraft;
import 'classes_harness.dart';
import 'classes_render_support.dart';

void main() {
  setUpAll(loadRenderFonts);

  Future<(double needed, double room, double size)> title(
    WidgetTester tester, {
    required bool course,
    required double width,
    int step = ClassStep.name,
    String text = 'Name and description',
    Locale locale = const Locale('en'),
  }) async {
    await pumpFrame(
      tester,
      ClassComposerScreen(
        key: UniqueKey(),
        draft: filledDraft(course: course),
        initialStep: step,
      ),
      FakeClassesDataSource(),
      locale,
      partner: true,
      now: kNow,
      size: Size(width, 800),
    );
    final p = tester.renderObject<RenderParagraph>(rich(text).first);
    final span = p.text as TextSpan;
    return (
      p.getMaxIntrinsicWidth(double.infinity),
      p.constraints.maxWidth,
      p.textScaler.scale(
        span.style?.fontSize ?? DabblerType.displayFlowTitle.fontSize,
      ),
    );
  }

  final full = DabblerType.displayFlowTitle.fontSize;

  for (final course in <bool>[false, true]) {
    final kind = course ? 'course' : 'class';
    testWidgets('$kind, 360 wide: the title is whole', (tester) async {
      final (needed, room, size) = await title(
        tester,
        course: course,
        width: 360,
      );
      expect(needed, lessThanOrEqualTo(room));
      expect(size, lessThan(full));
      // Only as much smaller as it needs.
      expect(needed, greaterThan(room - 3));
    });

    testWidgets('$kind, 393 and 430 wide: the title is unchanged', (
      tester,
    ) async {
      for (final width in <double>[393, 430]) {
        final (needed, room, size) = await title(
          tester,
          course: course,
          width: width,
        );
        expect(size, full, reason: '$width');
        expect(needed, lessThanOrEqualTo(room), reason: '$width');
      }
    });
  }

  testWidgets('360 wide: only the title gets smaller', (tester) async {
    await title(tester, course: false, width: 360);
    final scaler = MediaQuery.textScalerOf(
      tester.element(find.byType(DabblerCreationFlowPage)),
    );
    expect(scaler.scale(full), lessThan(full));
    for (final other in <double>[12, 14, 16, 20, 24]) {
      expect(scaler.scale(other), other);
    }
  });
}
