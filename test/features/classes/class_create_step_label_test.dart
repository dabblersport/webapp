// The create flow's progress is read out in the app's language.
import 'package:dabbler/features/classes/presentation/screens/class_composer_screen.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'classes_harness.dart';

void main() {
  for (final code in <String>['en', 'ar']) {
    testWidgets('step label - $code', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpClasses(
        tester,
        const ClassComposerScreen(),
        FakeClassesDataSource(),
        locale: Locale(code),
      );
      final l = lookupAppLocalizations(Locale(code));
      expect(find.bySemanticsLabel(l.classes_step_of(1, 7)), findsOneWidget);
      if (code == 'ar') {
        expect(find.bySemanticsLabel(RegExp('Step')), findsNothing);
      }
      handle.dispose();
    });
  }
}
