// KAN-1116: renders frames 1A (several, one and no upcoming), 1B and 6A-6D at
// 393x852, EN, AR and dark, for a side-by-side check against the design. PNGs
// are written only with `--dart-define=CLASSES_SHOTS_DIR=<dir>`.

import 'package:dabbler/features/classes/presentation/providers/classes_providers.dart';
import 'package:dabbler/features/classes/presentation/screens/class_history_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/classes_screen.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_upcoming_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';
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
      }) async {
        tester.view.padding = const FakeViewPadding(top: 50, bottom: 34);
        await pumpClasses(
          tester,
          home,
          ds,
          locale: locale,
          partner: partner,
          size: const Size(393, 852),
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

      testWidgets('6A, 6B partner ($tag)', (tester) async {
        await frame(
          tester,
          const ClassHistoryScreen(),
          historyDs(ar),
          partner: true,
        );
        await shootClasses(tester, 'history-hosted-$tag');
        await tester.tap(find.text(ar ? 'حضرتها' : 'Attended'));
        await settle(tester);
        await shootClasses(tester, 'history-attended-$tag');
      });

      testWidgets('6C contributor ($tag)', (tester) async {
        await frame(tester, const ClassHistoryScreen(), historyDs(ar));
        await shootClasses(tester, 'history-contributor-$tag');
      });

      testWidgets('6D empty ($tag)', (tester) async {
        await frame(tester, const ClassHistoryScreen(), HistoryDs(ar));
        await shootClasses(tester, 'history-empty-$tag');
      });
    }
  }
}
