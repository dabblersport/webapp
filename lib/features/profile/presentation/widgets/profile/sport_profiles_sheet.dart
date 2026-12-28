import 'package:dabbler/core/utils/sport_keys.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/profile/presentation/providers/sport_levels_provider.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/own_profile_sport_picker.dart';
import 'package:dabbler/features/sports/presentation/widgets/sport_artwork.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/transitions/app_sheet_route.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The Sport profiles box's sheet (`Profiles.dc.html`, `Sport profiles sheet`
/// frames, KAN-1119): one row per sport with its level and tier. A row closes
/// the sheet and opens that sport's profile through [onOpen].
Future<void> showSportProfilesSheet(
  BuildContext context, {
  required String userId,
  required String profileId,
  required List<Sport> sports,
  required ValueChanged<Sport> onOpen,
}) => showAppSheet<void>(
  context: context,
  title: AppLocalizations.of(context).profile_stat_sport_profiles,
  detent: DabblerSheetDetent.content,
  showCloseButton: false,
  builder: (BuildContext sheet) => SportProfilesSheet(
    userId: userId,
    profileId: profileId,
    sports: sports,
    onOpen: (Sport s) {
      Navigator.of(sheet).pop();
      onOpen(s);
    },
  ),
);

class SportProfilesSheet extends ConsumerWidget {
  const SportProfilesSheet({
    super.key,
    required this.userId,
    required this.profileId,
    required this.sports,
    required this.onOpen,
  });

  final String userId;
  final String profileId;
  final List<Sport> sports;
  final ValueChanged<Sport> onOpen;

  static ValueKey<String> rowKey(String sportId) =>
      ValueKey<String>('sport-profile-$sportId');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    // Until it is read, or if it fails, the sports are listed without levels.
    final Map<String, SportLevel> levels =
        ref
            .watch(sportLevelsProvider((userId: userId, profileId: profileId)))
            .valueOrNull ??
        const <String, SportLevel>{};

    String? sub(String key) {
      final SportLevel? l = levels[canonicalSportKey(key)];
      final String text = <String>[
        // 0 means the level has not been worked out yet (KAN-1081).
        if (l != null && l.level > 0)
          l10n.profile_sport_level(l.level.toStringAsFixed(1)),
        if (l?.tier case final String t when t.isNotEmpty)
          l10n.profile_sport_tier(t.toLowerCase(), _spelled(t)),
      ].join(' · ');
      return text.isEmpty ? null : text;
    }

    return DabblerSheetBody(
      spacing: DabblerSpacing.space2,
      children: <Widget>[
        for (final Sport s in sports)
          DabblerProfileRow(
            key: rowKey(s.id),
            tone: DabblerProfileRowTone.page,
            picture: SportArtwork(
              sportKey: OwnProfileSportPicker.sportKeyOf(s),
              size: DabblerProfileRow.pictureSize,
            ),
            title: s.localizedName(context),
            subtitle: sub(OwnProfileSportPicker.sportKeyOf(s)),
            chevron: true,
            onTap: () => onOpen(s),
          ),
      ],
    );
  }

  /// `all_star` as `All star`.
  static String _spelled(String key) {
    final String t = key.replaceAll('_', ' ').toLowerCase();
    return t[0].toUpperCase() + t.substring(1);
  }
}
