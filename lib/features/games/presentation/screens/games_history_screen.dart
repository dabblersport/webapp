import 'package:dabbler/core/navigation/back_or_tab.dart';
import 'package:dabbler/features/explore/presentation/widgets/history_page.dart';
import 'package:dabbler/features/games/data/models/nearby_game_model.dart';
import 'package:dabbler/features/games/presentation/widgets/game_history_card.dart';
import 'package:dabbler/features/games/providers/games_history_list_provider.dart';
import 'package:dabbler/features/social/providers/post_providers.dart'
    show activeChallengeSportsByProfileCountryProvider;
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Games history (`Listings.dc.html`, KAN-1117), opened from the History
/// button of Play: the viewer's ended games, newest first, the ones they
/// organised and the ones they played.
class GamesHistoryScreen extends ConsumerStatefulWidget {
  const GamesHistoryScreen({super.key});

  @override
  ConsumerState<GamesHistoryScreen> createState() => _GamesHistoryScreenState();
}

class _GamesHistoryScreenState extends ConsumerState<GamesHistoryScreen> {
  GamesHistoryTab _tab = GamesHistoryTab.organised;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final provider = gamesHistoryProvider(_tab);
    final sports =
        ref.watch(activeChallengeSportsByProfileCountryProvider).valueOrNull ??
        const [];
    final labels = <String, String>{
      for (final s in sports) s.nameEn.toLowerCase(): s.localizedName(context),
    };
    return HistoryPage(
      title: l.games_history_title,
      backLabel: l.auth_back,
      onBack: () => backOrTab(context),
      tabs: <DabblerTabItem>[
        DabblerTabItem(
          id: GamesHistoryTab.organised.name,
          label: l.games_history_organised,
        ),
        DabblerTabItem(
          id: GamesHistoryTab.played.name,
          label: l.games_history_played,
        ),
      ],
      tab: _tab.name,
      onTab: (v) => setState(() => _tab = GamesHistoryTab.values.byName(v)),
      child: HistoryBody<NearbyGameModel>(
        // Each tab scrolls on its own.
        key: ValueKey<GamesHistoryTab>(_tab),
        list: ref.watch(provider),
        copy: (
          empty: l.games_history_empty,
          failed: l.games_history_failed,
          moreFailed: l.games_history_more_failed,
          retry: l.feed_retry,
        ),
        onRetry: () => ref.invalidate(provider),
        onMore: () => ref.read(provider.notifier).loadMore(),
        rowsOf: (games) => <Widget>[
          for (final g in games)
            GameHistoryCard(
              key: ValueKey<String>(g.id),
              game: g,
              sportLabel: labels[g.sportName?.toLowerCase()],
            ),
        ],
      ),
    );
  }
}
