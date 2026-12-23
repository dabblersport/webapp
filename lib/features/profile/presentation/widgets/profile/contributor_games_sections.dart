import 'package:dabbler/features/games/presentation/controllers/game_counts.dart';
import 'package:dabbler/features/social/providers/post_providers.dart'
    show sportsProvider;
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' show DateFormat;

/// The Contributor profile's game lists: Upcoming (joined or organised) and
/// Games I organise, each row opening the real game detail. A visitor sees
/// nothing for an empty list; the owner with no games at all sees the
/// calendar empty answer and a Find a game link into the Games tab
/// (`Profiles.dc.html` `contributorNew`, lines 740-745). [onOpenGame] and
/// [onFindGame] are for tests.
class ContributorGamesSections extends StatelessWidget {
  const ContributorGamesSections({
    super.key,
    required this.counts,
    this.showOrganised = true,
    this.onOpenGame,
    this.onFindGame,
    this.onCreateGame,
  });

  final GameCounts counts;

  /// The "Games I organise" list is the owner's; a visitor sees Upcoming only.
  final bool showOrganised;
  final ValueChanged<String>? onOpenGame;

  /// Replaces the push to the Games tab behind Find a game.
  final VoidCallback? onFindGame;

  /// Replaces the push to the game composer behind the Create game action.
  final VoidCallback? onCreateGame;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final List<GameCountRow> upcoming = counts.upcomingGames;
    final List<GameCountRow> organised = counts.organisedGames;
    final bool ownerEmpty =
        showOrganised && upcoming.isEmpty && organised.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (ownerEmpty) _emptyUpcoming(context, l10n),
        if (upcoming.isNotEmpty)
          _section(context, l10n.listing_upcoming, upcoming),
        if (showOrganised && organised.isNotEmpty)
          _section(
            context,
            l10n.profile_section_games_organised,
            organised,
            // KAN-1091 QA: its own button node in the accessibility tree.
            action: Semantics(
              key: const ValueKey<String>('contributor-create-play'),
              container: true,
              button: true,
              label: l10n.nav_create_play,
              onTap: onCreateGame ?? () => context.push(RoutePaths.createPlay),
              excludeSemantics: true,
              child: DabblerTextLink(
                label: l10n.nav_create_play,
                underline: false,
                style: DabblerType.footnote
                    .resolveForDirection(Directionality.of(context))
                    .copyWith(fontWeight: DabblerType.semibold),
                onPressed:
                    onCreateGame ?? () => context.push(RoutePaths.createPlay),
              ),
            ),
          ),
      ],
    );
  }

  Widget _emptyUpcoming(BuildContext context, AppLocalizations l10n) {
    final TextDirection direction = Directionality.of(context);
    return Padding(
      key: const ValueKey<String>('contributor-upcoming-empty'),
      padding: const EdgeInsetsDirectional.only(bottom: DabblerSpacing.space8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: DabblerSpacing.space6,
            ),
            child: DabblerSection(
              title: l10n.listing_upcoming,
              style: DabblerSectionStyle.label,
              action: DabblerTextLink(
                label: l10n.profile_find_a_game,
                underline: false,
                style: DabblerType.footnote
                    .resolveForDirection(direction)
                    .copyWith(fontWeight: DabblerType.semibold),
                onPressed: onFindGame ?? () => context.go(RoutePaths.gamesTab),
              ),
            ),
          ),
          const DabblerGap.v(DabblerSpacing.space3),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: DabblerSpacing.space6,
            ),
            child: DabblerEmptyState(
              icon: 'calendar',
              text: l10n.profile_upcoming_empty,
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(
    BuildContext context,
    String title,
    List<GameCountRow> rows, {
    Widget? action,
  }) {
    final String locale = Localizations.localeOf(context).toString();
    final DateFormat when = DateFormat.MMMEd(locale).add_jm();
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: DabblerSpacing.space8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: DabblerSpacing.space6,
            ),
            child: DabblerSection(
              title: title,
              style: DabblerSectionStyle.label,
              action: action,
            ),
          ),
          const DabblerGap.v(DabblerSpacing.space3),
          for (final GameCountRow r in rows)
            Consumer(
              builder: (context, ref, _) => DabblerListRow(
                key: ValueKey<String>('contributor-game-${r.id}'),
                title: gameRowTitle(context, ref, r),
                subtitle: DabblerType.toWesternDigits(
                  when.format(r.startAt.toLocal()),
                ),
                showChevron: true,
                onTap: () => onOpenGame != null
                    ? onOpenGame!(r.id)
                    : context.push(RoutePaths.gameDetail(r.id)),
              ),
            ),
        ],
      ),
    );
  }
}

/// KAN-1074 D16a: a game's title, or its sport's name when it has none, or
/// the word "Game" — never an empty row.
String gameRowTitle(BuildContext context, WidgetRef ref, GameCountRow r) {
  final title = r.title?.trim() ?? '';
  if (title.isNotEmpty) return title;
  if (r.sportId != null) {
    for (final s in ref.watch(sportsProvider).valueOrNull ?? const []) {
      if (s.id == r.sportId) return s.localizedName(context);
    }
  }
  return AppLocalizations.of(context).gd_untitled_game;
}
