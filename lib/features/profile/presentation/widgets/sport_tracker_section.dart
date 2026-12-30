import 'package:dabbler/widgets/load_error.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/profile_layout.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:dabbler/utils/transitions/page_transitions.dart'
    show FramedPageRoute;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;

import 'package:dabbler/core/utils/bidi_isolate.dart';
import 'package:dabbler/data/models/sport_profiles/sport_profile.dart';
import 'package:dabbler/features/games/presentation/screens/join_game/game_detail_labels.dart'
    show gameClock;
import 'package:dabbler/features/games/presentation/screens/join_game/game_detail_screen.dart';
import 'package:dabbler/features/profile/domain/models/sport_tracker.dart';
import 'package:dabbler/features/profile/presentation/models/sport_profile_route_args.dart';
import 'package:dabbler/features/profile/presentation/providers/sport_profile_view_provider.dart';
import 'package:dabbler/features/profile/presentation/widgets/sport_profile_section_widgets.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/core/utils/avatar_url_resolver.dart';

/// The Tracker tab of `Sport Profile v2.dc.html` (KAN-1113): minutes played
/// and efficiency, points and completed matches, then the recent matches.
///
/// The frame's Technique / Tactics / Fitness minutes and its header points
/// pill have no source in the app, so they are not drawn. A card whose figure
/// is unknown is left out, never shown as zero.
class SportTrackerSection extends ConsumerWidget {
  const SportTrackerSection({
    super.key,
    required this.args,
    required this.onSeeAll,
    this.part = ProfilePart.all,
  });

  final SportProfileRouteArgs args;

  /// Opens the list of every game: the History tab.
  final VoidCallback onSeeAll;

  /// Which part to draw: on a wide window the figures stand with the sport and
  /// the recent games under the tab.
  final ProfilePart part;

  static const _gutter = EdgeInsets.symmetric(
    horizontal: DabblerSpacing.space6,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final profile = ref
        .watch(sportProfileCoreProvider(args))
        .valueOrNull
        ?.playerProfile;

    return ref
        .watch(sportTrackerProvider(args))
        .when(
          loading: () => const SportSectionLoading(),
          error: (e, _) => part == ProfilePart.figures
              ? ReloadWhenBack(
                  error: e,
                  onReload: () => ref.invalidate(sportTrackerProvider(args)),
                  child: const SizedBox.shrink(),
                )
              : Padding(
                  padding: _gutter,
                  child: LoadError(
                    error: e,
                    title: l.sport_trk_load_failed,
                    retryLabel: l.sport_overview_retry,
                    onRetry: () => ref.invalidate(sportTrackerProvider(args)),
                    size: DabblerEmptyStateSize.inline,
                  ),
                ),
          data: (tracker) => _content(l, tracker, profile),
        );
  }

