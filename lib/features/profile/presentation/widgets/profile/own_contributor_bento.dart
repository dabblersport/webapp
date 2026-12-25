import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/profile/presentation/models/contributor_profile_data.dart';
import 'package:dabbler/features/profile/presentation/providers/contributor_profile_provider.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/own_profile_sport_picker.dart';
import 'package:dabbler/features/showup_rate/providers/showup_rate_providers.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The Contributor's own bento (KAN-1101, `Profiles.dc.html` `contributor` and
/// `contributorNew`): a hero counting games and meetups with Played over
/// Organised beside it, then the show-up rate and the sport profiles sharing
/// the second row.
///
/// The frame's third tile in that row, Minutes played, has no source
/// ([ContributorGaps.minutesPlayed]) and is omitted, never drawn as 0; the
/// two tiles left take half the row each, as the frames' own two-tile rows
/// do. A chosen sport narrows the hero, Played and Organised; the show-up
/// rate has no per-sport figure, so the second row is All sports only.
class OwnContributorBento extends ConsumerWidget {
  const OwnContributorBento({
    super.key,
    required this.userId,
    required this.profileId,
    required this.sportsCount,
    this.selected,
    this.onOpenSport,
    this.now,
  });

  final String userId;
  final String profileId;

  /// The owner's sport profiles; null while they load (a dash, never `0`).
  final int? sportsCount;

  /// The chosen sport, or null for All sports.
  final Sport? selected;

  /// Opens the chosen sport's profile; null leaves the hero inert.
  final VoidCallback? onOpenSport;

  /// The clock the figures are cut at; tests pin it.
  final DateTime? now;

  static const String _dash = '\u2014';

  /// Half the bento's row: the span of the frames' two-tile rows.
  static const int _halfRow = DabblerStatGrid.columns ~/ 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ContributorProfileArgs args = (userId: userId, profileId: profileId);
    final AsyncValue<ContributorProfileData> async = ref.watch(
      contributorProfileProvider(args),
    );
    final ContributorProfileData? data = async.valueOrNull;
    final Sport? sport = selected;
    final ContributorScope? scope = data?.scope(sportId: sport?.id, now: now);
    final DabblerSportAccent accent = DabblerSportAccent.of(
      sport == null ? null : OwnProfileSportPicker.sportKeyOf(sport),
    );
    // Either events source missing makes the hero's sum wrong, so a partial
    // read is a retry, not a smaller number.
    final bool failed =
        (async.hasError && !async.isLoading) ||
        (data != null && (data.games.isFailed || data.meetups.isFailed));
    if (failed) {
      return _grid(<DabblerStatTile>[
        DabblerStatTile(
          size: DabblerStatTileSize.hero,
          // No Played / Organised beside a failed hero: span the row.
          span: DabblerStatGrid.columns,
          tone: DabblerStatTileTone.brand,
          accent: accent,
          value: _dash,
          label: l10n.feed_retry,
          sub: l10n.listing_load_games_failed,
          fitValue: true,
          link: true,
          onTap: () => ref.invalidate(contributorProfileProvider(args)),
        ),
      ]);
    }
    final int? events = scope?.activity.length;
    final bool isNew = sport == null && events == 0;
    final int? rate = ref.watch(showUpRateProvider(userId)).valueOrNull?.rate;
    return _grid(<DabblerStatTile>[
      DabblerStatTile(
        size: DabblerStatTileSize.hero,
        tone: DabblerStatTileTone.brand,
        accent: accent,
        value: '${events ?? _dash}',
        label: sport == null
            ? l10n.profile_stat_games_meetups
            : l10n.profile_stat_sport_games_meetups(
                sport.localizedName(context),
              ),
        sub: isNew
            ? l10n.profile_stat_new_hero_sub
            : l10n.profile_stat_as_player_or_organiser,
        fitValue: true,
        link: onOpenSport != null,
        onTap: onOpenSport,
        trailing: onOpenSport != null ? const DabblerChevron() : null,
      ),
      DabblerStatTile(
        value: '${scope?.counts.played ?? _dash}',
        label: l10n.profile_stat_played,
        tone: DabblerStatTileTone.amber,
        fitValue: true,
      ),
      DabblerStatTile(
        value: '${scope?.counts.organised ?? _dash}',
        label: l10n.profile_stat_organised,
        tone: DabblerStatTileTone.brand,
        accent: DabblerSportAccent.mainRamp,
        fitValue: true,
      ),
      if (sport == null && !isNew) ...<DabblerStatTile>[
        DabblerStatTile(
          span: _halfRow,
          // Below the server's threshold there is no rate yet: a dash.
          value: rate == null ? _dash : l10n.showup_rate_percent(rate),
          label: l10n.showup_rate_title,
          tone: DabblerStatTileTone.info,
          fitValue: true,
        ),
        DabblerStatTile(
          span: _halfRow,
          value: '${sportsCount ?? _dash}',
          label: l10n.profile_stat_sport_profiles,
          tone: DabblerStatTileTone.accent,
          fitValue: true,
        ),
      ],
    ]);
  }

  Widget _grid(List<DabblerStatTile> tiles) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: DabblerSpacing.space6),
    child: DabblerStatGrid(children: tiles),
  );
}
