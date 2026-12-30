// KAN-1110: an area's Arabic name, by its English name or its id, with the
// English one while the server has no Arabic for it.
import 'package:dabbler/data/models/area.dart';
import 'package:dabbler/features/classes/domain/class_venue_space.dart';
import 'package:dabbler/features/location/providers/area_names_provider.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _row(String id, String name, [String? ar]) => {
  'id': id,
  'name': name,
  'district': 'Dubai',
  'city': 'Dubai',
  'country': 'UAE',
  'center_lat': 25.0,
  'center_lng': 55.0,
  'name_ar': ?ar,
};

void main() {
  final names = AreaNames([
    Area.fromJson(_row('q', 'Al Quoz', 'القوز')),
    Area.fromJson(_row('j', 'JLT', 'أبراج بحيرات جميرا')),
    Area.fromJson(_row('n', 'New Area')),
  ]);

  test('by name, then by id; null without an Arabic name', () {
    expect(names.arabic('al quoz '), 'القوز');
    expect(
      names.arabic('Jumeirah Lake Towers (JLT)', id: 'j'),
      'أبراج بحيرات جميرا',
    );
    expect(names.arabic('New Area', id: 'n'), isNull);
    expect(names.arabic(null), isNull);
    // The column is not there yet.
    expect(
      AreaNames([Area.fromJson(_row('q', 'Al Quoz'))]).arabic('Al Quoz'),
      isNull,
    );
  });

  test('a venue is found by its area in Arabic, however it is typed', () {
    final s = ClassVenueSpace.fromRow(const {
      'id': '1',
      'venue': {'name_en': 'Club', 'area': 'Al Quoz', 'area_id': 'q'},
    });
    final ar = names.arabic(s.area, id: s.areaId);
    expect(s.matches('القوز', areaAr: ar), isTrue);
    expect(s.matches('quoz', areaAr: ar), isTrue);
    expect(s.matches('القوز'), isFalse);
  });

  testWidgets('only an Arabic screen reads them', (tester) async {
    Future<String?> shown(String lang) async {
      String? out;
      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey(lang),
          overrides: [areaNamesProvider.overrideWith((ref) async => names)],
          child: Localizations(
            locale: Locale(lang),
            delegates: const [DefaultWidgetsLocalizations.delegate],
            child: Consumer(
              builder: (context, ref, _) {
                out = watchAreaNames(context, ref).arabic('Al Quoz');
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return out;
    }

    expect(await shown('ar'), 'القوز');
    expect(await shown('en'), isNull);
  });
}
