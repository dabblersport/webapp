// KAN-1065: Squad detail — header, roster with captain markers, my role, and
// the actions my role allows: captains invite, remove and (founder) set
// captains, and see join requests; members leave; others request to join.

import 'package:dabbler/core/errors/error_text.dart';
import 'package:dabbler/core/feedback/shell_action_area_host.dart';
import 'package:dabbler/features/squads/domain/squad_view.dart';
import 'package:dabbler/features/squads/presentation/squads_providers.dart';
import 'package:dabbler/features/squads/presentation/widgets/squad_common.dart';
import 'package:dabbler/features/squads/presentation/widgets/squad_delete_sheet.dart';
import 'package:dabbler/features/squads/presentation/widgets/squad_member_sheet.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class SquadDetailScreen extends ConsumerStatefulWidget {
  const SquadDetailScreen({super.key, required this.squadId});

  final String squadId;

  @override
  ConsumerState<SquadDetailScreen> createState() => _SquadDetailScreenState();
}

class _SquadDetailScreenState extends ConsumerState<SquadDetailScreen> {
  bool _busy = false;

  SquadActions get _actions => ref.read(squadActionsProvider);

  Future<void> _run(Future<bool> Function() body) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await body();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _requestJoin() => _run(() async {
    final l = AppLocalizations.of(context);
    final r = await _actions.requestJoin(widget.squadId);
    if (!mounted) return false;
    return r.fold((f) => squadToastFailure(context, f), (outcome) {
      squadToast(
        context,
        outcome == 'joined' ? l.squads_accepted : l.squads_request_pending,
      );
      return true;
    });
  });

  Future<void> _leave(SquadDetailView v) => _run(() async {
    final l = AppLocalizations.of(context);
    final uid = ref.read(squadCurrentUserIdProvider);
    final mine = v.roster.where((e) => e.member.userId == uid).firstOrNull;
    if (mine == null) return false;
    final f = await _actions.leave(widget.squadId, mine.member.profileId);
    if (!mounted || squadToastFailure(context, f)) return false;
    squadToast(context, l.squads_left);
    return true;
  });

  // KAN-1075 D19: a founder who is the only member deletes the squad.
  Future<void> _delete(SquadDetailView v) async {
    final ok = await showSquadDeleteSheet(context: context);
    if (ok != true || !mounted) return;
    await _run(() async {
      final l = AppLocalizations.of(context);
      final uid = ref.read(squadCurrentUserIdProvider);
      final mine = v.roster.where((e) => e.member.userId == uid).firstOrNull;
      if (mine == null) return false;
      final f = await _actions.delete(widget.squadId, mine.member.profileId);
      if (!mounted || squadToastFailure(context, f)) return false;
      squadToast(context, l.squads_deleted);
      // KAN-1078: back to the Squads list (refreshed by the action), also
      // when this screen was opened from a link with nothing to pop to.
      context.go(RoutePaths.squads);
      return true;
    });
  }

  Future<void> _memberOptions(SquadDetailView v, SquadRosterEntry e) async {
    final action = await showSquadMemberSheet(
      context: context,
      entry: e,
      canSetCaptain: v.role == SquadRole.founder,
    );
    if (action == null || !mounted) return;
    await _run(() async {
      final l = AppLocalizations.of(context);
      final id = e.member.profileId;
      final f = switch (action) {
        SquadMemberAction.makeCaptain => await _actions.setCaptain(
          widget.squadId,
          id,
          captain: true,
        ),
        SquadMemberAction.removeCaptain => await _actions.setCaptain(
          widget.squadId,
          id,
          captain: false,
        ),
        SquadMemberAction.remove => await _actions.remove(widget.squadId, id),
      };
      if (!mounted || squadToastFailure(context, f)) return false;
      squadToast(context, l.squads_saved);
      return true;
    });
  }

