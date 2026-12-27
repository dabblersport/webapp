import 'package:dabbler/core/utils/bidi_isolate.dart';
import 'package:dabbler/features/games/data/models/nearby_game_model.dart';
import 'package:dabbler/features/games/presentation/providers/nearby_games_provider.dart';
import 'package:dabbler/features/games/presentation/utils/games_listing_copy.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'games_listing_card.dart';

/// A past game (Games history, KAN-1117): the listing's card with its date, a
/// muted players bar over "Ended", and no join button. It opens the game page.
class GameHistoryCard extends ConsumerWidget {
  const GameHistoryCard({super.key, required this.game, this.sportLabel});

  final NearbyGameModel game;

  /// The sport tag's words, localised; falls back to the model's name.
  final String? sportLabel;

  /// `Tue 30 Dec` / `الثلاثاء 30 ديسمبر`.
  static String dayOf(DateTime at, String locale) =>
      DateFormat('EEE d MMM', locale).format(at);

  /// `7:30 PM`, with a full space: intl joins the period with a narrow one.
  static String _time(DateTime at, String locale) =>
      DateFormat.jm(locale).format(at).replaceAll('\u202f', '\u00a0');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final game = gameWithFavourite(
      ref.watch(gameFavouriteOverridesProvider),
      this.game,
    );
    final at = game.scheduledAt;
    final minutes = game.durationMinutes;
    final price = gamesPrice(l, game.priceAed);
    final joined = game.playerCount;
    final spots = game.spotsRemaining;
    return DabblerCardGame(
      title: context.isolate(game.title),
      verified: game.hostVerified,
      verifiedLabel: l.listing_verified_host,
      tags: gameCardTags(context, game, sportLabel: sportLabel),
      dayLabel: at == null ? null : dayOf(at, locale),
      timeLabel: at == null ? null : _time(at, locale),
      meta: <String>[
        if (game.venueName?.isNotEmpty == true) game.venueName!,
        if (game.distanceMeters > 0) gamesDistanceLabel(l, game.distanceMeters),
        if (minutes != null) l.listing_duration_min(minutes),
      ],
      progress: joined != null && spots != null
          ? DabblerCardEventPlayers(
              label: l.games_history_players(joined, joined + spots),
              joined: joined,
              capacity: joined + spots,
              note: l.games_history_ended,
              tone: DabblerProgressBarTone.neutral,
            )
          : null,
      price: DabblerCardEventPrice(
        price: price.label,
        note:
            price.note ??
            (game.priceAed == null ? null : l.games_history_per_player),
        free: price.free,
      ),
      trailing: GameCardCounts(game: game),
      onTap: () => context.push(RoutePaths.gameDetail(game.id)),
      semanticLabel: game.title,
    );
  }
}
