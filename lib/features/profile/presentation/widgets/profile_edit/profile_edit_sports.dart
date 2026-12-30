import 'package:dabbler/data/models/profile/sports_profile.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

import 'profile_edit_models.dart';

/// "Interests": one row per sport category, each opening that category's
/// sheet. No design frame (PLAN §2c): DS section + input rows.
class ProfileEditInterestsSection extends StatelessWidget {
  const ProfileEditInterestsSection({
    super.key,
    required this.sportsByCategory,
    required this.selectedIds,
    required this.onOpenCategory,
  });

  final Map<String, List<Sport>> sportsByCategory;
  final Set<String> selectedIds;
  final void Function(String category, List<Sport> sports) onOpenCategory;

  @override
  Widget build(BuildContext context) {
    final colors = DabblerColors.of(context);
    return DabblerSection(
      title: AppLocalizations.of(context).profile_edit_interests,
      subtitle: AppLocalizations.of(context).profile_edit_interests_sub,
      action: DabblerText(
        AppLocalizations.of(context).profile_edit_selected(selectedIds.length),
        style: DabblerType.footnote,
        tone: DabblerTextTone.secondary,
      ),
      children: [
        for (final entry in sportsByCategory.entries)
          _categoryRow(context, colors, entry.key, entry.value),
      ],
    );
  }

  Widget _categoryRow(
    BuildContext context,
    DabblerColors colors,
    String category,
    List<Sport> sports,
  ) {
    final selectedCount = sports
        .where((sport) => selectedIds.contains(sport.id))
        .length;
    return DabblerInputRow(
      title: ProfileEditSports.categoryTitle(context, category),
      subtitle: AppLocalizations.of(
        context,
      ).profile_edit_selected_of(selectedCount, sports.length),
      leading: DabblerIcon(
        selectedCount > 0 ? 'tick-circle' : 'heart',
        size: DabblerSizing.iconMd,
        color: selectedCount > 0 ? colors.brandPrimary : colors.textSecondary,
      ),
      trailing: const DabblerChevron(),
      onTap: () => onOpenCategory(category, sports),
    );
  }
}

/// The body of a category's sheet: tap a sport to add it to, or remove it
/// from, the interests. The screen owns the selection; this rebuilds itself
/// after each toggle so the sheet reflects it.
class ProfileEditCategorySportsSheet extends StatefulWidget {
  const ProfileEditCategorySportsSheet({
    super.key,
    required this.sports,
    required this.isSelected,
    required this.isPrimary,
    required this.isPreferred,
    required this.onToggle,
  });

  final List<Sport> sports;
  final bool Function(Sport sport) isSelected;
  final bool Function(Sport sport) isPrimary;
  final bool Function(Sport sport) isPreferred;
  final void Function(Sport sport, bool selected) onToggle;

  @override
  State<ProfileEditCategorySportsSheet> createState() =>
      _ProfileEditCategorySportsSheetState();
}

class _ProfileEditCategorySportsSheetState
    extends State<ProfileEditCategorySportsSheet> {
  @override
  Widget build(BuildContext context) {
    final colors = DabblerColors.of(context);
    final selectedCount = widget.sports.where(widget.isSelected).length;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DabblerText(
          AppLocalizations.of(
            context,
          ).profile_edit_selected_of(selectedCount, widget.sports.length),
          style: DabblerType.subheadline,
          tone: DabblerTextTone.secondary,
        ),
        const DabblerGap.v(DabblerSpacing.space2),
        DabblerText(
          AppLocalizations.of(context).profile_edit_category_sub,
          style: DabblerType.footnote,
          tone: DabblerTextTone.secondary,
        ),
        const DabblerGap.v(DabblerSpacing.space5),
        for (final sport in widget.sports) ...[
          _sportRow(context, colors, sport),
          const DabblerGap.v(DabblerSpacing.space2),
        ],
      ],
    );
  }

  Widget _sportRow(BuildContext context, DabblerColors colors, Sport sport) {
    final selected = widget.isSelected(sport);
    final tag = widget.isPrimary(sport)
        ? AppLocalizations.of(context).profile_edit_primary_tag
        : (widget.isPreferred(sport)
              ? AppLocalizations.of(context).profile_edit_preferred_tag
              : null);
    final row = DabblerInputRow(
      title: ProfileEditSports.label(context, sport),
      subtitle: tag,
      trailing: DabblerIcon(
        selected ? 'tick-circle' : 'add-circle',
        size: DabblerSizing.iconMd,
        color: selected ? colors.brandPrimary : colors.textSecondary,
      ),
      semanticLabel: ProfileEditSports.label(context, sport),
      onTap: () {
        widget.onToggle(sport, !selected);
        setState(() {});
      },
    );
    return selected ? DabblerSurface.selected(child: row) : row;
  }
}

/// "Skill Levels": one select per sport in the interests.
class ProfileEditSkillLevels extends StatelessWidget {
  const ProfileEditSkillLevels({
    super.key,
    required this.entries,
    required this.labelOf,
    required this.onChanged,
  });

  /// Sport key to its current level, in display order.
  final Map<String, SkillLevel> entries;
  final String Function(String sportKey) labelOf;
  final void Function(String sportKey, SkillLevel level) onChanged;

  static const double _selectWidth = 168;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const SizedBox.shrink();
    final options = <DabblerSelectOption<SkillLevel>>[
      for (final level in SkillLevel.values)
        DabblerSelectOption<SkillLevel>(
          value: level,
          label: ProfileEditSports.skillLevelName(context, level),
        ),
    ];
    return DabblerSection(
      title: AppLocalizations.of(context).profile_edit_skill_levels,
      subtitle: AppLocalizations.of(context).profile_edit_skill_levels_sub,
      children: [
        for (final entry in entries.entries)
          Row(
            children: [
              Expanded(
                child: DabblerText(labelOf(entry.key), style: DabblerType.body),
              ),
              const DabblerGap.h(DabblerSpacing.space4),
              SizedBox(
                width: _selectWidth,
                child: DabblerSelect<SkillLevel>(
                  value: entry.value,
                  options: options,
                  onChanged: (level) => onChanged(entry.key, level),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
