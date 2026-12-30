// KAN-1065: My squads — the squads I founded or joined, an entry to my
// pending invites, and Create squad.

import 'package:dabbler/core/errors/error_text.dart';
import 'package:dabbler/core/feedback/shell_action_area_host.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_parts.dart'
    show ListingCards;
import 'package:dabbler/features/squads/domain/squad_view.dart';
import 'package:dabbler/features/squads/presentation/squads_providers.dart';
import 'package:dabbler/features/squads/presentation/widgets/squad_common.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class MySquadsScreen extends ConsumerWidget {
  const MySquadsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final cards = ref.watch(visibleSquadCardsProvider);
    final invites = ref.watch(mySquadInvitesViewProvider).valueOrNull;
    final canPop = Navigator.of(context).canPop();

    return DabblerPageLayout(
      type: DabblerPageType.cards,
      phoneColumn: true,
      topBar: DabblerNavigationTopBar.titled(
        title: l.squads_title,
        backLabel: AppLocalizations.of(context).auth_back,
        onBack: canPop ? () => Navigator.of(context).maybePop() : null,
        actions: [
          DabblerNavigationAction(
            icon: 'add',
            label: l.squads_create,
            onPressed: () => context.push(RoutePaths.squadCreate),
          ),
        ],
      ),
      child: DabblerRefresh(
        onRefresh: () async {
          ref.invalidate(mySquadCardsProvider);
          ref.invalidate(mySquadInvitesViewProvider);
          try {
            await ref.read(mySquadCardsProvider.future);
          } catch (_) {
            // The list shows its own error state.
          }
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: EdgeInsetsDirectional.only(
            start: DabblerSpacing.space6,
            end: DabblerSpacing.space6,
            top: DabblerSpacing.space4,
            bottom: DabblerSpacing.space8 + ShellOverlayInset.of(context),
          ),
          children: [
            if (invites != null && invites.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: DabblerSpacing.space4),
                child: DabblerInputRow(
                  key: const ValueKey<String>('squads-invites-row'),
                  leading: const DabblerIcon('people'),
                  title: l.squads_invites_title,
                  trailing: DabblerBadge(
                    label: '${invites.length}',
                    tone: DabblerBadgeTone.primary,
                  ),
                  onTap: () => context.push(RoutePaths.squadInvites),
                ),
              ),
            cards.when(
              skipError: isConnectionError(cards.error),
              loading: () => const SquadListSkeleton(),
              error: (e, _) => SquadLoadError(
                error: e,
                onRetry: () => ref.invalidate(mySquadCardsProvider),
              ),
              data: (list) => list.isEmpty
                  ? DabblerEmptyState(
                      key: const ValueKey<String>('squads-empty'),
                      icon: 'people',
                      title: l.squads_empty_title,
                      text: l.squads_empty_text,
                      action: DabblerButton(
                        key: const ValueKey<String>('squads-empty-create'),
                        label: l.squads_create,
                        onPressed: () => context.push(RoutePaths.squadCreate),
                      ),
                    )
                  : ListingCards(
                      gap: DabblerSpacing.space2,
                      cards: [for (final c in list) SquadCardTile(card: c)],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class SquadCardTile extends ConsumerWidget {
  const SquadCardTile({super.key, required this.card});

  final SquadCardView card;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final s = card.squad;
    final sport = squadSportName(context, ref, s.sport);
    return DabblerInputRow(
      key: ValueKey<String>('squad-card-${s.id}'),
      leading: squadAvatar(s.name, s.logoUrl),
      title: s.name,
      subtitle: '$sport · ${l.squads_members_count(card.memberCount)}',
      trailing: card.role.isCaptain
          ? DabblerBadge(
              label: card.role == SquadRole.founder
                  ? l.squads_badge_founder
                  : l.squads_badge_captain,
              tone: DabblerBadgeTone.primary,
            )
          : null,
      onTap: () => context.push(RoutePaths.squadDetail(s.id)),
    );
  }
}
