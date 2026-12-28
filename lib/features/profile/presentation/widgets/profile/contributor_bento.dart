import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/profile/presentation/models/contributor_profile_data.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/own_profile_sport_picker.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show NumberFormat;

/// The Contributor bento of `Profiles.dc.html` (KAN-1113), the same for the
/// owner and a visitor: the hero counting games and meetups, Played over
/// Organised beside it, then Show-up rate, Minutes played and Sport profiles.
///
/// With a sport chosen the third small tile is Partners. Partners and a
/// per-sport show-up rate have no source ([ContributorGaps]), so both are a
/// dash there, never a number. A figure that is not known yet is a dash too.
class ContributorBento extends StatelessWidget {
  const ContributorBento({
    super.key,
    required this.scope,
    required this.failed,
    required this.selected,
    required this.sportsCount,
    required this.showUpRate,
    required this.onRetry,
    this.isNew = false,
    this.visitor = false,
    this.onOpenHero,
    this.onPlayed,
    this.onOrganised,
    this.onShowUpRate,
    this.onMinutes,
    this.onSports,
  });

  /// The scoped view; null while it loads.
  final ContributorScope? scope;

  /// Either events source failed: the hero is a retry on its own.
  final bool failed;

  /// The chosen sport, or null for All sports.
  final Sport? selected;

  /// The sport profiles; null while they load.
  final int? sportsCount;

  /// The server's overall rate; null below its threshold.
  final int? showUpRate;
  final VoidCallback onRetry;

  /// The `contributorNew` frame: three tiles, no art.
  final bool isNew;

  /// Seen by another user: the Arabic frames say it about him.
  final bool visitor;

  /// What each box opens (KAN-1119). Null leaves the box inert, with no
  /// chevron. Partners opens nothing.
  final VoidCallback? onOpenHero;
  final VoidCallback? onPlayed;
  final VoidCallback? onOrganised;
  final VoidCallback? onShowUpRate;
  final VoidCallback? onMinutes;
  final VoidCallback? onSports;

  static const ValueKey<String> heroKey = ValueKey<String>('bento-hero');
  static const ValueKey<String> playedKey = ValueKey<String>('bento-played');
  static const ValueKey<String> organisedKey = ValueKey<String>(
    'bento-organised',
  );
  static const ValueKey<String> showUpKey = ValueKey<String>('bento-show-up');
  static const ValueKey<String> minutesKey = ValueKey<String>('bento-minutes');
  static const ValueKey<String> sportsKey = ValueKey<String>('bento-sports');
  static const ValueKey<String> partnersKey = ValueKey<String>(
    'bento-partners',
  );

  static const String _dash = '\u2014';

  static const AssetImage _art = AssetImage(
    'assets/images/profile/profile_hero_art.webp',
  );

  static String _figure(int? n) =>
      n == null ? _dash : NumberFormat('#,##0', 'en').format(n);

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ContributorScope? s = scope;
    final Sport? sport = selected;
    final DabblerSportAccent accent = DabblerSportAccent.of(
      sport == null ? null : OwnProfileSportPicker.sportKeyOf(sport),
    );
    final int? rate = showUpRate;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: DabblerSpacing.space6),
      child: DabblerStatGrid(
        children: <DabblerStatTile>[
          if (failed)
            DabblerStatTile(
              key: heroKey,
              size: DabblerStatTileSize.hero,
              // No Played / Organised beside a failed hero: span the row.
              span: DabblerStatGrid.columns,
              tone: DabblerStatTileTone.brand,
              accent: accent,
              metrics: DabblerFeedMetrics.drawn,
              value: _dash,
              label: l10n.feed_retry,
              sub: l10n.listing_load_games_failed,
              fitValue: true,
              link: true,
              onTap: onRetry,
            )
          else ...<DabblerStatTile>[
            DabblerStatTile(
              key: heroKey,
              size: DabblerStatTileSize.hero,
              tone: DabblerStatTileTone.brand,
              accent: accent,
              metrics: DabblerFeedMetrics.drawn,
              value: _figure(s?.activity.length),
              label: sport == null
                  ? l10n.profile_stat_games_meetups
                  : l10n.profile_stat_sport_games_meetups(
                      sport.localizedName(context),
                    ),
              sub: isNew
                  ? l10n.profile_stat_new_hero_sub
                  : l10n.profile_stat_as_player_or_organiser,
              fitValue: true,
              art: isNew ? null : _art,
              onTap: onOpenHero,
              chevron: onOpenHero != null,
            ),
            _small(
              key: playedKey,
              value: _figure(s?.counts.played),
              label: visitor
                  ? l10n.profile_stat_played_visitor
                  : l10n.profile_stat_played,
              tone: DabblerStatTileTone.amber,
              onTap: onPlayed,
            ),
            _small(
              key: organisedKey,
              value: _figure(s?.counts.organised),
              label: visitor
                  ? l10n.profile_stat_organised_visitor
                  : l10n.profile_stat_organised,
              tone: DabblerStatTileTone.brand,
              accent: DabblerSportAccent.mainRamp,
              onTap: onOrganised,
            ),
            if (!isNew) ...<DabblerStatTile>[
              _small(
                key: showUpKey,
                // Below the server's threshold there is no rate yet, and the
                // rate is never per sport.
                value: rate == null || sport != null
                    ? _dash
                    : l10n.showup_rate_percent(rate),
                label: l10n.showup_rate_title,
                tone: DabblerStatTileTone.info,
                onTap: onShowUpRate,
              ),
              _small(
                key: minutesKey,
                value: _figure(s?.minutesPlayed),
                label: l10n.profile_stat_minutes_contributor,
                tone: DabblerStatTileTone.card,
                onTap: onMinutes,
              ),
              if (sport == null)
                _small(
                  key: sportsKey,
                  value: _figure(sportsCount),
                  label: l10n.profile_stat_sport_profiles,
                  tone: DabblerStatTileTone.accent,
                  onTap: onSports,
                )
              else
                _small(
                  key: partnersKey,
                  value: _dash,
                  label: l10n.profile_stat_partners,
                  tone: DabblerStatTileTone.accent,
                ),
            ],
          ],
        ],
      ),
    );
  }

  static DabblerStatTile _small({
    required Key key,
    required String value,
    required String label,
    required DabblerStatTileTone tone,
    DabblerSportAccent? accent,
    VoidCallback? onTap,
  }) => DabblerStatTile(
    key: key,
    value: value,
    label: label,
    tone: tone,
    accent: accent,
    metrics: DabblerFeedMetrics.drawn,
    fitValue: true,
    onTap: onTap,
    chevron: onTap != null,
  );
}
