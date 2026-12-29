// KAN-1085: the invitee's Accept / Decline on a game or meetup detail
// screen. Driven by rpc_my_pending_invites, not by the join CTA, which does
// not offer accept_invite on open or request-policy events.

import 'package:dabbler/core/utils/bidi_isolate.dart';
import 'package:dabbler/features/invites/data/invites_repository.dart';
import 'package:dabbler/features/invites/presentation/invite_text.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PendingInviteCard extends ConsumerStatefulWidget {
  const PendingInviteCard({
    super.key,
    required this.kind,
    required this.entityId,
    this.onAnswered,
  });

  final InviteKind kind;
  final String entityId;

  /// Runs after an accept or decline went through, to reload the screen.
  final VoidCallback? onAnswered;

  @override
  ConsumerState<PendingInviteCard> createState() => _PendingInviteCardState();
}

class _PendingInviteCardState extends ConsumerState<PendingInviteCard> {
  bool _busy = false;

  Future<void> _answer(PendingInvite invite, {required bool accept}) async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    final toasts = DabblerToastProvider.maybeOf(context);
    setState(() => _busy = true);
    final repo = ref.read(invitesRepositoryProvider);
    final DabblerToastSpec spec;
    bool done;
    if (accept) {
      final r = await repo.accept(invite.kind, invite.inviteId);
      done = r.isSuccess;
      spec = r.fold(
        (f) => DabblerToastSpec(
          message: inviteAnswerErrorText(l, f),
          tone: DabblerToastTone.error,
        ),
        (v) => DabblerToastSpec(
          message: inviteAcceptText(l, v),
          tone: DabblerToastTone.success,
        ),
      );
    } else {
      final r = await repo.decline(invite.kind, invite.inviteId);
      done = r.isSuccess;
      spec = r.fold(
        (f) => DabblerToastSpec(
          message: inviteAnswerErrorText(l, f),
          tone: DabblerToastTone.error,
        ),
        (_) => DabblerToastSpec(message: l.inv_declined),
      );
    }
    toasts?.show(spec);
    if (!mounted) return;
    setState(() => _busy = false);
    // A refusal (withdrawn, expired, ...) also means the invite is no longer
    // answerable, so reload the list either way.
    ref.invalidate(myPendingInvitesProvider);
    if (done) widget.onAnswered?.call();
  }

  @override
  Widget build(BuildContext context) {
    final invite = ref.watch(
      pendingInviteForProvider((kind: widget.kind, entityId: widget.entityId)),
    );
    if (invite == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final name = invite.organiserName;
    return DabblerSection(
      key: const ValueKey<String>('pending-invite-card'),
      title: l.inv_pending_title,
      icon: 'sms-tracking',
      children: <Widget>[
        DabblerText(
          name == null || name.isEmpty
              ? l.inv_pending_body_anon
              : l.inv_pending_body(context.isolate(name)),
          style: DabblerType.footnote,
          tone: DabblerTextTone.secondary,
        ),
        Row(
          spacing: DabblerSpacing.space3,
          children: <Widget>[
            Expanded(
              child: DabblerButton(
                key: const ValueKey<String>('invite-accept'),
                label: l.inv_accept,
                icon: 'tick-circle',
                fullWidth: true,
                loading: _busy,
                onPressed: () => _answer(invite, accept: true),
              ),
            ),
            Expanded(
              child: DabblerButton(
                key: const ValueKey<String>('invite-decline'),
                label: l.inv_decline,
                tone: DabblerButtonTone.outlined,
                fullWidth: true,
                disabled: _busy,
                onPressed: () => _answer(invite, accept: false),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
