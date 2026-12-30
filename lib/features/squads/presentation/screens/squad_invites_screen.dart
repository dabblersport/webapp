// KAN-1065: my pending squad invites, each with Accept / Decline
// (rpc_squad_respond_invite). The squad.invited notification opens here.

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

class SquadInvitesScreen extends ConsumerStatefulWidget {
  const SquadInvitesScreen({super.key});

  @override
  ConsumerState<SquadInvitesScreen> createState() => _SquadInvitesScreenState();
}

class _SquadInvitesScreenState extends ConsumerState<SquadInvitesScreen> {
  String? _busy;

  Future<void> _respond(SquadInviteView i, {required bool accept}) async {
    if (_busy != null) return;
    setState(() => _busy = i.inviteId);
    final l = AppLocalizations.of(context);
    final f = await ref
        .read(squadActionsProvider)
        .respond(i.inviteId, accept: accept);
    if (!mounted) return;
    setState(() => _busy = null);
    if (squadToastFailure(context, f)) return;
    squadToast(context, accept ? l.squads_accepted : l.squads_declined);
    if (accept && i.squad != null) {
      context.push(RoutePaths.squadDetail(i.squad!.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(mySquadInvitesViewProvider);
    return DabblerPageLayout(
      type: DabblerPageType.cards,
      phoneColumn: true,
      topBar: DabblerNavigationTopBar.titled(
        title: l.squads_invites_title,
        backLabel: AppLocalizations.of(context).auth_back,
        onBack: () =>
            context.canPop() ? context.pop() : context.go(RoutePaths.squads),
      ),
      child: ListView(
        padding: EdgeInsetsDirectional.only(
          start: DabblerSpacing.space6,
          end: DabblerSpacing.space6,
          top: DabblerSpacing.space4,
          bottom: DabblerSpacing.space8 + ShellOverlayInset.of(context),
        ),
        children: [
          async.when(
            skipError: isConnectionError(async.error),
            loading: () => const SquadListSkeleton(),
            error: (e, _) => SquadLoadError(
              error: e,
              onRetry: () => ref.invalidate(mySquadInvitesViewProvider),
            ),
            data: (list) => list.isEmpty
                ? DabblerEmptyState(
                    key: const ValueKey<String>('squad-invites-empty'),
                    icon: 'people',
                    title: l.squads_invites_empty,
                  )
                : ListingCards(
                    gap: DabblerSpacing.space4,
                    cards: [for (final i in list) _row(l, i)],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _row(AppLocalizations l, SquadInviteView i) {
    final s = i.squad;
    final busy = _busy == i.inviteId;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DabblerInputRow(
          key: ValueKey<String>('squad-invite-${i.inviteId}'),
          leading: squadAvatar(s?.name ?? l.squads_title, s?.logoUrl),
          title: s?.name ?? l.squads_title,
          subtitle: s == null ? null : squadSportName(context, ref, s.sport),
          showDivider: false,
          onTap: s == null
              ? null
              : () => context.push(RoutePaths.squadDetail(s.id)),
        ),
        Row(
          children: [
            Expanded(
              child: DabblerButton(
                key: ValueKey<String>('squad-invite-decline-${i.inviteId}'),
                label: l.squads_decline,
                tone: DabblerButtonTone.secondary,
                fullWidth: true,
                disabled: _busy != null,
                onPressed: () => _respond(i, accept: false),
              ),
            ),
            const DabblerGap.h(DabblerSpacing.space3),
            Expanded(
              child: DabblerButton(
                key: ValueKey<String>('squad-invite-accept-${i.inviteId}'),
                label: l.squads_accept,
                fullWidth: true,
                loading: busy,
                disabled: _busy != null && !busy,
                onPressed: () => _respond(i, accept: true),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
