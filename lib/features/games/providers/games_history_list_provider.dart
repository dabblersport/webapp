import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dabbler/features/explore/providers/history_list.dart';
import 'package:dabbler/features/games/data/models/nearby_game_model.dart';
import 'package:dabbler/features/games/presentation/providers/nearby_games_provider.dart';
import 'package:dabbler/features/location/providers/active_location_provider.dart';

/// The two tabs of Games history (KAN-1117).
enum GamesHistoryTab { organised, played }

/// The viewer's past games of one tab, newest first. A cancelled game was not
/// played, so it is in neither. A game the viewer organised and played is in
/// both, as the frames draw it.
class GamesHistoryNotifier
    extends HistoryNotifier<NearbyGameModel, GamesHistoryTab> {
  static const int pageSize = 30;

  @override
  String idOf(NearbyGameModel item) => item.id;

  @override
  Future<HistoryChunk<NearbyGameModel>> fetch(
    GamesHistoryTab arg,
    DateTime? before,
  ) async {
    // Distances are measured from the active location when there is one; the
    // read never waits for it or asks for the permission.
    final at = ref.read(activeLocationProvider).valueOrNull;
    final from = at is ActiveLocationReady ? at.location : null;
    final read = await ref
        .read(nearbyGamesRepositoryProvider)
        .getMyPastGames(
          organised: arg == GamesHistoryTab.organised,
          limit: pageSize,
          before: before,
          originLat: from?.lat,
          originLng: from?.lng,
        );
    final games = read.fold((e) => throw e, (games) => games);
    return (
      items: games,
      next: historyCursor(
        <DateTime>[for (final g in games) ?g.scheduledAt],
        pageSize,
        before,
      ),
    );
  }
}

final gamesHistoryProvider = AsyncNotifierProvider.autoDispose
    .family<
      GamesHistoryNotifier,
      HistoryList<NearbyGameModel>,
      GamesHistoryTab
    >(GamesHistoryNotifier.new);
