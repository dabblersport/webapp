// KAN-1116, KAN-1119: renders frames 1A (several, one and no upcoming), 1B and
// the Classes history ones at 393 wide, EN, AR and dark, for a side-by-side check against the design. PNGs
// are written only with `--dart-define=CLASSES_SHOTS_DIR=<dir>`.

import 'package:dabbler/features/classes/presentation/providers/classes_providers.dart';
import 'package:dabbler/features/classes/presentation/screens/class_history_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/classes_screen.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_upcoming_row.dart';
import 'package:dabbler/features/explore/domain/history_record.dart';
import 'package:dabbler/features/explore/presentation/widgets/history_boxes.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';
import 'class_history_frames.dart';
import 'class_history_support.dart';
import 'classes_harness.dart';
import 'classes_render_support.dart';

void main() {
  setUpAll(loadRenderFonts);

  for (final locale in locales) {
    for (final brightness in Brightness.values) {
      final ar = locale.languageCode == 'ar';
      final tag =
          '${ar ? 'ar' : 'en'}${brightness == Brightness.dark ? '-dark' : ''}';

      Future<void> frame(
        WidgetTester tester,
        Widget home,
        HistoryDs ds, {
        bool partner = false,
        double height = 852,
      }) async {
        tester.view.padding = const FakeViewPadding(top: 50, bottom: 34);
        await pumpClasses(
          tester,
          home,
          ds,
          locale: locale,
          partner: partner,
          mySports: kMySports,
          hostName: ar ? 'معتز' : 'Moataz',
          size: Size(393, height),
          sectionTheme: true,
          now: kFrameNow,
          brightness: brightness,
          origin: (lat: 25.1, lng: 55.2),
        );
      }

      testWidgets('1A several upcoming ($tag)', (tester) async {
        final ds = listDs(ar);
        ds.my['hosting:upcoming'] = <Map<String, dynamic>>[
          junior(ar, DateTime(2026, 1, 5, 18)),
        ];
        ds.my['booked:upcoming']!.add(
          hoops(
            ar,
            DateTime(2026, 1, 7, 19, 30),
            my: 'booked',
            place: ('Safa Park Gate 2', 'حديقة الصفا بوابة 2'),
          ),
        );
        ds.classes['junior'] = <String, dynamic>{
          ...junior(ar, DateTime(2026, 1, 5, 18)),
          'pin_lat': 25.1378,
          'pin_lng': 55.2,
        };
        ds.classes['hoops'] = <String, dynamic>{
          ...hoops(ar, DateTime(2026, 1, 7, 19, 30)),
          'pin_lat': 25.1567,
          'pin_lng': 55.2,
        };
        await frame(tester, const ClassesScreen(), ds, partner: true);
        await shootClasses(tester, 'list-several-$tag');
        expect(find.byKey(ClassUpcomingRow.rowKey), findsOneWidget);
        expect(rich(ar ? '4.2 كم' : '4.2 km'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('1A one upcoming ($tag)', (tester) async {
        final ds = listDs(ar);
        ds.my['booked:upcoming']!.insert(
          0,
          junior(ar, DateTime(2026, 1, 5, 18), my: 'booked'),
        );
        await frame(tester, const ClassesScreen(), ds);
        await shootClasses(tester, 'list-one-$tag');
        expect(find.byKey(ClassUpcomingRow.rowKey), findsOneWidget);
      });

      testWidgets('1A no upcoming ($tag)', (tester) async {
        await frame(tester, const ClassesScreen(), listDs(ar));
        await shootClasses(tester, 'list-none-$tag');
        expect(find.byKey(ClassUpcomingRow.rowKey), findsNothing);
      });

      testWidgets('1B calendar ($tag)', (tester) async {
        await frame(tester, const ClassesScreen(), calendarDs(ar));
        final scope = ProviderScope.containerOf(
          tester.element(find.byType(ClassesScreen)),
        );
        scope.read(classesViewProvider.notifier).state = ClassesView.calendar;
        scope.read(classesCalendarDayProvider.notifier).state = DateTime(
          2026,
          1,
          7,
        );
        await settle(tester);
        await shootClasses(tester, 'calendar-$tag');
      });

      for (final partner in <bool>[false, true]) {
        final who = partner ? 'partner' : 'contributor';

        testWidgets('6 history, $who ($tag)', (tester) async {
          await frame(
            tester,
            const ClassHistoryScreen(),
            classHistoryDs(ar: ar),
            partner: partner,
            height: 1476,
          );
          await shootClasses(tester, 'history-$who-$tag');
          await tester.tap(
            find.byKey(
              HistoryBoxes.keyOf(
                partner ? HistoryFilter.paymentMissing : HistoryFilter.notPaid,
              ),
            ),
          );
          await settle(tester);
          await shootClasses(tester, 'history-$who-filter-$tag');
          await tester.tap(
            find.widgetWithText(DabblerChip, ar ? 'بادل' : 'Padel'),
          );
          await settle(tester);
          await shootClasses(tester, 'history-$who-filter-padel-$tag');
          await tester.tap(find.byKey(HistoryBoxes.keyOf(HistoryFilter.all)));
          await settle(tester);
          await shootClasses(tester, 'history-$who-padel-$tag');
          expect(tester.takeException(), isNull);
        });

        testWidgets('6 empty history, $who ($tag)', (tester) async {
          await frame(
            tester,
            const ClassHistoryScreen(),
            HistoryDs(ar),
            partner: partner,
          );
          await shootClasses(tester, 'history-empty-$who-$tag');
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
