// "Booked" and "You're on the waitlist" run the sport's picture behind the
// status bar: its icons contrast with the picture and return on close.
import 'package:dabbler/core/system_ui/system_chrome_sync.dart';
import 'package:dabbler/features/classes/domain/class_models.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_outcome_screens.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_outcome_sheets.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'classes_harness.dart';

void main() {
  const open = ValueKey<String>('open');
  final summary = ClassSummary(
    title: 'Padel basics',
    startAt: DateTime(2030, 1, 7, 18),
    endAt: DateTime(2030, 1, 7, 19),
  );

  for (final (sport, icons) in <(String, Brightness)>[
    ('Padel', Brightness.light),
    ('Cricket', Brightness.dark),
    // No artwork: the page's dark green ground.
    ('Chess', Brightness.light),
  ]) {
    final s = ClassSport(id: 's', nameEn: sport);
    for (final (name, screen) in <(String, Widget)>[
      (
        'booked',
        ClassBookedScreen(
          summary: summary,
          sport: s,
          leaveUntil: DateTime(2030, 1, 7, 12),
          hasChat: false,
        ),
      ),
      (
        'waitlist',
        ClassWaitlistScreen(summary: summary, sport: s, position: 2),
      ),
    ]) {
      testWidgets('$name, $sport: $icons while open, dark after', (
        tester,
      ) async {
        SystemUiOverlayStyle style() => tester
            .widget<AnnotatedRegion<SystemUiOverlayStyle>>(
              find
                  .descendant(
                    of: find.byType(SystemChromeSync),
                    matching: find.byType(
                      AnnotatedRegion<SystemUiOverlayStyle>,
                    ),
                  )
                  .first,
            )
            .value;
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
          FakeClassesDataSource(),
          size: const Size(800, 1400),
          toastHost: (child) =>
              SystemChromeSync(child: DabblerToastProvider(child: child)),
        );
        expect(style().statusBarIconBrightness, Brightness.dark);

        await tester.tap(find.byKey(open));
        await settle(tester);
        expect(style().statusBarIconBrightness, icons);
        // The picture shows through the bar.
        expect(style().statusBarColor!.a, 0);

        Navigator.of(tester.element(find.byType(ClassOutcomeFrame))).pop();
        await settle(tester);
        expect(style().statusBarIconBrightness, Brightness.dark);
      });
    }
  }
}
