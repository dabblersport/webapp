import 'package:dabbler/core/utils/bidi_isolate.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_formatters.dart'
    show classDay, classTime;
import 'package:dabbler/features/explore/domain/history_record.dart';
import 'package:dabbler/features/explore/presentation/widgets/history_tags.dart';
import 'package:dabbler/features/games/data/models/nearby_game_model.dart';
import 'package:dabbler/features/games/domain/game_history_filters.dart';
import 'package:dabbler/features/games/presentation/utils/games_listing_copy.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'games_listing_card.dart' show gameCardTags;

/// A game of Games history (KAN-1119): the listing's card with no join button
/// and no counts. Under the players bar a coming game has the places left, any
/// other one its status. It opens the game page.
class GameHistoryCard extends StatelessWidget {
  const GameHistoryCard({
    super.key,
    required this.event,
    required this.showDay,
    this.sportLabel,
  });

  final HistoryEvent<NearbyGameModel> event;

  /// Whether the day stands over the time: no date heading says it.
  final bool showDay;

  /// The sport tag's words, localised; falls back to the model's name.
  final String? sportLabel;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final game = event.item;
    final minutes = game.durationMinutes;
    final price = gamesPrice(l, game.priceAed);
    final joined = game.playerCount;
    final spots = game.spotsRemaining;
    final tag = _tag(l);
    final day = classDay(context, event.at);
    final time = classTime(context, event.at);
    return DabblerCardGame(
      metrics: DabblerFeedMetrics.drawn,
      title: context.isolate(game.title),
      verified: game.hostVerified,
      verifiedLabel: l.listing_verified_host,
      tags: gameCardTags(context, game, sportLabel: sportLabel),
      dayLabel: showDay ? day : null,
      timeLabel: time,
      meta: <String>[
        if (game.venueName?.isNotEmpty == true) context.isolate(game.venueName),
        if (game.distanceMeters > 0) gamesDistanceLabel(l, game.distanceMeters),
        if (minutes != null) l.listing_duration_min(minutes),
      ],
      progress: joined != null && spots != null
          ? DabblerCardEventPlayers(
              label: l.games_history_players(joined, joined + spots),
              joined: joined,
              capacity: joined + spots,
              tag: tag,
              note: tag == null
                  ? l.history_spots_left(spots < 0 ? 0 : spots)
                  : null,
              tone: tag == null
                  ? DabblerProgressBarTone.warning
                  : DabblerProgressBarTone.neutral,
            )
          // No capacity to draw a bar of: the status alone.
          : tag == null
          ? null
          : Align(alignment: AlignmentDirectional.centerStart, child: tag),
      price: DabblerCardEventPrice(
        price: price.label,
        note:
            price.note ??
            (game.priceAed == null ? null : l.games_history_per_player),
        free: price.free,
      ),
      onTap: () => context.push(RoutePaths.gameDetail(game.id)),
      semanticLabel: <String>[
        game.title,
        ?(sportLabel ?? game.sportName),
        day,
        time,
        ?tag?.label,
      ].join(', '),
    );
  }

  DabblerListingTag? _tag(AppLocalizations l) =>
      switch (gameHistoryStatus(event.filters)) {
        HistoryFilter.cancelled => historyCancelledTag(l),
        HistoryFilter.missed => DabblerListingTag(
          label: l.games_history_tag_missed,
          tone: DabblerListingTagTone.warning,
        ),
        HistoryFilter.played => DabblerListingTag(
          label: l.games_history_played,
          tone: DabblerListingTagTone.success,
        ),
        HistoryFilter.completed => historyCompletedTag(l),
        _ => null,
      };
}