  Widget _content(
    AppLocalizations l,
    SportTracker tracker,
    SportProfile? profile,
  ) {
    final played = tracker.completed > 0;
    final points = profile?.xpTotal ?? 0;
    final stats = points > 0
        ? DabblerGameStatsCard(
            title: l.sport_trk_game_stats,
            points: _number(points.round()),
            pointsLabel: l.sport_trk_player_points,
            openLabel: l.sport_trk_open_history,
            onOpen: onSeeAll,
          )
        : null;
    final completed = tracker.past > 0
        ? DabblerCompletedMatchesCard(
            title: l.sport_trk_completed,
            count: _number(tracker.completed),
            fraction: tracker.completion,
            percent: _percent(tracker.completion),
          )
        : null;

    final cards = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DabblerSpacing.space5,
      children: [
        if (played && part != ProfilePart.content)
          Padding(
            padding: _gutter,
            child: _pair(
              DabblerMinutesPlayedCard(
                value: _number(tracker.minutes),
                label: l.sport_trk_min_played,
                caption: l.sport_trk_across(tracker.completed),
              ),
              _efficiency(l, profile),
              DabblerEfficiencyCard.width,
            ),
          )
        else if (!played && part != ProfilePart.figures)
          Padding(
            padding: _gutter,
            child: SportEmptySection(
              icon: 'clock',
              message: l.sport_trk_no_games,
            ),
          ),
        if (part != ProfilePart.content && (stats != null || completed != null))
          Padding(
            padding: _gutter,
            child: stats == null || completed == null
                ? (stats ?? completed)!
                : _pair(stats, completed, DabblerCompletedMatchesCard.width),
          ),
      ],
    );
    if (part == ProfilePart.figures) return cards;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (part == ProfilePart.all || !played) cards,
        if (tracker.recent.isNotEmpty) _recent(l, tracker.recent),
      ],
    );
  }

  /// A flexible card beside one of a set width, both as tall as the taller.
  static Widget _pair(Widget main, Widget? side, double sideWidth) =>
      side == null
      ? main
      : IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: DabblerSpacing.space3,
            children: [
              Expanded(child: main),
              SizedBox(width: sideWidth, child: side),
            ],
          ),
        );

  /// The frame's `rating / 5`; absent until somebody has rated the player.
  static Widget? _efficiency(AppLocalizations l, SportProfile? profile) {
    if (profile == null || profile.ratingCount <= 0) return null;
    final fraction = profile.ratingTotal / profile.ratingCount / 5;
    return DabblerEfficiencyCard(
      fraction: fraction,
      value: _percent(fraction),
      label: l.sport_trk_efficiency,
    );
  }

  /// The header holds the frame's gaps above and below it.
  Widget _recent(AppLocalizations l, List<SportMatch> matches) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: _gutter,
        child: DabblerSportRailHeader(
          title: l.sport_trk_recent,
          actionLabel: l.sport_overview_see_all,
          onAction: onSeeAll,
        ),
      ),
      DabblerRailArrows(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: _gutter,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DabblerSpacing.space3,
              children: [for (final m in matches) _SportMatchCard(match: m)],
            ),
          ),
        ),
      ),
    ],
  );

  static String _number(int n) => NumberFormat.decimalPattern('en').format(n);

  static String _percent(double fraction) =>
      '${(fraction.clamp(0.0, 1.0) * 100).round()}%';
}

class _SportMatchCard extends StatelessWidget {
  const _SportMatchCard({required this.match});

  final SportMatch match;

  /// Portraits drawn before the rest become "+N".
  static const int _faces = 5;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final score = match.score;
    final players = match.players;
    final split = match.sidesKnown;
    final outcome = score == null
        ? null
        : score.own > score.other
        ? DabblerMatchOutcome.won
        : score.own < score.other
        ? DabblerMatchOutcome.lost
        : DabblerMatchOutcome.draw;

    return DabblerMatchCard(
      home: _side(
        split ? [players.first] : players,
        score == null ? null : '${score.own}–${score.other}',
      ),
      away: split
          ? _side([
              players.last,
            ], score == null ? null : '${score.other}–${score.own}')
          : null,
      versusLabel: l.sport_trk_vs,
      meta: _meta(context),
      outcome: outcome,
      outcomeLabel: switch (outcome) {
        null => null,
        DabblerMatchOutcome.won => l.sport_trk_won,
        DabblerMatchOutcome.lost => l.sport_trk_lost,
        DabblerMatchOutcome.draw => l.sport_trk_draw,
      },
      onTap: () => Navigator.of(context).push(
        FramedPageRoute<void>(
          pageType: DabblerPageType.details,
          builder: (_) => GameDetailScreen(gameId: match.game.id),
        ),
      ),
    );
  }

  DabblerMatchSide _side(List<MatchPlayer> players, String? score) {
    final shown = players.take(_faces);
    return DabblerMatchSide(
      names: [
        for (final p in players)
          if (p.firstName.isNotEmpty) p.firstName,
      ].join(' / '),
      seeds: [
        for (final p in shown) extractDsAvatarSeed(p.avatarUrl) ?? p.name,
      ],
      imageUrls: [for (final p in shown) resolveAvatarUrl(p.avatarUrl)],
      overflow: players.length - shown.length,
      score: score,
    );
  }

  /// "Reform Padel · Tue 7:00 PM"; a game over a week old gives its date,
  /// since its weekday alone would read as this week's.
  String _meta(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    final start = match.game.startAt;
    final recent = DateTime.now().difference(start).inDays < 7;
    final day = DabblerType.toWesternDigits(
      (recent ? DateFormat.E(locale) : DateFormat('d MMM', locale)).format(
        start,
      ),
    );
    return [
      if (match.game.venueName case final venue?) context.isolate(venue),
      context.isolate('$day ${gameClock(context, start)}'),
    ].join(' · ');
  }
}
