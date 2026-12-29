import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/sports/presentation/widgets/sport_artwork.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

/// The sport chips under a history's dashboard (KAN-1119): the sport's artwork
/// and name. At most one is active, in the page's brand; tapping it again goes
/// back to every sport.
class HistorySportChips extends StatelessWidget {
  const HistorySportChips({
    super.key,
    required this.sports,
    required this.selected,
    required this.onSelect,
  });

  final List<Sport> sports;

  /// The active sport's id; null for every sport.
  final String? selected;
  final ValueChanged<String?> onSelect;

  /// How far a chip's touch target reaches over and under its pill.
  static const double overhang =
      (DabblerSizing.touchTargetMin - DabblerChip.smallHeight) / 2;

  @override
  Widget build(BuildContext context) => DabblerChipRail(
    size: DabblerChipSize.small,
    padding: const EdgeInsetsDirectional.symmetric(
      horizontal: DabblerSpacing.space6,
    ),
    items: <DabblerChipRailItem>[
      for (final s in sports)
        DabblerChipRailItem(
          label: s.localizedName(context),
          selected: s.id == selected,
          leadingIcon: SportArtwork(
            sportKey: s.sportKey ?? s.nameEn,
            size: DabblerSizing.iconSm,
          ),
          onTap: () => onSelect(s.id == selected ? null : s.id),
        ),
    ],
  );
}
