import 'dart:math' as math;

import 'package:dabbler/features/venues/domain/venue_open_hours.dart';

class Venue {
  final String id;
  final String name;
  final String description;

  // Address components
  final String addressLine1;
  final String? addressLine2;
  final String city;
  final String state;
  final String country;
  final String postalCode;

  // Coordinates
  final double latitude;
  final double longitude;

  // Contact information
  final String? phone;
  final String? email;
  final String? website;

  // Operating hours (24-hour format)
  final String openingTime; // Format: "HH:mm"
  final String closingTime; // Format: "HH:mm"

  /// KAN-1072: the venue's IANA zone (`venues.timezone`); open/closed is
  /// judged on its clock, never the device's.
  final String timeZone;

  /// KAN-1072: the `opening_hours` rows; when present, today's row decides.
  final List<VenueHoursRow> openingHours;

  // Rating and pricing
  final double rating;
  final int totalRatings;

  /// KAN-1067: the venue's Google rating, shown only when Dabbler has none.
  final double? googleRating;
  final double pricePerHour;
  final String currency;

  /// KAN-1075 D11: `venues.name_ar`; the title in Arabic when set.
  final String? nameAr;

  /// KAN-1143: `venues.address_ar`; the address in Arabic when set.
  final String? addressAr;

  /// KAN-1075 D6: the lowest active `venue_spaces.price_per_hour` per sport
  /// key; a sport with no listed price is absent (unknown, not free).
  final Map<String, double> sportPrices;

  /// The name for [languageCode]: the Arabic name in Arabic when set.
  String localizedName(String languageCode) =>
      languageCode == 'ar' && (nameAr?.trim().isNotEmpty ?? false)
      ? nameAr!
      : name;

  /// The address for [languageCode]: the Arabic one in Arabic when set.
  String localizedAddress(String languageCode) =>
      languageCode == 'ar' && (addressAr?.trim().isNotEmpty ?? false)
      ? addressAr!
      : addressLine1;

  // Sports and amenities
  final List<String> supportedSports;
  final List<String> amenities;

  // Metadata
  final DateTime createdAt;
  final DateTime updatedAt;

  const Venue({
    required this.id,
    required this.name,
    required this.description,
    required this.addressLine1,
    this.addressLine2,
    required this.city,
    required this.state,
    required this.country,
    required this.postalCode,
    required this.latitude,
    required this.longitude,
    this.phone,
    this.email,
    this.website,
    required this.openingTime,
    required this.closingTime,
    this.timeZone = kDefaultVenueTimeZone,
    this.openingHours = const [],
    required this.rating,
    required this.totalRatings,
    this.googleRating,
    required this.pricePerHour,
    required this.currency,
    this.nameAr,
    this.addressAr,
    this.sportPrices = const {},
    required this.supportedSports,
    required this.amenities,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Get the full formatted address
  String get fullAddress {
    final components = [
      addressLine1,
      if (addressLine2 != null && addressLine2!.isNotEmpty) addressLine2!,
      city,
      state,
      postalCode,
      country,
    ];
    return components.join(', ');
  }

  /// Get short address (line1, city)
  String get shortAddress {
    return '$addressLine1, $city';
  }

  /// Whether the venue is open at [dateTime], on the venue's clock
  /// ([isVenueOpenAt], the rule the venue card's `is_open_now` follows).
  bool isOpenAt(DateTime dateTime) => isVenueOpenAt(
    now: dateTime,
    timeZone: timeZone,
    rows: openingHours,
    open: openingTime,
    close: closingTime,
  );

  /// Calculate distance from given coordinates in kilometers
  double distanceFrom(double lat, double lon) {
    return _calculateHaversineDistance(latitude, longitude, lat, lon);
  }

  /// Check if venue supports a specific sport
  bool supportsSport(String sport) {
    return supportedSports.contains(sport.toLowerCase()) ||
        supportedSports.any((s) => s.toLowerCase() == sport.toLowerCase());
  }

  /// Check if venue has a specific amenity
  bool hasAmenity(String amenity) {
    return amenities.contains(amenity.toLowerCase()) ||
        amenities.any((a) => a.toLowerCase() == amenity.toLowerCase());
  }

  /// Get rating display text
  String get ratingText {
    if (totalRatings == 0) return 'No ratings';
    return '${rating.toStringAsFixed(1)} ($totalRatings reviews)';
  }

  /// Get price display text
  String get priceText {
    return '$currency${pricePerHour.toStringAsFixed(0)}/hour';
  }

  // Private helper methods
  /// Calculate distance using Haversine formula
  double _calculateHaversineDistance(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const double earthRadius = 6371; // Earth's radius in kilometers

    final double dLat = _degreesToRadians(lat2 - lat1);
    final double dLon = _degreesToRadians(lon2 - lon1);

    final double a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degreesToRadians(lat1)) *
            math.cos(_degreesToRadians(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);

    final double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));

    return earthRadius * c;
  }

  double _degreesToRadians(double degrees) {
    return degrees * (math.pi / 180);
  }

  Venue copyWith({
    String? id,
    String? name,
    String? description,
    String? addressLine1,
    String? addressLine2,
    String? city,
    String? state,
    String? country,
    String? postalCode,
    double? latitude,
    double? longitude,
    String? phone,
    String? email,
    String? website,
    String? openingTime,
    String? closingTime,
    double? rating,
    int? totalRatings,
    double? pricePerHour,
    String? currency,
    List<String>? supportedSports,
    List<String>? amenities,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Venue(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      addressLine1: addressLine1 ?? this.addressLine1,
      addressLine2: addressLine2 ?? this.addressLine2,
      city: city ?? this.city,
      state: state ?? this.state,
      country: country ?? this.country,
      postalCode: postalCode ?? this.postalCode,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      website: website ?? this.website,
      openingTime: openingTime ?? this.openingTime,
      closingTime: closingTime ?? this.closingTime,
      timeZone: timeZone,
      openingHours: openingHours,
      rating: rating ?? this.rating,
      totalRatings: totalRatings ?? this.totalRatings,
      pricePerHour: pricePerHour ?? this.pricePerHour,
      currency: currency ?? this.currency,
      nameAr: nameAr,
      addressAr: addressAr,
      sportPrices: sportPrices,
      supportedSports: supportedSports ?? this.supportedSports,
      amenities: amenities ?? this.amenities,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Venue && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'Venue{id: $id, name: $name, city: $city}';
  }
}
