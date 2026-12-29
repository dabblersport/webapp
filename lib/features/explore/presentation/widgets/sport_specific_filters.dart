import 'package:dabbler/core/config/sport_filters_config.dart';
import 'package:dabbler/core/utils/sport_keys.dart';
import 'package:dabbler/features/explore/presentation/widgets/explore_filter_labels.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

/// Base widget for sport-specific filters
abstract class SportSpecificFilters extends StatelessWidget {
  final Map<String, dynamic> selectedFilters;
  final Function(String key, dynamic value) onFilterChanged;

  const SportSpecificFilters({
    super.key,
    required this.selectedFilters,
    required this.onFilterChanged,
  });

  Widget buildSectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: DabblerSpacing.space4),
      child: DabblerText(title, style: DabblerType.headline),
    );
  }

  Widget buildChipGroup(
    BuildContext context,
    List<String> options,
    String filterKey,
  ) {
    final selectedValue = selectedFilters[filterKey];

    return Wrap(
      spacing: DabblerSpacing.space3,
      runSpacing: DabblerSpacing.space3,
      children: options.map((option) {
        final isSelected =
            selectedValue == option ||
            (selectedValue == null && option == 'All');

        return DabblerChip(
          label: exploreFilterOptionLabel(AppLocalizations.of(context), option),
          selected: isSelected,
          onTap: () {
            // A chip is only ever selected here, never toggled off.
            if (!isSelected) {
              onFilterChanged(filterKey, option == 'All' ? null : option);
            }
          },
        );
      }).toList(),
    );
  }
}

/// Football-specific filters
class FootballFilters extends SportSpecificFilters {
  const FootballFilters({
    super.key,
    required super.selectedFilters,
    required super.onFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildSectionTitle(
          context,
          AppLocalizations.of(context).explore_filter_game_type,
        ),
        buildChipGroup(
          context,
          SportFiltersConfig.footballGameTypes,
          'gameType',
        ),
        const DabblerGap.v(DabblerSpacing.space7),
        buildSectionTitle(
          context,
          AppLocalizations.of(context).explore_filter_surface_type,
        ),
        buildChipGroup(
          context,
          SportFiltersConfig.footballSurfaceTypes,
          'surfaceType',
        ),
      ],
    );
  }
}

/// Cricket-specific filters
class CricketFilters extends SportSpecificFilters {
  const CricketFilters({
    super.key,
    required super.selectedFilters,
    required super.onFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildSectionTitle(
          context,
          AppLocalizations.of(context).explore_filter_match_format,
        ),
        buildChipGroup(
          context,
          SportFiltersConfig.cricketGameTypes,
          'gameType',
        ),
        const DabblerGap.v(DabblerSpacing.space7),
        buildSectionTitle(
          context,
          AppLocalizations.of(context).explore_filter_ball_type,
        ),
        buildChipGroup(
          context,
          SportFiltersConfig.cricketBallTypes,
          'ballType',
        ),
        const DabblerGap.v(DabblerSpacing.space7),
        buildSectionTitle(
          context,
          AppLocalizations.of(context).explore_filter_over_format,
        ),
        buildChipGroup(
          context,
          SportFiltersConfig.cricketOverFormats,
          'overFormat',
        ),
        const DabblerGap.v(DabblerSpacing.space7),
        buildSectionTitle(
          context,
          AppLocalizations.of(context).explore_filter_pitch_type,
        ),
        buildChipGroup(
          context,
          SportFiltersConfig.cricketPitchTypes,
          'pitchType',
        ),
      ],
    );
  }
}

/// Padel-specific filters
class PadelFilters extends SportSpecificFilters {
  const PadelFilters({
    super.key,
    required super.selectedFilters,
    required super.onFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildSectionTitle(
          context,
          AppLocalizations.of(context).explore_filter_game_type,
        ),
        buildChipGroup(context, SportFiltersConfig.padelGameTypes, 'gameType'),
        const DabblerGap.v(DabblerSpacing.space7),
        buildSectionTitle(
          context,
          AppLocalizations.of(context).explore_filter_court_type,
        ),
        buildChipGroup(
          context,
          SportFiltersConfig.padelCourtTypes,
          'courtType',
        ),
        const DabblerGap.v(DabblerSpacing.space7),
        buildSectionTitle(
          context,
          AppLocalizations.of(context).explore_filter_surface_type,
        ),
        buildChipGroup(
          context,
          SportFiltersConfig.padelSurfaceTypes,
          'surfaceType',
        ),
      ],
    );
  }
}

/// KAN-1081: the game-type filter of a sport with no further filters.
class GameTypeFilters extends SportSpecificFilters {
  const GameTypeFilters({
    super.key,
    required this.gameTypes,
    required super.selectedFilters,
    required super.onFilterChanged,
  });

  final List<String> gameTypes;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildSectionTitle(
          context,
          AppLocalizations.of(context).explore_filter_game_type,
        ),
        buildChipGroup(context, gameTypes, 'gameType'),
      ],
    );
  }
}

/// Factory to get the appropriate sport-specific filter widget
class SportSpecificFiltersFactory {
  static Widget? create({
    required String sport,
    required Map<String, dynamic> selectedFilters,
    required Function(String key, dynamic value) onFilterChanged,
  }) {
    switch (canonicalSportKey(sport)) {
      case 'football':
        return FootballFilters(
          selectedFilters: selectedFilters,
          onFilterChanged: onFilterChanged,
        );
      case 'cricket':
        return CricketFilters(
          selectedFilters: selectedFilters,
          onFilterChanged: onFilterChanged,
        );
      case 'padel':
        return PadelFilters(
          selectedFilters: selectedFilters,
          onFilterChanged: onFilterChanged,
        );
      default:
        final types =
            SportFiltersConfig.extraGameTypes[canonicalSportKey(sport)];
        return types == null
            ? null
            : GameTypeFilters(
                gameTypes: types,
                selectedFilters: selectedFilters,
                onFilterChanged: onFilterChanged,
              );
    }
  }
}
