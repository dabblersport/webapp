// KAN-1085: the organiser's "Invite player" sheet. A people search (the
// searchPlayerProfilesProvider, which leaves out partners, blocked
// users and the caller), then Invite on a row. A sent invite toasts; a
// refusal toasts its own words. The sheet stays open so several players can
// be invited in a row.

import 'dart:async';

import 'package:dabbler/widgets/load_error.dart';
import 'package:dabbler/core/utils/avatar_url_resolver.dart';
import 'package:dabbler/features/invites/data/invites_repository.dart';
import 'package:dabbler/features/invites/presentation/invite_text.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart'
    show myProfileIdProvider, searchPlayerProfilesProvider;
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

Future<void> showInvitePlayerSheet(
  BuildContext context, {
  required InviteKind kind,
  required String entityId,
}) {
  final l = AppLocalizations.of(context);
  return showDabblerSheet<void>(
    context: context,
    title: l.inv_sheet_title,
    detent: DabblerSheetDetent.content,
    builder: (_) => InvitePlayerSheet(kind: kind, entityId: entityId),
  );
}

/// The row action that opens [showInvitePlayerSheet]; nothing when [show]
/// is false.
class InvitePlayerEntry extends StatelessWidget {
  const InvitePlayerEntry({
    super.key,
    required this.kind,
    required this.entityId,
    required this.show,
  });

  final InviteKind kind;
  final String entityId;
  final bool show;

  @override
  Widget build(BuildContext context) {
    if (!show) return const SizedBox.shrink();
    return DabblerActionRow(
      key: const ValueKey<String>('invite-player-entry'),
      icon: 'user-add',
      label: AppLocalizations.of(context).inv_invite_player,
      onTap: () =>
          showInvitePlayerSheet(context, kind: kind, entityId: entityId),
    );
  }
}

class InvitePlayerSheet extends ConsumerStatefulWidget {
  const InvitePlayerSheet({
    super.key,
    required this.kind,
    required this.entityId,
  });

  final InviteKind kind;
  final String entityId;

  @override
  ConsumerState<InvitePlayerSheet> createState() => _InvitePlayerSheetState();
}

class _InvitePlayerSheetState extends ConsumerState<InvitePlayerSheet> {
  Timer? _debounce;
  String _query = '';
  final Set<String> _sending = <String>{};
  final Set<String> _sent = <String>{};

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _changed(String v) {
    _debounce?.cancel();
    _debounce = Timer(DabblerMotion.debounceSuggestion, () => _submit(v));
  }

  void _submit(String v) {
    _debounce?.cancel();
    if (mounted) setState(() => _query = v.trim());
  }

  Future<void> _invite(String userId, String name) async {
    if (_sending.contains(userId)) return;
    final l = AppLocalizations.of(context);
    final toasts = DabblerToastProvider.maybeOf(context);
    setState(() => _sending.add(userId));
    final r = await ref
        .read(invitesRepositoryProvider)
        .invite(widget.kind, widget.entityId, userId);
    if (!mounted) return;
    setState(() {
      _sending.remove(userId);
      if (r.isSuccess) _sent.add(userId);
    });
    toasts?.show(
      r.fold(
        (f) => DabblerToastSpec(
          message: inviteSendErrorText(l, f),
          tone: DabblerToastTone.error,
        ),
        (_) => DabblerToastSpec(
          message: l.inv_sent(name),
          tone: DabblerToastTone.success,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DabblerSheetBody(
      children: <Widget>[
        DabblerTextField(
          key: const ValueKey<String>('invite-search'),
          variant: DabblerTextFieldVariant.search,
          clearLabel: AppLocalizations.of(context).sfx_clear,
          placeholder: l.inv_search_hint,
          autofocus: true,
          onChanged: _changed,
          onSubmitted: _submit,
        ),
        _results(l),
      ],
    );
  }

  Widget _results(AppLocalizations l) {
    if (_query.length < 2) {
      return DabblerText(
        l.inv_search_min,
        style: DabblerType.footnote,
        tone: DabblerTextTone.secondary,
      );
    }
    final me = ref.watch(myProfileIdProvider).valueOrNull ?? '';
    final async = ref.watch(
      searchPlayerProfilesProvider((query: _query, currentProfileId: me)),
    );
    return async.when(
      loading: () => const Center(child: DabblerSpinner()),
      error: (e, _) => LoadError(
        error: e,
        title: l.composer_search_failed,
        size: DabblerEmptyStateSize.inline,
        onRetry: () => ref.invalidate(
          searchPlayerProfilesProvider((query: _query, currentProfileId: me)),
        ),
      ),
      data: (rows) {
        if (rows.isEmpty) {
          return DabblerText(
            l.inv_no_results,
            style: DabblerType.footnote,
            tone: DabblerTextTone.secondary,
          );
        }
        return DabblerListGroup(
          children: <Widget>[
            for (final p in rows)
              if (p['user_id'] is String) _row(l, p),
          ],
        );
      },
    );
  }

  Widget _row(AppLocalizations l, Map<String, dynamic> p) {
    final userId = p['user_id'] as String;
    final username = p['username'] as String?;
    final name = (p['display_name'] as String?) ?? username ?? '';
    final sent = _sent.contains(userId);
    return DabblerListRow(
      key: ValueKey<String>('invite-row-$userId'),
      leading: DabblerAvatar(
        seed: username ?? name,
        imageUrl: avatarImageUrl(p['avatar_url'] as String?),
        size: DabblerAvatarSize.sm,
      ),
      title: name,
      subtitle: username == null ? null : '@$username',
      trailing: DabblerButton(
        key: ValueKey<String>('invite-send-$userId'),
        label: l.inv_invite,
        size: DabblerButtonSize.small,
        tone: sent ? DabblerButtonTone.neutral : DabblerButtonTone.primary,
        loading: _sending.contains(userId),
        disabled: sent,
        onPressed: () => _invite(userId, name),
      ),
    );
  }
}
