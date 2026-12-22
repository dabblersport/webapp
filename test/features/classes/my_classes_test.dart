import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/features/classes/presentation/screens/my_classes_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import 'classes_harness.dart';

Map<String, dynamic> _mine({String status = 'open', String? my}) =>
    <String, dynamic>{
      ...classRow(title: 'Tennis Match Play'),
      'kind': 'class',
      'booked_count': 7,
      'paid_count': 5,
      'my_status': my,
      'status': status,
    };

void main() {
  for (final locale in locales) {
    final ar = locale.languageCode == 'ar';
    testWidgets(
      'partner: Hosting and Booked, Upcoming and Past (${locale.languageCode})',
      (tester) async {
        final ds = FakeClassesDataSource()
          ..mine = <Map<String, dynamic>>[_mine()];
        await pumpClasses(
          tester,
          const MyClassesScreen(),
          ds,
          locale: locale,
          partner: true,
        );
        expect(find.text(ar ? 'أستضيفها' : 'Hosting'), findsOneWidget);
        expect(find.text(ar ? 'المحجوزة' : 'Booked'), findsOneWidget);
        expect(find.text('Tennis Match Play'), findsOneWidget);
        expect(
          find.text(
            ar
                ? '7 من 12 محجوز · 5 من 7 دفعوا'
                : '7 of 12 booked · 5 of 7 paid',
          ),
          findsOneWidget,
        );
        expect(ds.calls.last.$2, {'p_role': 'hosting', 'p_when': 'upcoming'});
        await tester.tap(find.text(ar ? 'سابقة' : 'Past'));
        await settle(tester);
        expect(ds.calls.last.$2, {'p_role': 'hosting', 'p_when': 'past'});
        await tester.tap(find.text(ar ? 'المحجوزة' : 'Booked'));
        await settle(tester);
        expect(ds.calls.last.$2, {'p_role': 'booked', 'p_when': 'past'});
      },
    );
  }

  testWidgets('player: booked only, cancelled by coach', (tester) async {
    final ds = FakeClassesDataSource()
      ..mine = <Map<String, dynamic>>[_mine(status: 'cancelled', my: 'booked')];
    await pumpClasses(tester, const MyClassesScreen(), ds);
    expect(find.text('Hosting'), findsNothing);
    expect(find.text('Cancelled by coach'), findsOneWidget);
    expect(ds.calls.last.$1, SupabaseConfig.rpcMyClassesFn);
    expect(ds.calls.last.$2['p_role'], 'booked');
  });

  testWidgets('cold load waits for the persona before listing', (tester) async {
    final ds = FakeClassesDataSource()..mine = <Map<String, dynamic>>[_mine()];
    await pumpClasses(
      tester,
      const MyClassesScreen(),
      ds,
      personaPending: true,
    );
    expect(find.text('Nothing here yet'), findsNothing);
    expect(
      ds.calls.where((c) => c.$1 == SupabaseConfig.rpcMyClassesFn),
      isEmpty,
    );
  });
}
