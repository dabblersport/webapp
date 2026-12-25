// The dark create and edit flow in a light app: light status-bar icons while
// it is open, dark ones again when it closes.
import 'package:dabbler/core/system_ui/system_chrome_sync.dart';
import 'package:dabbler/features/classes/domain/class_draft.dart';
import 'package:dabbler/features/classes/presentation/screens/class_composer_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/class_edit_screen.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'classes_harness.dart';

void main() {
  const open = ValueKey<String>('open');

  for (final (name, screen) in <(String, Widget)>[
    ('create', const ClassComposerScreen()),
    (
      'create, last step',
      const ClassComposerScreen(initialStep: ClassStep.review),
    ),
    ('edit', const ClassEditScreen.ofClass(classId: 'c1')),
  ]) {
    testWidgets('$name: light icons while open, dark again after pop', (
      tester,
    ) async {
      SystemUiOverlayStyle style() => tester
          .widget<AnnotatedRegion<SystemUiOverlayStyle>>(
            find
                .descendant(
                  of: find.byType(SystemChromeSync),
                  matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
                )
                .first,
          )
          .value;

      void expectIcons(Brightness icons) {
        final s = style();
        // Android: the icons' own brightness. iOS: the bar's background.
        expect(s.statusBarIconBrightness, icons);
        expect(s.systemNavigationBarIconBrightness, icons);
        expect(
          s.statusBarBrightness,
          icons == Brightness.light ? Brightness.dark : Brightness.light,
        );
      }

      await pumpClasses(
        tester,
        Builder(
          builder: (context) => GestureDetector(
            key: open,
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.of(
              context,
            ).push(PageRouteBuilder<void>(pageBuilder: (_, _, _) => screen)),
          ),
        ),
        FakeClassesDataSource()..classes = {'c1': classRow(owner: true)},
        partner: true,
        toastHost: (child) =>
            SystemChromeSync(child: DabblerToastProvider(child: child)),
      );
      expectIcons(Brightness.dark);

      await tester.tap(find.byKey(open));
      await settle(tester);
      expect(find.byType(DabblerCreationFlowPage), findsOneWidget);
      expectIcons(Brightness.light);
      expect(style().statusBarColor, DabblerPalette.ink);

      Navigator.of(tester.element(find.byType(DabblerCreationFlowPage))).pop();
      await settle(tester);
      expect(find.byType(DabblerCreationFlowPage), findsNothing);
      expectIcons(Brightness.dark);
    });
  }
}
