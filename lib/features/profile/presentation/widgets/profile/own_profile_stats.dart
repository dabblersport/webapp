import 'package:dabbler/features/games/presentation/controllers/game_counts.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// The counts when the source answered, null while loading or when it failed.
GameCounts? ownProfileCountsData(AsyncValue<GameCounts>? counts) =>
    switch (counts) {
      AsyncData<GameCounts>(:final value) => value,
      _ => null,
    };

/// True only for a real answer of zero played, organised and upcoming.
bool ownProfileIsNewContributor(AsyncValue<GameCounts>? counts) {
  final GameCounts? c = ownProfileCountsData(counts);
  return c != null && c.played == 0 && c.organised == 0 && c.upcoming == 0;
}

/// The Profiles design's bento: a hero tile in the chosen sport's accent and
/// small tiles in a six-column [DabblerStatGrid] (rated, minutes, sports
/// played, primary sports). The show-up rate is its own section
/// (ShowUpRateSection, KAN-1001). Only figures the app holds are drawn; the
/// same composition serves the own profile and another user's. A Contributor's
/// own figures are `OwnContributorBento`'s.
class OwnProfileStats extends StatelessWidget {
  const OwnProfileStats({
    super.key,
    required this.posts,
    required this.sportsCount,
    this.sportsLoading = false,
    this.gamesPlayed,
    this.postsFailed = false,
    this.rating,
    this.minutesPlayed,
    this.primarySports,
    this.heroLabel,
    this.heroSub,
    this.onOpenSport,
    this.accent = DabblerSportAccent.all,
    this.heroTone = DabblerStatTileTone.brand,
    this.sportsLabel,
    this.sportsTone = DabblerStatTileTone.card,
    this.scoped = false,
  });

  /// KAN-1077 D8: null while the posts count loads (a dash, never `0`).
  final int? posts;
  final int sportsCount;

  /// KAN-1064: the active cards have not arrived yet. The sports count and
  /// the card-derived hero value show a placeholder dash instead of `0`.
  final bool sportsLoading;

  /// Total games across the shown sport profiles; null when the persona has
  /// no sport profiles (the hero then shows posts).
  final int? gamesPlayed;

  /// The posts fetch failed: the hero shows a dash, never a zero.
  final bool postsFailed;

  /// The mean player rating over the shown sport profiles; null or zero draws
  /// no tile.
  final double? rating;

  /// Total minutes played (the frame's ink tile); null or zero draws no tile.
  final int? minutesPlayed;

  /// How many sports are marked primary; null draws no tile.
  final int? primarySports;

  /// The hero caption; defaults to "Games played".
  final String? heroLabel;
  final String? heroSub;

  /// Makes the hero a link into the selected sport's profile.
  final VoidCallback? onOpenSport;

  /// The hero's sport colour (the "All sports" accent when none is chosen).
  final DabblerSportAccent accent;

  /// The hero's fill: the brand (re-tinted by [accent]) for a player,
  /// organiser or socialiser, amber for a host.
  final DabblerStatTileTone heroTone;

  /// The sports tile's caption; defaults to "Sports played".
  final String? sportsLabel;

  /// The sports tile's fill.
  final DabblerStatTileTone sportsTone;

  /// A sport is chosen: the bento narrows to that sport's own figures.
  final bool scoped;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final int? games = gamesPlayed;
    final double? stars = rating;
    final int? minutes = minutesPlayed;
    final int? primary = primarySports;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: DabblerSpacing.space6),
      child: DabblerStatGrid(
        children: <DabblerStatTile>[
          DabblerStatTile(
            size: DabblerStatTileSize.hero,
            tone: heroTone,
            accent: accent,
            value: sportsLoading
                ? '\u2014'
                : games == null && (postsFailed || posts == null)
                ? '\u2014'
                : '${games ?? posts}',
            label: games != null
                ? (heroLabel ?? l10n.user_profile_stat_games)
                : l10n.profile_tab_posts,
            sub: sportsLoading ? null : heroSub,
            fitValue: true,
            link: onOpenSport != null,
            onTap: onOpenSport,
            trailing: onOpenSport != null ? const DabblerChevron() : null,
          ),
          if (stars != null && stars > 0)
            DabblerStatTile(
              value: stars.toStringAsFixed(1),
              label: l10n.profile_stat_rated,
              tone: DabblerStatTileTone.amber,
              fitValue: true,
            ),
          if (!scoped && minutes != null && minutes > 0)
            DabblerStatTile(
              value: NumberFormat.decimalPattern(
                Localizations.localeOf(context).toString(),
              ).format(minutes),
              label: l10n.profile_stat_minutes_played,
              tone: DabblerStatTileTone.ink,
              fitValue: true,
            ),
          if (!scoped)
            DabblerStatTile(
              value: sportsLoading ? '\u2014' : '$sportsCount',
              label: sportsLabel ?? l10n.user_profile_stat_sports,
              tone: sportsTone,
              fitValue: true,
            ),
          if (!scoped && primary != null && primary > 0)
            DabblerStatTile(
              value: '$primary',
              label: l10n.profile_stat_primary_sports,
              tone: DabblerStatTileTone.accent,
              fitValue: true,
            ),
        ],
      ),
    );
  }
}
