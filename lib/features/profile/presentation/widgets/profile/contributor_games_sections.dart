import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/games/presentation/controllers/game_counts.dart';
import 'package:dabbler/features/social/providers/post_providers.dart'
    show sportsProvider;
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'own_profile_followed_sports.dart';
import 'profile_game_cards.dart';

/// The Contributor profile's game lists (`Profiles.dc.html` contributor
/// frames, KAN-1100): Upcoming (games joined or organised, as date cards with
/// time, place, headcount and role), Needs attention (the owner's games that
/// start soon and are short of players, KAN-1101) and Games I organise (the
/// owner's games with how full they are, Open or Full). The sports the
/// profile only follows sit above Upcoming.
///
/// A visitor sees nothing for an empty list. The calendar empty answer and
/// its Find a game link belong to the new-user frame (`contributorNew`, lines
/// 740-745), so only an owner with no history at all sees them; no frame
/// draws Upcoming for an owner who has played but has nothing coming, and the
/// section is left out. The `on*` callbacks and [now] are for tests.
class ContributorGamesSections extends StatelessWidget {
  const ContributorGamesSections({
    super.key,
    required this.counts,
    this.followed = const <Sport>[],
    this.showOrganised = true,
    this.onOpenGame,
    this.onFindGame,
    this.onCreateGame,
    this.onOpenCalendar,
    this.now,
  });

  final GameCounts counts;

  /// The sports the profile follows and does not play; empty draws nothing.
  final List<Sport> followed;

  /// The "Games I organise" list is the owner's; a visitor sees Upcoming only.
  final bool showOrganised;
  final ValueChanged<String>? onOpenGame;

  /// Replaces the push to the Play tab behind Find a game.
  final VoidCallback? onFindGame;

  /// Replaces the push to the game composer behind the Create game action.
  final VoidCallback? onCreateGame;

  /// Replaces the push to the Play tab behind the Calendar action.
  final VoidCallback? onOpenCalendar;

