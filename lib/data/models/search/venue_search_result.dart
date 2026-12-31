/// A venue returned by the unified search RPC: its id, name and area. The
/// Arabic halves are null on a server that does not send them yet, and for a
/// venue without an Arabic name.
class VenueSearchResult {
  final String id;
  final String name;
  final String? nameAr;
  final String? area;
  final String? areaAr;

  const VenueSearchResult({
    required this.id,
    required this.name,
    this.nameAr,
    this.area,
    this.areaAr,
  });

  factory VenueSearchResult.fromJson(Map<String, dynamic> json) =>
      VenueSearchResult(
        id: (json['entity_id'] ?? json['id'] ?? '').toString(),
        name: (json['title'] ?? json['name'] ?? '').toString(),
        nameAr: json['title_ar'] as String?,
        area: json['subtitle'] as String?,
        areaAr: json['subtitle_ar'] as String?,
      );
}
