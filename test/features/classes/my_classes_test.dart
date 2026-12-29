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

/// Answers Upcoming and Past with their own rows.
class _Ds extends FakeClassesDataSource {
  _Ds({this.upcoming = const [], this.past = const []});

  final List<Map<String, dynamic>> upcoming;
  final List<Map<String, dynamic>> past;

  @override
  Future<List<Map<String, dynamic>>> myClasses(
    String role,
    String when, {
    int limit = 50,
    DateTime? before,
  }) async {
    await super.myClasses(role, when);
    return when == 'past' ? past : upcoming;
  }
}

void main() {
  for (final locale in locales) {
    final ar = locale.languageCode == 'ar';
    testWidgets(
      'partner: Hosting and Booked, Upcoming and Past (${locale.languageCode})',
      (tester) async {
        final ds = _Ds(
          upcoming: <Map<String, dynamic>>[_mine()],
          past: <Map<String, dynamic>>[
            {..._mine(status: 'cancelled'), 'title': 'Old Class'},
          ],
        );
        await pumpClasses(
          tester,
          const MyClassesScreen(),
          ds,
          locale: locale,
          partner: true,
        );
        expect(find.text(ar ? 'أستضيفها' : 'Hosting'), findsOneWidget);
        expect(find.text(ar ? 'محجوز' : 'Booked'), findsOneWidget);
        // Both sections on one page (frame 6A).
        expect(find.text(ar ? 'قادمة' : 'Upcoming'), findsOneWidget);
        expect(find.text(ar ? 'سابقة' : 'Past'), findsOneWidget);
        expect(find.text('Tennis Match Play'), findsOneWidget);
        expect(find.text('Old Class'), findsOneWidget);
        expect(find.text(ar ? '5/7 دفعوا' : '5/7 paid'), findsOneWidget);
        expect(find.text('7/12'), findsOneWidget);
        expect(
          find.text(ar ? 'ألغاها المدرب' : 'Cancelled by coach'),
          findsOneWidget,
        );
        final asked = {
          for (final c in ds.calls) '${c.$2['p_role']}:${c.$2['p_when']}',
        };
        expect(asked, {'hosting:upcoming', 'hosting:past'});
        await tester.tap(find.text(ar ? 'محجوز' : 'Booked'));
        await settle(tester);
        expect(ds.calls.last.$2['p_role'], 'booked');
      },
    );
  }

  testWidgets(
    'player: both tabs, Booked selected, the past row shows its day',
    (tester) async {
      final ds = _Ds(
        past: <Map<String, dynamic>>[_mine(status: 'cancelled', my: 'booked')],
      );
      await pumpClasses(tester, const MyClassesScreen(), ds);
      // Frame 6B: Hosting and Booked for everyone; a player opens on Booked.
      expect(find.text('Hosting'), findsOneWidget);
      expect(find.text('Booked'), findsOneWidget);
      expect(find.text('Cancelled'), findsOneWidget);
      expect(find.text('Sat 5 Jan'), findsOneWidget);
      expect(ds.calls.last.$1, SupabaseConfig.rpcMyClassesFn);
      expect(ds.calls.last.$2['p_role'], 'booked');
    },
  );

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
