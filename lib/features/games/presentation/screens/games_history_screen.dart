import 'package:dabbler/core/navigation/back_or_tab.dart';
import 'package:dabbler/features/classes/presentation/providers/classes_providers.dart'
    show classesPersonaPendingProvider, isPartnerProvider;
import 'package:dabbler/features/classes/presentation/widgets/class_formatters.dart'
    show classDay;
import 'package:dabbler/features/explore/domain/history_record.dart';
import 'package:dabbler/features/explore/presentation/widgets/history_boxes.dart';
import 'package:dabbler/features/explore/presentation/widgets/history_page.dart';
import 'package:dabbler/features/games/data/models/nearby_game_model.dart';
import 'package:dabbler/features/games/presentation/widgets/game_history_card.dart';
import 'package:dabbler/features/games/providers/games_history_provider.dart';
import 'package:dabbler/features/play/presentation/utils/open_play.dart';
import 'package:dabbler/features/social/providers/post_providers.dart'
    show activeChallengeSportsByProfileCountryProvider;
import 'package:dabbler/features/sports/presentation/providers/my_sports_provider.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Games history (`Listings.dc.html`, KAN-1119): the viewer's games, coming,
/// past and cancelled, under a dashboard whose boxes filter them. A Partner
/// has the games they organised.
class GamesHistoryScreen extends ConsumerWidget {
  const GamesHistoryScreen({super.key, this.filter = HistoryFilter.all});

  /// The box to open on (`?filter=`).
  final HistoryFilter filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    // A cold load opens here before the profile has loaded: wait for the
    // account type before choosing the boxes.
    final pending = ref.watch(classesPersonaPendingProvider);
    final partner = ref.watch(isPartnerProvider);
    final sports =
        ref.watch(activeChallengeSportsByProfileCountryProvider).valueOrNull ??
        const [];
    final labels = <String, String>{
      for (final s in sports) s.nameEn.toLowerCase(): s.localizedName(context),
    };
    return HistoryPage<NearbyGameModel>(
      phoneWidth: DabblerPage.readableWidth,
      copy: (
        title: l.games_history_title,
        empty: l.games_history_none,
        failed: l.games_history_failed,
        retry: l.feed_retry,
      ),
      onBack: () => backOrTab(context),
      filter: filter,
      record: pending
          ? const AsyncLoading<List<HistoryEvent<NearbyGameModel>>>()
          : ref.watch(gamesHistoryProvider),
      boxes: gamesHistoryBoxes(l, partner: partner),
      sports: ref.watch(mySportsNowProvider).sportsIn(SportSection.games),
      dayOf: (day) => classDay(context, day),
      cardOf: (e, {required showDay}) => GameHistoryCard(
        event: e,
        showDay: showDay,
        sportLabel: labels[e.item.sportName?.toLowerCase()],
      ),
      onRetry: () => ref.invalidate(gamesHistoryProvider),
      emptyAction: partner
          ? (
              label: l.games_history_create,
              onPressed: () => context.push(RoutePaths.createPlay),
            )
          : (
              label: l.games_history_find,
              onPressed: () => openPlayOnSport(context, ref, null),
            ),
    );
  }
}

/// The dashboard's boxes, in the frame's order.
List<HistoryBox> gamesHistoryBoxes(
  AppLocalizations l, {
  required bool partner,
}) => <HistoryBox>[
  HistoryBox(
    filter: HistoryFilter.all,
    label: l.games_history_all,
    tone: DabblerStatTileTone.brand,
    accent: DabblerSportAccent.all,
  ),
  if (!partner) ...<HistoryBox>[
    HistoryBox(
      filter: HistoryFilter.organised,
      label: l.games_history_organised,
      title: l.games_history_list_organised,
      tone: DabblerStatTileTone.brand,
      accent: DabblerSportAccent.mainRamp,
    ),
    HistoryBox(
      filter: HistoryFilter.played,
      label: l.games_history_played,
      title: l.games_history_list_played,
      tone: DabblerStatTileTone.amber,
    ),
  ],
  HistoryBox(
    filter: HistoryFilter.upcoming,
    label: l.history_upcoming,
    title: l.games_history_list_upcoming,
    tone: DabblerStatTileTone.info,
  ),
  if (partner)
    HistoryBox(
      filter: HistoryFilter.completed,
      label: l.history_completed,
      title: l.games_history_list_completed,
      tone: DabblerStatTileTone.amber,
    )
  else
    HistoryBox(
      filter: HistoryFilter.missed,
      label: l.games_history_missed,
      title: l.games_history_list_missed,
      tone: DabblerStatTileTone.accent,
    ),
  HistoryBox(
    filter: HistoryFilter.cancelled,
    label: l.history_cancelled,
    title: l.games_history_list_cancelled,
    tone: DabblerStatTileTone.card,
  ),
];
