import 'package:dabbler/core/utils/search_fold.dart';

/// A venue space a partner can hold a class at (the creation flow's "Venue ·
/// Pick from the list", KAN-1093): `venue_spaces` with its venue.
class ClassVenueSpace {
  const ClassVenueSpace({
    required this.id,
    required this.venueEn,
    this.venueAr,
    this.spaceEn,
    this.spaceAr,
    this.area,
    this.areaId,
    this.lat,
    this.lng,
  });

  final String id;
  final String venueEn;
  final String? venueAr;
  final String? spaceEn;
  final String? spaceAr;
  final String? area;
  final String? areaId;
  final double? lat;
  final double? lng;

  /// "Padel Pro JLT", in the viewer's language.
  String venueName(bool arabic) =>
      arabic ? (_str(venueAr) ?? venueEn) : venueEn;

  /// "Padel Pro JLT · Court 1" when the space has its own name.
  String label(bool arabic) {
    final space = arabic ? (_str(spaceAr) ?? _str(spaceEn)) : _str(spaceEn);
    final venue = venueName(arabic);
    return space == null || space == venue ? venue : '$venue · $space';
  }

  /// Whether a search for [query] finds this space: by its venue's or its own
  /// name in either language, or by its area ([areaAr] is its Arabic name).
  bool matches(String query, {String? areaAr}) => searchMatches(
    query,
    <String?>[venueEn, venueAr, spaceEn, spaceAr, area, areaAr],
  );

  static String? _str(Object? v) =>
      v is String && v.trim().isNotEmpty ? v.trim() : null;

  static double? _num(Object? v) => v is num ? v.toDouble() : null;

  static ClassVenueSpace fromRow(Map<String, dynamic> j) {
    final v = j['venue'] is Map
        ? Map<String, dynamic>.from(j['venue'] as Map)
        : const <String, dynamic>{};
    return ClassVenueSpace(
      id: j['id'] as String,
      venueEn: _str(v['name_en']) ?? _str(j['name_en']) ?? '',
      venueAr: _str(v['name_ar']),
      spaceEn: _str(j['name_en']),
      spaceAr: _str(j['name_ar']),
      area: _str(v['area']),
      areaId: _str(v['area_id']),
      lat: _num(v['latitude'] ?? v['lat']),
      lng: _num(v['longitude'] ?? v['lng']),
    );
  }
}