  Future<void> _decide(SquadRequestEntry r, {required bool accept}) =>
      _run(() async {
        final l = AppLocalizations.of(context);
        final f = await _actions.decideRequest(
          widget.squadId,
          r.requestId,
          accept: accept,
        );
        if (!mounted || squadToastFailure(context, f)) return false;
        squadToast(
          context,
          accept ? l.squads_saved : l.squads_decline_request_done,
        );
        return true;
      });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(squadDetailViewProvider(widget.squadId));
    final title = async.valueOrNull?.squad.name ?? l.squads_title;

    final loaded = async.valueOrNull;

    return DabblerPageLayout(
      type: DabblerPageType.details,
      phoneColumn: true,
      // Beside the content on a wide window; on the page itself elsewhere,
      // where the squad has no action bar.
      side: loaded == null
          ? null
          : SafeArea(
              child: Align(
                alignment: AlignmentDirectional.topCenter,
                child: SingleChildScrollView(
                  padding: const EdgeInsetsDirectional.symmetric(
                    vertical: DabblerSpacing.space4,
                  ),
                  child: DabblerCard(child: _actionsRow(l, loaded)),
                ),
              ),
            ),
      topBar: DabblerNavigationTopBar.titled(
        title: title,
        backLabel: AppLocalizations.of(context).auth_back,
        onBack: () =>
            context.canPop() ? context.pop() : context.go(RoutePaths.squads),
      ),
      child: async.when(
        skipError: isConnectionError(async.error),
        loading: () => const Padding(
          padding: EdgeInsets.all(DabblerSpacing.space6),
          child: SquadListSkeleton(),
        ),
        error: (e, _) => SquadLoadError(
          error: e,
          onRetry: () =>
              ref.invalidate(squadDetailViewProvider(widget.squadId)),
        ),
        data: (v) => v == null
            ? DabblerEmptyState(
                key: const ValueKey<String>('squad-not-found'),
                icon: 'people',
                title: l.squads_not_found,
                size: DabblerEmptyStateSize.page,
              )
            : _body(context, l, v),
      ),
    );
  }

  Widget _body(BuildContext context, AppLocalizations l, SquadDetailView v) {
    final s = v.squad;
    final sport = squadSportName(context, ref, s.sport);
    final meta = [
      sport,
      if ((s.city ?? '').isNotEmpty) s.city!,
      l.squads_members_count(v.roster.isEmpty ? 1 : v.roster.length),
    ].join(' · ');
    final roleText = switch (v.role) {
      SquadRole.founder => l.squads_role_founder,
      SquadRole.captain => l.squads_role_captain,
      SquadRole.member => l.squads_role_member,
      SquadRole.none => l.squads_role_none,
    };
    final myUid = ref.watch(squadCurrentUserIdProvider);

    return ListView(
      padding: EdgeInsetsDirectional.only(
        start: DabblerSpacing.space6,
        end: DabblerSpacing.space6,
        top: DabblerSpacing.space4,
        bottom: DabblerSpacing.space8 + ShellOverlayInset.of(context),
      ),
      children: [
        DabblerInputRow(
          key: const ValueKey<String>('squad-header'),
          leading: squadAvatar(s.name, s.logoUrl),
          title: s.name,
          titleSemibold: true,
          subtitle: meta,
          showDivider: false,
        ),
        const DabblerGap.v(DabblerSpacing.space2),
        DabblerText(
          roleText,
          key: const ValueKey<String>('squad-my-role'),
          style: DabblerType.footnote,
          tone: DabblerTextTone.secondary,
        ),
        if (!DabblerPageLayout.showsSide(context, DabblerPageType.details)) ...[
          const DabblerGap.v(DabblerSpacing.space6),
          _actionsRow(l, v),
        ],
        if (v.role.isCaptain && v.requests.isNotEmpty) ...[
          const DabblerGap.v(DabblerSpacing.space8),
          DabblerSection(
            key: const ValueKey<String>('squad-requests'),
            title: l.squads_requests_title,
            compact: true,
            children: [for (final r in v.requests) _requestRow(l, r)],
          ),
        ],
        const DabblerGap.v(DabblerSpacing.space8),
        DabblerSection(
          title: l.squads_roster,
          compact: true,
          children: [
            for (final e in v.roster)
              DabblerInputRow(
                key: ValueKey<String>('squad-member-${e.member.profileId}'),
                leading: squadAvatar(
                  squadPersonName(l, e.person),
                  e.person?.avatarUrl,
                ),
                title: squadPersonName(l, e.person),
                subtitle: (e.person?.username ?? '').isEmpty
                    ? null
                    : '‎@${e.person!.username}',
                trailing: e.isCaptain
                    ? DabblerBadge(
                        key: ValueKey<String>(
                          'squad-captain-${e.member.profileId}',
                        ),
                        label: e.isFounder
                            ? l.squads_badge_founder
                            : l.squads_badge_captain,
                        tone: DabblerBadgeTone.primary,
                      )
                    : null,
                onTap:
                    v.role.isCaptain &&
                        !e.isFounder &&
                        e.member.userId != myUid &&
                        !_busy
                    ? () => _memberOptions(v, e)
                    : null,
              ),
          ],
        ),
      ],
    );
  }

  Widget _requestRow(AppLocalizations l, SquadRequestEntry r) => Padding(
    padding: const EdgeInsets.only(bottom: DabblerSpacing.space4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DabblerInputRow(
          key: ValueKey<String>('squad-request-${r.requestId}'),
          leading: squadAvatar(
            squadPersonName(l, r.person),
            r.person?.avatarUrl,
          ),
          title: squadPersonName(l, r.person),
          showDivider: false,
        ),
        Row(
          children: [
            Expanded(
              child: DabblerButton(
                key: ValueKey<String>('squad-request-decline-${r.requestId}'),
                label: l.squads_decline,
                tone: DabblerButtonTone.secondary,
                fullWidth: true,
                disabled: _busy,
                onPressed: () => _decide(r, accept: false),
              ),
            ),
            const DabblerGap.h(DabblerSpacing.space3),
            Expanded(
              child: DabblerButton(
                key: ValueKey<String>('squad-request-accept-${r.requestId}'),
                label: l.squads_accept,
                fullWidth: true,
                disabled: _busy,
                onPressed: () => _decide(r, accept: true),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _actionsRow(AppLocalizations l, SquadDetailView v) {
    final leave = DabblerButton(
      key: const ValueKey<String>('squad-leave'),
      label: l.squads_leave,
      tone: DabblerButtonTone.secondary,
      fullWidth: true,
      loading: _busy,
      onPressed: () => _leave(v),
    );
    if (v.role.isCaptain) {
      // KAN-1065: a founder may leave once another captain exists
      // (founder_cannot_leave otherwise); ownership then moves server-side.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DabblerButton(
            key: const ValueKey<String>('squad-invite'),
            label: l.squads_invite_players,
            icon: 'add',
            fullWidth: true,
            onPressed: () => context.push(RoutePaths.squadInvite(v.squad.id)),
          ),
          const DabblerGap.v(DabblerSpacing.space3),
          // KAN-1075 D19: a sole founder cannot leave; they delete instead.
          if (v.role == SquadRole.founder && v.roster.length <= 1)
            DabblerButton(
              key: const ValueKey<String>('squad-delete'),
              label: l.squads_delete,
              tone: DabblerButtonTone.destructive,
              fullWidth: true,
              loading: _busy,
              onPressed: () => _delete(v),
            )
          else
            leave,
        ],
      );
    }
    if (v.role == SquadRole.member) return leave;
    if (v.requestPending) {
      return DabblerButton(
        key: const ValueKey<String>('squad-request-pending'),
        label: l.squads_request_pending,
        tone: DabblerButtonTone.secondary,
        fullWidth: true,
        disabled: true,
      );
    }
    return DabblerButton(
      key: const ValueKey<String>('squad-request-join'),
      label: l.squads_request_join,
      fullWidth: true,
      loading: _busy,
      onPressed: _requestJoin,
    );
  }
}
