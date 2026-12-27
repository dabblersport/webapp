// KAN-1092: the four empty answers of the Play tab, as the Listings design's
// `Play · empty_all`, `Play · empty_padel`, `Play · empty_swim` and
// `Play · empty_filter` frames draw them:
// - All sports, no filters: a title and the generic "get ready" tips.
// - One sport, no filters: the sport's photo, a Team game / Meetup badge, a
//   "No <sport> games/meetups yet" title and that sport's tips.
// - Any filter on: "No ... with these filters", a Clear filters button and,
//   for a viewer who can create, the tab's create button.
// The layout and the tips are shared with Classes (KAN-1103):
// `listing_empty_answer.dart` and `listing_tips.dart`.

import 'package:dabbler/features/create_play/presentation/screens/create_play_screen.dart'
    show openCreateForSportId;
import 'package:dabbler/core/utils/sport_keys.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_empty_answer.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_parts.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_tips.dart';
import 'package:dabbler/features/profile/domain/models/persona_rules.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart'
    show activePersonaProvider;
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Which empty answer Play shows.
enum PlayEmptyKind { all, sport, filtered }

/// The empty answer for a page: [filtered] whenever a filter is on, else
/// [sport] on a sport tab and [all] on the All tab.
PlayEmptyKind playEmptyKind({
  required bool filtersActive,
  required String? sportId,
}) {
  if (filtersActive) return PlayEmptyKind.filtered;
  return sportId == null ? PlayEmptyKind.all : PlayEmptyKind.sport;
}

/// The sport a sport tab's empty answer talks about.
class PlayEmptySport {
  const PlayEmptySport({
    this.id,
    required this.label,
    required this.sportKey,
    required this.games,
  });

  /// The sport's id, for its create button.
  final String? id;

  /// The sport's name in the viewer's language.
  final String label;

  /// Any spelling of the sport's key (`padel`, `swimming`), or null.
  final String? sportKey;

  /// True when the sport is played as games ("Team game"), false when it is a
  /// can-solo sport ("Meetup"), the same rule Step 0 routes by.
  final bool games;
}

/// The create button of an empty answer: Step 0 on the All tab
/// ([sportId] null), else the sport's game or meetup composer. Null for a viewer who
/// cannot create.
VoidCallback? playCreateAction(
  BuildContext context,
  WidgetRef ref,
  String? sportId,
) {
  if (!canCreateGameOrMeetup(ref.watch(activePersonaProvider))) return null;
  return sportId == null
      ? () => context.push(RoutePaths.createPlay)
      : () => openCreateForSportId(context, ref, sportId);
}

/// The create button's label for [sport]; null on the All tab.
String playCreateLabel(BuildContext context, PlayEmptySport? sport) {
  final l = AppLocalizations.of(context);
  if (sport == null) return l.play_create_game_or_meetup;
  final name = sportInSentence(context, sport.label);
  return sport.games
      ? l.play_create_sport_game(name)
      : l.play_create_sport_meetup(name);
}

class PlayEmpty extends StatelessWidget {
  const PlayEmpty({
    super.key,
    required this.kind,
    this.above,
    this.sport,
    required this.onClearFilters,
    this.onRefresh,
    this.onCreate,
  });

  final PlayEmptyKind kind;

  /// What stands over the answer: the viewer's own Upcoming row.
  final Widget? above;

  /// The tab's sport; null on the All tab.
  final PlayEmptySport? sport;
  final VoidCallback onClearFilters;
  final Future<void> Function()? onRefresh;

  /// Opens the create flow ([playCreateAction]). Null (a viewer who cannot
  /// create) shows no create button.
  final VoidCallback? onCreate;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = sport;
    final name = s == null ? '' : sportInSentence(context, s.label);
    final create = onCreate;
    final ListingEmptyAction? action = create == null
        ? null
        : (label: playCreateLabel(context, s), onPressed: create);
    if (kind == PlayEmptyKind.filtered) {
      return ListingEmptyPage(
        top: above == null ? ListingLayout.filteredTop : ListingLayout.listTop,
        onRefresh: onRefresh,
        child: _under(
          ListingFilteredEmpty(
            title: s == null
                ? l.play_filtered_all_title
                : s.games
                ? l.play_filtered_games_title(name)
                : l.play_filtered_meetups_title(name),
            text: s != null && s.games
                ? l.play_filtered_games_text
                : l.play_filtered_text,
            clear: (label: l.play_clear_filters, onPressed: onClearFilters),
            action: action,
          ),
        ),
      );
    }
    final tips = listingTipsFor(l, s?.sportKey);
    return ListingEmptyPage(
      onRefresh: onRefresh,
      child: _under(
        s == null
            ? ListingGetReady.all(
                title: l.play_empty_all_title,
                tips: tips,
                action: action,
              )
            : ListingGetReady.sport(
                hero: ListingEmptyHero(
                  sportKey: s.sportKey,
                  badge: s.games ? l.play_badge_team_game : l.play_badge_meetup,
                  badgeIcon: s.games ? 'people' : 'routing-2',
                  title: s.games
                      ? l.play_empty_games_title(name)
                      : l.play_empty_meetups_title(name),
                  text: s.games
                      ? l.play_empty_games_text(name)
                      : designSportKey(s.sportKey) == 'swimming'
                      ? l.play_empty_swim_text
                      : l.play_empty_meetups_text(name),
                ),
                tips: tips,
                action: action,
              ),
      ),
    );
  }

  Widget _under(Widget answer) => above == null
      ? answer
      : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: ListingLayout.cardGap,
          children: <Widget>[above!, answer],
        );
}
