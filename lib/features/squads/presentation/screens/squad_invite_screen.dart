// KAN-1065: Invite players to a squad — my followers by default, people search
// (searchProfilesProvider, as the Community screen) once two letters are typed.
// Each row sends rpc_squad_invite; hosts and organisers are left out.

import 'package:dabbler/core/errors/error_text.dart';
import 'package:dabbler/core/feedback/shell_action_area_host.dart';
import 'package:dabbler/core/navigation/back_or_tab.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart'
    show followersListProvider, myProfileIdProvider, searchProfilesProvider;
import 'package:dabbler/features/squads/domain/squad_view.dart';
import 'package:dabbler/features/squads/presentation/squads_providers.dart';
import 'package:dabbler/features/squads/presentation/widgets/squad_common.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SquadInviteScreen extends ConsumerStatefulWidget {
  const SquadInviteScreen({super.key, required this.squadId});

  final String squadId;

  @override
  ConsumerState<SquadInviteScreen> createState() => _SquadInviteScreenState();
}

class _SquadInviteScreenState extends ConsumerState<SquadInviteScreen> {
  // KAN-1074 D2: controller and focus node live in State and the field sits
  // above the scrollable, so result rebuilds never recreate or scroll it away.
  final TextEditingController _search = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  String _query = '';
  final Set<String> _sent = <String>{};
  String? _sending;

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _invite(String profileId) async {
    if (_sending != null) return;
    setState(() => _sending = profileId);
    final f = await ref
        .read(squadActionsProvider)
        .invite(widget.squadId, profileId);
    if (!mounted) return;
    setState(() {
      _sending = null;
      if (f == null) _sent.add(profileId);
    });
    if (!squadToastFailure(context, f)) {
      squadToast(context, AppLocalizations.of(context).squads_invite_sent);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final myProfileId = ref.watch(myProfileIdProvider).valueOrNull;
    final members = {
      for (final e
          in ref
                  .watch(squadDetailViewProvider(widget.squadId))
                  .valueOrNull
                  ?.roster ??
              const <SquadRosterEntry>[])
        e.member.profileId,
    };

    AsyncValue<List<Map<String, dynamic>>>? source;
    if (myProfileId != null) {
      source = _query.length >= 2
          ? ref.watch(
              searchProfilesProvider((
                query: _query,
                currentProfileId: myProfileId,
              )),
            )
          : ref.watch(followersListProvider(myProfileId));
    }

    return DabblerPageLayout(
      type: DabblerPageType.details,
      phoneColumn: true,
      topBar: DabblerNavigationTopBar.titled(
        title: l.squads_invite_players,
        onBack: () => backOrTab(context),
        backLabel: l.auth_back,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: DabblerSpacing.space6,
              end: DabblerSpacing.space6,
              top: DabblerSpacing.space4,
            ),
            child: DabblerSearchField(
              clearLabel: AppLocalizations.of(context).sfx_clear,
              key: const ValueKey<String>('squad-invite-search'),
              controller: _search,
              focusNode: _searchFocus,
              placeholder: l.squads_invite_search,
              onChanged: (v) => setState(() => _query = v.trim()),
              onCleared: () => setState(() => _query = ''),
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsetsDirectional.only(
                start: DabblerSpacing.space6,
                end: DabblerSpacing.space6,
                top: DabblerSpacing.space6,
                bottom: DabblerSpacing.space8 + ShellOverlayInset.of(context),
              ),
              children: [
                if (source == null)
                  const SquadListSkeleton()
                else
                  source.when(
                    skipError: isConnectionError(source.error),
                    loading: () => const SquadListSkeleton(),
                    error: (e, _) => SquadLoadError(
                      error: e,
                      onRetry: () => ref.invalidate(followersListProvider),
                    ),
                    data: (rows) {
                      final people = [
                        for (final r in rows)
                          if (_invitable(r) && !members.contains(r['id'])) r,
                      ];
                      return DabblerSection(
                        title: _query.length >= 2
                            ? null
                            : l.squads_invite_followers,
                        compact: true,
                        children: people.isEmpty
                            ? [
                                DabblerEmptyState(
                                  key: const ValueKey<String>(
                                    'squad-invite-none',
                                  ),
                                  icon: 'search-normal',
                                  title: l.squads_invite_none,
                                ),
                              ]
                            : [for (final p in people) _row(l, p)],
                      );
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static bool _invitable(Map<String, dynamic> p) {
    final persona = p['persona_type'] as String?;
    return persona == null || persona == 'player' || persona == 'contributor';
  }

  Widget _row(AppLocalizations l, Map<String, dynamic> p) {
    final person = SquadPerson.fromMap(p);
    final name = squadPersonName(l, person);
    final sent = _sent.contains(person.profileId);
    return DabblerInputRow(
      key: ValueKey<String>('squad-invite-row-${person.profileId}'),
      leading: squadAvatar(name, person.avatarUrl),
      title: name,
      subtitle: (person.username ?? '').isEmpty ? null : '‎@${person.username}',
      trailing: DabblerButton(
        key: ValueKey<String>('squad-invite-send-${person.profileId}'),
        label: sent ? l.squads_invite_sent : l.squads_invite_send,
        size: DabblerButtonSize.small,
        tone: sent ? DabblerButtonTone.secondary : DabblerButtonTone.primary,
        disabled: sent || (_sending != null && _sending != person.profileId),
        loading: _sending == person.profileId,
        onPressed: () => _invite(person.profileId),
      ),
    );
  }
}
