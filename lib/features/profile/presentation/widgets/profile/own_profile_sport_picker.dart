import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/auth_onboarding/presentation/widgets/onboarding_step_frame.dart'
    show OnboardingSportGlyph;
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

/// The Profiles design's sport picker: a section label ("My sports") with the
/// Manage link and a rail of sport chips, each drawn in its sport's accent;
/// the selected sport scopes the bento.
class OwnProfileSportPicker extends StatelessWidget {
  const OwnProfileSportPicker({
    super.key,
    required this.sports,
    required this.selectedId,
    required this.primaryId,
    required this.onSelect,
    this.onManage,
    this.title,
    this.titleOnly = false,
  });

  final List<Sport> sports;

  /// The selected sport id; null is "all sports".
  final String? selectedId;
  final String? primaryId;
  final ValueChanged<String?> onSelect;

  /// The Manage link; null hides it (another user's profile).
  final VoidCallback? onManage;

  /// The `contributorNew` frame: the title alone, no chips and no link.
  final bool titleOnly;

  /// The section label; defaults to "My sports".
  final String? title;

  /// The kebab-case key the DS accent table reads.
  static String sportKeyOf(Sport s) =>
      s.sportKey ?? s.nameEn.toLowerCase().replaceAll(' ', '_');

  /// The frame's glyphs (`Profiles.dc.html` CONTRIB_SPORTS, SPORTS); a sport
  /// it does not draw keeps the app's own.
  static const Map<String, String> _frameGlyphs = <String, String>{
    'padel': 'game',
    'football': 'activity',
    'basketball': 'cup',
    'tennis': 'ticket-2',
  };

  static Widget _glyph({
    required Sport sport,
    required bool selected,
    required double size,
    required Color color,
  }) {
    final String? icon = _frameGlyphs[sportKeyOf(sport).toLowerCase()];
    return icon == null
        ? OnboardingSportGlyph(
            sport: sport,
            selected: selected,
            size: size,
            color: color,
          )
        : DabblerIcon(
            icon,
            weight: selected
                ? DabblerIconWeight.bold
                : DabblerIconWeight.linear,
            size: size,
            color: color,
          );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final DabblerColors colors = DabblerColors.of(context);
    final TextDirection direction = Directionality.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: DabblerSpacing.space6,
          ),
          child: DabblerSection(
            title: title ?? l10n.profile_section_my_sports,
            style: DabblerSectionStyle.note,
            action: onManage == null || titleOnly
                ? null
                : DabblerTextLink(
                    label: l10n.profile_btn_manage,
                    underline: false,
                    alignment: AlignmentDirectional.centerEnd,
                    style: DabblerType.footnote
                        .resolveForDirection(direction)
                        .copyWith(fontWeight: DabblerType.semibold),
                    onPressed: onManage,
                  ),
          ),
        ),
        // The frame keeps the gap before its empty rail.
        const DabblerGap.v(DabblerSpacing.space3),
        if (titleOnly)
          const SizedBox.shrink()
        else if (sports.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: DabblerSpacing.space6,
            ),
            child: DabblerText(
              l10n.profile_empty_no_sports,
              style: DabblerType.footnote,
              tone: DabblerTextTone.secondary,
            ),
          )
        else
          DabblerChipRail(
            size: DabblerChipSize.large,
            hairlineOutside: true,
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: DabblerSpacing.space6,
            ),
            items: <DabblerChipRailItem>[
              DabblerChipRailItem(
                label: l10n.profile_sport_picker_all,
                selected: selectedId == null,
                onTap: () => onSelect(null),
                leadingIcon: DabblerIcon(
                  'activity',
                  weight: selectedId == null
                      ? DabblerIconWeight.bold
                      : DabblerIconWeight.linear,
                  size: DabblerSizing.iconSm,
                ),
              ),
              for (final Sport s in sports)
                DabblerChipRailItem(
                  label: s.localizedName(context),
                  selected: selectedId == s.id,
                  accent: DabblerSportAccent.of(sportKeyOf(s)),
                  dot: s.id == primaryId,
                  onTap: () => onSelect(s.id),
                  leadingIcon: _glyph(
                    sport: s,
                    selected: selectedId == s.id,
                    size: DabblerSizing.iconSm,
                    color: selectedId == s.id
                        ? colors.onBrand
                        : colors.textSecondary,
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
