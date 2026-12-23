// KAN-1090: the Play tab's one filter sheet and its applied-filters rail.
// Distance, date, city and sort apply to games and meetups; skill narrows
// games only, indoor/outdoor narrows meetups only (KAN-1092: the group order
// of the `Play · filters` frame).

import 'package:dabbler/features/explore/presentation/widgets/listing_parts.dart';
import 'package:dabbler/features/games/presentation/providers/nearby_games_provider.dart';
import 'package:dabbler/features/location/presentation/widgets/nearby_filter_chips.dart';
import 'package:dabbler/features/location/presentation/active_location_label.dart';
import 'package:dabbler/features/location/presentation/set_location_when_denied.dart';
import 'package:dabbler/features/location/presentation/widgets/home_location_picker_sheet.dart';
import 'package:dabbler/features/location/providers/active_location_provider.dart';
import 'package:dabbler/features/location/presentation/city_name.dart';
import 'package:dabbler/features/location/providers/listing_city.dart';
import 'package:dabbler/features/play/presentation/providers/play_filters.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

String playDateLabel(AppLocalizations l, GamesDateFilter f) => switch (f) {
  GamesDateFilter.any => l.listing_date_any,
  GamesDateFilter.today => l.listing_today,
  GamesDateFilter.tomorrow => l.listing_tomorrow,
  GamesDateFilter.thisWeek => l.listing_this_week,
  GamesDateFilter.thisWeekend => l.listing_this_weekend,
};

String playSortLabel(AppLocalizations l, PlaySort s) => switch (s) {
  PlaySort.soonest => l.listing_sort_soonest,
  PlaySort.nearest => l.listing_sort_nearest,
  PlaySort.lowestPrice => l.play_sort_lowest_price,
};

/// The rail chips, one per applied filter.
List<DabblerFilterRailItem> playActiveFilters(
  BuildContext context,
  WidgetRef ref,
) {
  final l = AppLocalizations.of(context);
  final date = ref.watch(playDateProvider);
  final skill = ref.watch(playSkillProvider);
  final indoor = ref.watch(playIndoorProvider);
  final sort = ref.watch(playSortProvider);
  return <DabblerFilterRailItem>[
    if (ref.watch(playNearbyProvider))
      DabblerFilterRailItem(
        label: nearbyRadiusLabel(l, ref.watch(playRadiusProvider)),
        removeSemanticLabel: l.play_remove_filter(
          nearbyRadiusLabel(l, ref.watch(playRadiusProvider)),
        ),
        onRemove: () => ref.read(playNearbyProvider.notifier).state = false,
      ),
    if (date != GamesDateFilter.any)
      DabblerFilterRailItem(
        label: playDateLabel(l, date),
        removeSemanticLabel: l.play_remove_filter(playDateLabel(l, date)),
        onRemove: () =>
            ref.read(playDateProvider.notifier).state = GamesDateFilter.any,
      ),
    if (skill != GamesSkillFilter.any)
      DabblerFilterRailItem(
        label: gamesSkillTierLabel(l, skill),
        removeSemanticLabel: l.play_remove_filter(
          gamesSkillTierLabel(l, skill),
        ),
        onRemove: () =>
            ref.read(playSkillProvider.notifier).state = GamesSkillFilter.any,
      ),
    if (indoor != null)
      DabblerFilterRailItem(
        label: indoor ? l.listing_indoor : l.listing_outdoor,
        removeSemanticLabel: l.play_remove_filter(
          indoor ? l.listing_indoor : l.listing_outdoor,
        ),
        onRemove: () => ref.read(playIndoorProvider.notifier).state = null,
      ),
    if (sort != null)
      DabblerFilterRailItem(
        label: playSortLabel(l, sort),
        removeSemanticLabel: l.play_remove_filter(playSortLabel(l, sort)),
        onRemove: () => ref.read(playSortProvider.notifier).state = null,
      ),
  ];
}

