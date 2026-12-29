// KAN-1085: the invite parts of game detail, kept here so the screen stays
// small: the invitee's Accept / Decline card, the organiser's Invite player
// entry, and (re-exported) the organiser's waitlist.

import 'package:dabbler/features/games/presentation/controllers/game_view_controller.dart';
import 'package:dabbler/features/invites/data/invites_repository.dart';
import 'package:dabbler/features/invites/presentation/invite_player_sheet.dart';
import 'package:dabbler/features/invites/presentation/pending_invite_card.dart';
import 'package:flutter/widgets.dart';

export 'game_waitlist_section.dart' show GameWaitlistSection;

/// The invite card for a guest, or the Invite player entry for the
/// organiser of a game that is neither cancelled nor over.
List<Widget> gameInviteTop(
  GameView game, {
  required bool isHost,
  required VoidCallback onAnswered,
}) {
  final open = !game.isCancelled && game.endAt.isAfter(DateTime.now());
  if (!open) return const <Widget>[];
  if (isHost) {
    return <Widget>[
      InvitePlayerEntry(kind: InviteKind.game, entityId: game.id, show: true),
    ];
  }
  return <Widget>[
    PendingInviteCard(
      kind: InviteKind.game,
      entityId: game.id,
      onAnswered: onAnswered,
    ),
  ];
}
