// KAN-1093: the class place card draws the live map (the app's DabblerMap,
// as on venue detail) on the class's dropped pin, or on its venue's
// coordinates, with the pin marker there; the placeholder only when the
// class has no coordinates.

import 'package:dabbler/core/maps/dabbler_map.dart';
import 'package:dabbler/features/classes/domain/class_models.dart';
import 'package:dabbler/features/classes/presentation/screens/class_detail_screen.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_detail_parts.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import 'classes_harness.dart';

void main() {
  Future<void> pump(WidgetTester tester, Map<String, dynamic> row) async {
    final ds = FakeClassesDataSource()..classes['c1'] = row;
    await pumpClasses(tester, const ClassDetailScreen(classId: 'c1'), ds);
  }

  testWidgets('a pinned class shows the live map on its pin', (tester) async {
    await pump(tester, classRow());
    expect(find.byKey(ClassPlaceCard.mapKey), findsOneWidget);
    expect(find.byType(DabblerMapPlaceholder), findsNothing);
    final map = tester.widget<DabblerMap>(find.byType(DabblerMap));
    expect(map.initialCenter, const LatLng(25.1, 55.2));
    expect(map.showUserLocation, isFalse);
    expect(map.markers.single.point, const LatLng(25.1, 55.2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a venue class centres the map on its venue', (tester) async {
    await pump(
      tester,
      classRow()
        ..['pin_lat'] = null
        ..['pin_lng'] = null
        ..['venue_space_id'] = 'vs1'
        ..['venue_lat'] = 25.07
        ..['venue_lng'] = 55.14,
    );
    final map = tester.widget<DabblerMap>(find.byType(DabblerMap));
    expect(map.initialCenter, const LatLng(25.07, 55.14));
    expect(map.markers.single.point, const LatLng(25.07, 55.14));
  });

  testWidgets('no coordinates keeps the placeholder', (tester) async {
    await pump(
      tester,
      classRow()
        ..['pin_lat'] = null
        ..['pin_lng'] = null,
    );
    expect(find.byType(DabblerMap), findsNothing);
    expect(find.byType(DabblerMapPlaceholder), findsOneWidget);
  });

  test('mapPoint prefers the pin, then the venue', () {
    final both = ClassDetail.fromJson(
      classRow()
        ..['venue_lat'] = 1.0
        ..['venue_lng'] = 2.0,
    );
    expect(both.mapPoint, (lat: 25.1, lng: 55.2));
    final venue = ClassDetail.fromJson(
      classRow()
        ..['pin_lat'] = null
        ..['pin_lng'] = null
        ..['venue_lat'] = 1.0
        ..['venue_lng'] = 2.0,
    );
    expect(venue.mapPoint, (lat: 1.0, lng: 2.0));
  });
}
