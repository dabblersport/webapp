import 'package:dabbler/core/utils/sport_keys.dart';

/// Configuration for sport-specific filters
/// Each sport has its own set of filters that are displayed in the filter drawer
class SportFiltersConfig {
  // ==================== FOOTBALL ====================

  static const List<String> footballGameTypes = [
    'All',
    'Futsal',
    '5-a-side',
    '7-a-side',
    '11-a-side',
    'Competitive',
    'Casual',
  ];

  static const List<String> footballSurfaceTypes = [
    'Grass',
    'Artificial Turf',
    'Indoor Court',
    'Concrete',
  ];

  // ==================== CRICKET ====================

  static const List<String> cricketGameTypes = [
    'All',
    'T20',
    'ODI',
    'Test Match',
    'Box Cricket',
  ];

  static const List<String> cricketBallTypes = [
    'Tennis Ball',
    'Leather Ball',
    'Season Ball',
    'Soft Ball',
  ];

  static const List<String> cricketOverFormats = [
    '6 Overs',
    '8 Overs',
    '10 Overs',
    '12 Overs',
    '20 Overs',
    '50 Overs',
  ];

  static const List<String> cricketPitchTypes = [
    'Turf',
    'Concrete',
    'Matting',
    'Astro Turf',
  ];

  // ==================== PADEL ====================

  static const List<String> padelGameTypes = [
    'All',
    'Singles',
    'Doubles',
    'Mixed Doubles',
  ];

  static const List<String> padelCourtTypes = ['Indoor', 'Outdoor', 'Covered'];

  static const List<String> padelSurfaceTypes = [
    'Artificial Grass',
    'Cement',
    'Porcelain',
  ];

  // ==================== KAN-1081 SPORTS ====================

  /// Game types of the sports activated by KAN-1081, by `sports.sport_key`.
  static const Map<String, List<String>> extraGameTypes = {
    'badminton': ['All', 'Singles', 'Doubles', 'Mixed Doubles'],
    'basketball': ['All', '3x3', '5x5', 'Half Court', 'Casual'],
    'road_cycling': ['All', 'Social Ride', 'Training Ride', 'Group Ride'],
    'running': ['All', '5K', '10K', 'Long Run', 'Intervals', 'Trail'],
    'swimming': ['All', 'Pool Training', 'Lane Session', 'Open Water'],
    'tennis': ['All', 'Singles', 'Doubles', 'Mixed Doubles'],
    'volleyball': ['All', 'Indoor 6v6', 'Beach 2v2', 'Beach 4v4'],
    'gym_training': ['All', 'Strength', 'HIIT', 'Circuit', 'Mobility'],
  };

  // ==================== HELPER METHODS ====================

  /// Get all game types for a specific sport
  static List<String> getGameTypesForSport(String sport) {
    switch (canonicalSportKey(sport)) {
      case 'football':
        return footballGameTypes;
      case 'cricket':
        return cricketGameTypes;
      case 'padel':
        return padelGameTypes;
      default:
        return extraGameTypes[canonicalSportKey(sport)] ?? const ['All'];
    }
  }

  /// Check if a sport has specific filters
  static bool hasSportSpecificFilters(String sport) {
    final key = canonicalSportKey(sport);
    return const ['football', 'cricket', 'padel'].contains(key) ||
        extraGameTypes.containsKey(key);
  }

  /// Get filter display name
  static String getFilterDisplayName(String filterKey) {
    switch (filterKey) {
      case 'gameType':
        return 'Game Type';
      case 'ballType':
        return 'Ball Type';
      case 'overFormat':
        return 'Over Format';
      case 'pitchType':
        return 'Pitch Type';
      case 'surfaceType':
        return 'Surface Type';
      case 'courtType':
        return 'Court Type';
      default:
        return filterKey;
    }
  }
}