  /// The clock Games I organise is cut at; tests pin it.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final DateTime at = now ?? DateTime.now();
    final List<GameCountRow> upcoming = counts.upcomingGames;
    // Every organised game (CEO 2026-12-24): upcoming soonest first, then
    // past games most recent first. Past rows carry no Open / Full pill.
    final List<GameCountRow> organised = showOrganised
        ? _organisedOrder(counts.organisedGames, at)
        : const <GameCountRow>[];
    final bool ownerEmpty =
        showOrganised &&
        counts.played == 0 &&
        upcoming.isEmpty &&
        organised.isEmpty;
    final List<GameCountRow> attention = showOrganised
        ? gamesNeedingPlayers(counts.organisedGames, now: at)
        : const <GameCountRow>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (followed.isNotEmpty) ...<Widget>[
          OwnProfileFollowedSports(
            sports: followed,
            note: l10n.profile_follows_note,
          ),
          // The frame sets the chips inside the Upcoming section, 12 above
          // its title.
          DabblerGap.v(
            ownerEmpty || upcoming.isNotEmpty
                ? DabblerSpacing.space4
                : DabblerSpacing.space8,
          ),
        ],
        if (ownerEmpty)
          _block(
            key: const ValueKey<String>('contributor-upcoming-empty'),
            child: DabblerSection(
              title: l10n.listing_upcoming,
              style: DabblerSectionStyle.note,
              action: _link(
                context,
                l10n.profile_find_a_game,
                onFindGame ?? () => context.go(RoutePaths.gamesTab),
              ),
              children: <Widget>[
                DabblerEmptyState(
                  // The web Iconsax `calendar` dot grid is `calendar-1` in
                  // iconsax_flutter (DS calendar_glyph_test).
                  icon: 'calendar-1',
                  iconSize: DabblerEmptyState.sectionGlyph,
                  iconColor: DabblerPalette.subtle,
                  radius: DabblerRadius.lg,
                  text: l10n.profile_upcoming_empty,
                ),
              ],
            ),
          ),
        if (upcoming.isNotEmpty)
          _block(
            child: DabblerSection(
              title: l10n.listing_upcoming,
              subtitle: showOrganised ? l10n.profile_upcoming_note_own : null,
              style: DabblerSectionStyle.note,
              action: showOrganised
                  ? _link(
                      context,
                      l10n.profile_calendar,
                      onOpenCalendar ?? () => context.go(RoutePaths.play),
                    )
                  : null,
              children: <Widget>[
                for (final GameCountRow r in upcoming)
                  Consumer(
                    builder: (context, ref, _) => ProfileUpcomingGameCard(
                      key: ValueKey<String>('contributor-game-${r.id}'),
                      title: gameRowTitle(context, ref, r),
                      startAt: r.startAt,
                      isOrganiser: r.isOrganiser,
                      takesPart: r.participation?.takesPart ?? false,
                      venueName: r.venueName,
                      rosterCount: r.rosterCount,
                      capacity: r.capacity,
                      onTap: () => _open(context, r.id),
                    ),
                  ),
              ],
            ),
          ),
        if (attention.isNotEmpty)
          _block(
            key: const ValueKey<String>('contributor-attention'),
            child: DabblerSection(
              title: l10n.profile_attention_title,
              subtitle: l10n.profile_attention_note,
              style: DabblerSectionStyle.note,
              gap: DabblerSpacing.space2,
              children: <Widget>[
                for (final GameCountRow r in attention)
                  Consumer(
                    builder: (context, ref, _) => ProfileAttentionGameRow(
                      key: ValueKey<String>('contributor-attention-${r.id}'),
                      title: gameRowTitle(context, ref, r),
                      sportName: gameRowSport(context, ref, r),
                      startAt: r.startAt,
                      now: at,
                      playersShort: r.spotsLeft ?? 0,
                      onTap: () => _open(context, r.id),
                    ),
                  ),
              ],
            ),
          ),
        if (organised.isNotEmpty)
          _block(
            child: DabblerSection(
              title: l10n.profile_section_games_organised,
              subtitle: l10n.profile_organised_note,
              style: DabblerSectionStyle.note,
              gap: DabblerSpacing.space2,
              // KAN-1091 QA: its own button node in the accessibility tree.
              action: Semantics(
                key: const ValueKey<String>('contributor-create-play'),
                container: true,
                button: true,
                label: l10n.profile_create_game,
                onTap:
                    onCreateGame ?? () => context.push(RoutePaths.createPlay),
                excludeSemantics: true,
                child: _link(
                  context,
                  l10n.profile_create_game,
                  onCreateGame ?? () => context.push(RoutePaths.createPlay),
                ),
              ),
              children: <Widget>[
                for (final GameCountRow r in organised)
                  Consumer(
                    builder: (context, ref, _) => ProfileOrganisedGameRow(
                      key: ValueKey<String>('contributor-organised-${r.id}'),
                      title: gameRowTitle(context, ref, r),
                      startAt: r.startAt,
                      venueName: r.venueName,
                      rosterCount: r.rosterCount,
                      capacity: r.capacity,
                      seriesFrequency: r.seriesFrequency,
                      isPast: !r.startAt.isAfter(at),
                      onTap: () => _open(context, r.id),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  static List<GameCountRow> _organisedOrder(
    List<GameCountRow> rows,
    DateTime at,
  ) {
    final List<GameCountRow> up =
        rows.where((GameCountRow r) => r.startAt.isAfter(at)).toList()
          ..sort((a, b) => a.startAt.compareTo(b.startAt));
    final List<GameCountRow> past =
        rows.where((GameCountRow r) => !r.startAt.isAfter(at)).toList()
          ..sort((a, b) => b.startAt.compareTo(a.startAt));
    return <GameCountRow>[...up, ...past];
  }

  void _open(BuildContext context, String id) => onOpenGame != null
      ? onOpenGame!(id)
      : context.push(RoutePaths.gameDetail(id));

  Widget _block({Key? key, required Widget child}) => Padding(
    key: key,
    padding: const EdgeInsetsDirectional.only(
      start: DabblerSpacing.space6,
      end: DabblerSpacing.space6,
      bottom: DabblerSpacing.space8,
    ),
    child: child,
  );

  Widget _link(BuildContext context, String label, VoidCallback onPressed) =>
      DabblerTextLink(
        label: label,
        underline: false,
        alignment: AlignmentDirectional.centerEnd,
        style: DabblerType.footnote
            .resolveForDirection(Directionality.of(context))
            .copyWith(fontWeight: DabblerType.semibold),
        onPressed: onPressed,
      );
}

/// KAN-1074 D16a: a game's title, or its sport's name when it has none, or
/// the word "Game" — never an empty row.
String gameRowTitle(BuildContext context, WidgetRef ref, GameCountRow r) {
  final title = r.title?.trim() ?? '';
  if (title.isNotEmpty) return title;
  return gameRowSport(context, ref, r) ??
      AppLocalizations.of(context).gd_untitled_game;
}

/// The localized name of a game's sport; null when it is unknown.
String? gameRowSport(BuildContext context, WidgetRef ref, GameCountRow r) {
  for (final Sport s
      in ref.watch(sportsProvider).valueOrNull ?? const <Sport>[]) {
    if (s.id == r.sportId) return s.localizedName(context);
  }
  return null;
}
