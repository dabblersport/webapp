import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

/// The followed-sports block of the Profiles design: a muted label over
/// static, unselectable sport tags. A followed sport feeds news and results
/// only, so there is no picker and no per-sport scope. The Socialiser frame
/// and the Contributor frames (KAN-1101) differ in the label, [note].
class OwnProfileFollowedSports extends StatelessWidget {
  const OwnProfileFollowedSports({super.key, required this.sports, this.note});

  final List<Sport> sports;

  /// The label; defaults to the Socialiser frame's.
  final String? note;

  /// The sports a Contributor only follows: [interests] without the ones in
  /// [playedIds], in the catalogue's names.
  static List<Sport> onlyFollowed(
    Iterable<Sport> interests,
    Iterable<String> playedIds,
  ) {
    final Set<String> played = playedIds.toSet();
    return <Sport>[
      for (final Sport s in interests)
        if (!played.contains(s.id)) s,
    ];
  }

  @override
  Widget build(BuildContext context) {
    if (sports.isEmpty) return const SizedBox.shrink();
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: DabblerSpacing.space6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          DabblerText(
            note ?? l10n.profile_sports_followed_note,
            style: DabblerType.footnote,
            weight: DabblerTextWeight.semibold,
            tone: DabblerTextTone.tertiary,
          ),
          const DabblerGap.v(DabblerSpacing.space3),
          Wrap(
            spacing: DabblerSpacing.space2,
            runSpacing: DabblerSpacing.space2,
            children: <Widget>[
              for (final Sport s in sports)
                DabblerChip(
                  label: s.localizedName(context),
                  compact: true,
                  tight: true,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
