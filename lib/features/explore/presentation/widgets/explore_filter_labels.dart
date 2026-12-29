import 'package:dabbler/l10n/app_localizations.dart';

/// KAN-1081 QA D2: the Explore filter sheet's option and amenity labels.
/// The stored filter value stays English; only the label is localized. An
/// option without a key (`T20`, `5K`, `3x3`) is shown as it is.
String exploreFilterOptionLabel(AppLocalizations l, String option) {
  final overs = RegExp(r'^(\d+) Overs$').firstMatch(option);
  if (overs != null) return l.explore_filter_overs(int.parse(overs[1]!));
  return switch (option) {
    'All' => l.explore_sport_all,
    'Parking' => l.explore_amenity_parking,
    'Showers' => l.explore_amenity_showers,
    'Cafeteria' => l.explore_amenity_cafeteria,
    'Futsal' => l.explore_opt_futsal,
    'Competitive' => l.explore_opt_competitive,
    'Casual' => l.explore_opt_casual,
    'Grass' => l.explore_opt_grass,
    'Artificial Turf' => l.explore_opt_artificial_turf,
    'Indoor Court' => l.explore_opt_indoor_court,
    'Concrete' => l.explore_opt_concrete,
    'Test Match' => l.explore_opt_test_match,
    'Box Cricket' => l.explore_opt_box_cricket,
    'Tennis Ball' => l.explore_opt_tennis_ball,
    'Leather Ball' => l.explore_opt_leather_ball,
    'Season Ball' => l.explore_opt_season_ball,
    'Soft Ball' => l.explore_opt_soft_ball,
    'Turf' => l.explore_opt_turf,
    'Matting' => l.explore_opt_matting,
    'Astro Turf' => l.explore_opt_astro_turf,
    'Singles' => l.explore_opt_singles,
    'Doubles' => l.explore_opt_doubles,
    'Mixed Doubles' => l.explore_opt_mixed_doubles,
    'Indoor' => l.explore_opt_indoor,
    'Outdoor' => l.explore_opt_outdoor,
    'Covered' => l.explore_opt_covered,
    'Artificial Grass' => l.explore_opt_artificial_grass,
    'Cement' => l.explore_opt_cement,
    'Porcelain' => l.explore_opt_porcelain,
    'Half Court' => l.explore_opt_half_court,
    'Social Ride' => l.explore_opt_social_ride,
    'Training Ride' => l.explore_opt_training_ride,
    'Group Ride' => l.explore_opt_group_ride,
    'Long Run' => l.explore_opt_long_run,
    'Intervals' => l.explore_opt_intervals,
    'Trail' => l.explore_opt_trail,
    'Pool Training' => l.explore_opt_pool_training,
    'Lane Session' => l.explore_opt_lane_session,
    'Open Water' => l.explore_opt_open_water,
    'Indoor 6v6' => l.explore_opt_indoor_6v6,
    'Beach 2v2' => l.explore_opt_beach_2v2,
    'Beach 4v4' => l.explore_opt_beach_4v4,
    'Strength' => l.explore_opt_strength,
    'Circuit' => l.explore_opt_circuit,
    'Mobility' => l.explore_opt_mobility,
    _ => option,
  };
}
