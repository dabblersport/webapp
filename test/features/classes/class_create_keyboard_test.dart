// KAN-1107: the creation flow's price and name steps with the keyboard open.
import 'package:dabbler/features/classes/domain/class_draft.dart';
import 'package:dabbler/features/classes/presentation/screens/class_composer_screen.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';
import 'class_composer_test.dart' show filledDraft;
import 'classes_harness.dart';
import 'classes_render_support.dart';

const _name = ValueKey<String>('class-create-name');
const _description = ValueKey<String>('class-create-description');

void main() {
  setUpAll(loadRenderFonts);

  Future<void> pumpStep(
    WidgetTester tester,
    ClassDraft draft,
    int step, {
    Locale locale = const Locale('en'),
    Size size = const Size(393, 852),
  }) => pumpFrame(
    tester,
    ClassComposerScreen(draft: draft, initialStep: step),
    FakeClassesDataSource(),
    locale,
    partner: true,
    now: kNow,
    size: size,
  );

  void expectInView(WidgetTester tester, Rect rect) {
    final body = tester.getRect(find.byType(SingleChildScrollView).first);
    expect(rect.top, greaterThanOrEqualTo(body.top - 0.01));
    expect(rect.bottom, lessThanOrEqualTo(body.bottom + 0.01));
    final top = tester.view.physicalSize.height - tester.view.viewInsets.bottom;
    expect(tester.getRect(classContinue()).bottom, lessThan(top));
  }

  Future<void> focus(WidgetTester tester, Key field, double keyboard) async {
    await tester.showKeyboard(find.byKey(field));
    tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
    await settle(tester);
    expect(tester.testTextInput.isVisible, isTrue);
  }

  for (final course in <bool>[false, true]) {
    testWidgets('${course ? 'course' : 'class'} price: typed with the number '
        'pad open, then on in one tap', (tester) async {
      await pumpStep(
        tester,
        filledDraft(course: course)
          ..priceAed = null
          ..coursePriceAed = null,
        ClassStep.price,
      );
      final field = ValueKey<String>(
        course ? 'class-create-course-price' : 'class-create-price',
      );
      await focus(tester, field, 300);
      tester.testTextInput.enterText('60');
      await settle(tester);
      expectInView(tester, tester.getRect(find.byKey(field)));
      expect(tester.getRect(classContinue()).bottom, lessThan(852 - 300));
      await tester.tap(classContinue());
      await settle(tester);
      expect(find.byKey(_name), findsOneWidget);
      expect(tester.testTextInput.isVisible, isFalse);
    });
  }

  for (final size in const <Size>[Size(393, 852), Size(360, 640)]) {
    for (final locale in locales) {
      testWidgets('name step, $size, $locale: what is typed stays above the '
          'footer', (tester) async {
        await pumpStep(
          tester,
          filledDraft(),
          ClassStep.name,
          locale: locale,
          size: size,
        );
        expect(tester.testTextInput.isVisible, isFalse);
        await focus(tester, _name, 380);
        expectInView(tester, tester.getRect(find.byKey(_name)));

        await tester.testTextInput.receiveAction(TextInputAction.next);
        await settle(tester);
        expect(tester.testTextInput.isVisible, isTrue);
        var text = '';
        for (var i = 1; i <= 5; i++) {
          text = i == 1 ? 'Line 1' : '$text\nLine $i';
          tester.testTextInput.enterText(text);
          await settle(tester);
          final state = tester.state<EditableTextState>(
            find.descendant(
              of: find.byKey(_description),
              matching: find.byType(EditableText),
            ),
          );
          expect(state.textEditingValue.text, text);
          final caret = state.renderEditable
              .getLocalRectForCaret(state.textEditingValue.selection.extent)
              .shift(state.renderEditable.localToGlobal(Offset.zero));
          expectInView(tester, caret);
        }

        // A field opened by the last chips.
        final chip = find.byKey(
          const ValueKey<String>('class-create-add-coachBio'),
        );
        final position = Scrollable.of(tester.element(chip)).position;
        position.jumpTo(position.maxScrollExtent);
        await tester.pump();
        expectInView(tester, tester.getRect(chip));
        await tester.tap(chip);
        await settle(tester);
        const bio = ValueKey<String>('class-create-detail-coachBio');
        await tester.showKeyboard(find.byKey(bio));
        await settle(tester);
        expectInView(tester, tester.getRect(find.byKey(bio)));

        await tester.tap(classContinue());
        await settle(tester);
        expect(tester.testTextInput.isVisible, isFalse);
        expect(find.byType(DabblerReviewCard), findsOneWidget);
      });
    }
  }
}