Future<void> showPlayFilterSheet(BuildContext context, WidgetRef ref) =>
    showListingFilterSheet(
      context,
      onReset: () => resetPlayFilters(ref),
      builder: (_) => PlayFilterBody(
        onChangeCity: () {
          if (!context.mounted) return;
          final denied = activeLocationNeedsManualChange(
            ref.read(activeLocationProvider).valueOrNull,
          );
          if (denied) {
            showSetLocationDrawer(context);
          } else {
            HomeLocationPickerSheet.show(context);
          }
        },
      ),
      footerBuilder: (ctx) => DabblerButton(
        label: AppLocalizations.of(ctx).play_show_results,
        fullWidth: true,
        onPressed: () => Navigator.of(ctx).pop(),
      ),
    );

class PlayFilterBody extends ConsumerWidget {
  const PlayFilterBody({super.key, this.onChangeCity});

  /// Opens the location picker once the sheet has closed.
  final VoidCallback? onChangeCity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final date = ref.watch(playDateProvider);
    final skill = ref.watch(playSkillProvider);
    final indoor = ref.watch(playIndoorProvider);
    final sort = ref.watch(playSortProvider);
    final canUseDistance = ref.watch(distanceControlsEnabledProvider);
    // The city is the device's listing city (KAN-588), so it changes through
    // the location picker, never as a free filter value.
    final city = ref.watch(listingCityProvider);
    void changeCity() {
      Navigator.of(context).pop();
      onChangeCity?.call();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: DabblerSpacing.space6,
      children: <Widget>[
        DabblerFilterGroup(
          label: l.listing_group_distance,
          children: nearbyDistanceChips(
            context,
            ref,
            playNearbyProvider,
            radiusProvider: playRadiusProvider,
          ),
        ),
        DabblerFilterGroup(
          label: l.listing_group_date,
          children: <Widget>[
            for (final f in GamesDateFilter.values)
              if (f != GamesDateFilter.any)
                DabblerChip(
                  label: playDateLabel(l, f),
                  selected: f == date,
                  onTap: () => ref.read(playDateProvider.notifier).state =
                      f == date ? GamesDateFilter.any : f,
                ),
          ],
        ),
        DabblerFilterGroup(
          label: l.play_group_city,
          children: <Widget>[
            if (city != null)
              DabblerChip(
                label: localizedCityName(l, city.name),
                selected: true,
                onTap: changeCity,
              ),
            DabblerChip(label: l.play_city_change, onTap: changeCity),
          ],
        ),
        DabblerFilterGroup(
          label: l.listing_group_sort,
          children: <Widget>[
            for (final s in PlaySort.values)
              DabblerChip(
                label: playSortLabel(l, s),
                selected: s == (sort ?? PlaySort.soonest),
                onTap: s == PlaySort.nearest && !canUseDistance
                    ? null
                    : () => ref.read(playSortProvider.notifier).state =
                          s == PlaySort.soonest ? null : s,
              ),
          ],
        ),
        DabblerFilterGroup(
          label: l.play_group_skill_games,
          children: <Widget>[
            for (final f in GamesSkillFilter.values)
              if (f != GamesSkillFilter.any)
                DabblerChip(
                  label: gamesSkillTierLabel(l, f),
                  selected: f == skill,
                  onTap: () => ref.read(playSkillProvider.notifier).state =
                      f == skill ? GamesSkillFilter.any : f,
                ),
          ],
        ),
        DabblerFilterGroup(
          label: l.play_group_setting_meetups,
          children: <Widget>[
            for (final v in const <bool>[true, false])
              DabblerChip(
                label: v ? l.listing_indoor : l.listing_outdoor,
                selected: indoor == v,
                onTap: () => ref.read(playIndoorProvider.notifier).state =
                    indoor == v ? null : v,
              ),
          ],
        ),
      ],
    );
  }
}
