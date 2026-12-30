import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'package:dabbler/core/utils/avatar_url_resolver.dart';
import 'package:dabbler/features/attendance/presentation/check_in_entry.dart';
import 'package:dabbler/features/lifecycle/presentation/event_lifecycle_card.dart';
import 'package:dabbler/features/games/presentation/controllers/game_view_controller.dart';
import 'package:dabbler/features/games/presentation/providers/nearby_games_provider.dart';
import 'package:dabbler/features/games/presentation/screens/join_game/game_detail_labels.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler/widgets/load_error.dart';

/// The sections of Game details (D01), each one a composition of design-system
/// parts drawn from `Details.dc.html:79-174`. The screen
/// ([GameDetailScreen]) wires the controller; nothing here owns state.

/// `ds:<seed>` references and storage paths resolve the way the profile screen
/// resolves them, so the picture always matches.
String _seedFor(String? avatarUrl, String name) =>
    extractDsAvatarSeed(avatarUrl) ?? name;

String? _photoFor(String? avatarUrl) => resolveAvatarUrl(avatarUrl);

void _openProfile(BuildContext context, String userId, String profileId) =>
    context.push('${RoutePaths.userProfile}/$userId?profileId=$profileId');

/// Who is in, the headline count and the fill bar (`:79-91`).
Widget gameHeadcount(BuildContext context, GameViewState state) {
  final l = AppLocalizations.of(context);
  final game = state.game!;
  final shown = state.roster.take(5).toList();
  final extra = game.rosterCount - shown.length;
  return DabblerHeadcount(
    avatars: shown.isEmpty && extra <= 0
        ? null
        : DabblerAvatarGroup(
            people: [
              for (final p in shown) _seedFor(p.avatarUrl, p.displayName),
            ],
            imageUrls: [for (final p in shown) _photoFor(p.avatarUrl)],
            overflow: extra > 0 ? extra : 0,
          ),
    // KAN-1074 D3: one string with placeholders, so RTL keeps its order.
    headline: l.gd_players_in(game.rosterCount, game.capacity),
    caption: game.isFull ? l.gd_full : l.gd_spots_left(game.spotsLeft),
    progress: game.capacity > 0 ? game.rosterCount / game.capacity : 0,
    critical: game.isFull,
  );
}

/// The four fact tiles (`:93-110`): when, how long, what it costs, the level.
Widget gameFactTiles(BuildContext context, GameView game) {
  final l = AppLocalizations.of(context);
  final tier = gamesSkillTierFor(game.minSkill, game.maxSkill);
  final mins = game.endAt.difference(game.startAt).inMinutes;
  final hasSkill = game.minSkill != null && game.maxSkill != null;
  Widget glyph(String name) => DabblerIcon(name, size: DabblerSizing.iconSm);
  return DabblerStatGrid(
    rowExtent: DabblerStatGrid.detailsRowHeight,
    children: [
      DabblerStatTile(
        size: DabblerStatTileSize.detail,
        tone: DabblerStatTileTone.amber,
        icon: glyph('clock'),
        value: gameClock(context, game.startAt),
        label: gameDay(context, game.startAt),
        fitValue: true,
      ),
      DabblerStatTile(
        size: DabblerStatTileSize.detail,
        tone: DabblerStatTileTone.info,
        icon: glyph('timer'),
        value: gameDuration(l, mins),
        label: l.gd_until(gameClock(context, game.endAt)),
        fitValue: true,
      ),
      DabblerStatTile(
        size: DabblerStatTileSize.detail,
        tone: DabblerStatTileTone.ink,
        icon: glyph('ticket-2'),
        value: gameEntryText(l, game),
        label: game.isFree ? l.gd_entry_no_fees : l.gd_entry,
        span: hasSkill ? 3 : 6,
        fitValue: true,
      ),
      if (hasSkill)
        DabblerStatTile(
          size: DabblerStatTileSize.detail,
          tone: DabblerStatTileTone.accent,
          icon: glyph('cup'),
          value: tier == null
              ? '${game.minSkill}–${game.maxSkill}'
              : gamesSkillTierLabel(l, tier),
          label: AppLocalizations.of(context).listing_group_skill,
          fitValue: true,
        ),
    ],
  );
}

/// KAN-998: the check-in row, for a player on the roster (not the host). The
/// game's id is its events.id.
Widget? gameCheckInEntry(GameView game, {required bool show}) =>
    show ? CheckInEntry(eventId: game.id) : null;

/// The host card (`:101-114`): avatar, "Hosted by", name — opens the profile.
Widget gameHostCard(BuildContext context, GameView game) {
  final l = AppLocalizations.of(context);
  final name = game.creatorDisplayName ?? game.creatorUsername ?? l.gd_host;
  final creatorProfileId = game.creatorProfileId;
  return DabblerListGroup(
    tone: DabblerListGroupTone.info,
    children: [
      DabblerListRow(
        leading: DabblerAvatar(
          seed: _seedFor(game.creatorAvatarUrl, name),
          imageUrl: _photoFor(game.creatorAvatarUrl),
          size: DabblerAvatarSize.md,
        ),
        overline: l.gd_hosted_by,
        title: name,
        // The view exposes only creator_profile_id (KAN-87): pass it in both
        // the path slot and the profileId query param so downstream consumers
        // that check profileId first resolve correctly.
        onTap: creatorProfileId == null
            ? null
            : () => _openProfile(context, creatorProfileId, creatorProfileId),
      ),
    ],
  );
}

/// One squad member (`:122-133`).
Widget _playerRow(
  BuildContext context, {
  required String name,
  required String? avatarUrl,
  required String userId,
  required String profileId,
  required bool isHost,
  required bool isMe,
  String? tag,
  String? note,
  VoidCallback? onRemove,
}) {
  return DabblerListRow(
    leading: DabblerAvatar(
      seed: _seedFor(avatarUrl, name),
      imageUrl: _photoFor(avatarUrl),
      size: DabblerAvatarSize.sm,
    ),
    title: name,
    subtitle: note ?? (isHost ? AppLocalizations.of(context).gd_host : null),
    trailing: (isMe || tag != null || isHost || onRemove != null)
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isMe)
                DabblerBadge(
                  label: AppLocalizations.of(context).notif_chip_you,
                  status: DabblerColors.of(context).success,
                ),
              if (isMe && (isHost || tag != null))
                const DabblerGap.h(DabblerSpacing.space2),
              if (isHost)
                DabblerBadge(label: AppLocalizations.of(context).gd_host),
              if (!isHost && tag != null)
                DabblerBadge(label: tag, tone: DabblerBadgeTone.withIcon),
              if (onRemove != null) ...[
                const DabblerGap.h(DabblerSpacing.space3),
                DabblerButton.icon(
                  icon: 'trash',
                  semanticLabel: AppLocalizations.of(
                    context,
                  ).gd_remove_player(name),
                  tone: DabblerButtonTone.neutral,
                  size: DabblerButtonSize.small,
                  onPressed: onRemove,
                ),
              ],
            ],
          )
        : null,
    onTap: () => _openProfile(context, userId, profileId),
  );
}

/// The squad (`:116-148`): the players, and the open spots after them. For the
/// host, the pending join requests come first.
List<Widget> gameSquadSections(
  BuildContext context, {
  required GameViewState state,
  required GameViewController ctrl,
  required Key sectionKey,
  required Future<void> Function(GameRosterEntry) onRemove,
}) {
  final l = AppLocalizations.of(context);
  final roster = state.roster;
  final waitlist = state.waitlist;
  final game = state.game!;
  // Pending join requests are host-managed; RLS only returns the full list to
  // the host, but gate on isHost anyway so a requester viewing their own row
  // never sees approve / deny controls.
  final requests = ctrl.isHost
      ? state.pendingRequests
      : const <GameJoinRequestEntry>[];
  // The creator can drop players from upcoming games (never themselves).
  final canManagePlayers =
      ctrl.isHost && !game.isCancelled && game.endAt.isAfter(DateTime.now());

  return [
    if (requests.isNotEmpty)
      DabblerSection(
        style: DabblerSectionStyle.label,
        title: l.gd_join_requests(requests.length),
        children: [
          DabblerListGroup(
            children: [
              for (final r in requests)
                DabblerListRow(
                  leading: DabblerAvatar(
                    seed: _seedFor(r.avatarUrl, r.displayName),
                    imageUrl: _photoFor(r.avatarUrl),
                    size: DabblerAvatarSize.sm,
                  ),
                  title: r.displayName,
                  subtitle: l.gd_wants_to_join,
                  // Avatar + name open the requester's profile so the host
                  // can vet them before deciding.
                  onTap: () => _openProfile(context, r.userId, r.profileId),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DabblerButton.icon(
                        icon: 'tick-circle',
                        semanticLabel: l.gd_approve(r.displayName),
                        tone: DabblerButtonTone.primary,
                        size: DabblerButtonSize.small,
                        disabled: state.isActing,
                        onPressed: state.isActing
                            ? null
                            : () => ctrl.decideJoinRequest(r.id, true),
                      ),
                      const DabblerGap.h(DabblerSpacing.space3),
                      DabblerButton.icon(
                        icon: 'close-circle',
                        semanticLabel: l.gd_deny(r.displayName),
                        tone: DabblerButtonTone.neutral,
                        size: DabblerButtonSize.small,
                        disabled: state.isActing,
                        onPressed: state.isActing
                            ? null
                            : () => ctrl.decideJoinRequest(r.id, false),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    KeyedSubtree(
      key: sectionKey,
      child: DabblerSection(
        style: DabblerSectionStyle.label,
        title: AppLocalizations.of(context).composer_vis_squad,
        children: [
          if (roster.isEmpty && state.rosterError != null)
            LoadError(
              error: state.rosterError,
              title: l.gd_players_failed,
              size: DabblerEmptyStateSize.inline,
              onRetry: ctrl.refresh,
            )
          else if (roster.isEmpty && waitlist.isEmpty && game.spotsLeft == 0)
            DabblerEmptyState(title: l.gd_no_players)
          else
            DabblerListGroup(
              children: [
                for (final p in roster)
                  _playerRow(
                    context,
                    name: p.displayName,
                    avatarUrl: p.avatarUrl,
                    userId: p.userId,
                    profileId: p.profileId,
                    isHost: p.isHost,
                    isMe: p.userId == ctrl.currentUserId,
                    onRemove: canManagePlayers && !p.isHost && !state.isActing
                        ? () => onRemove(p)
                        : null,
                  ),
                if (game.spotsLeft > 0)
                  DabblerListRow(
                    leading: const DabblerIconTile.named(
                      'add',
                      tone: DabblerIconTileTone.amber,
                      size: DabblerSizing.iconXl,
                    ),
                    title: l.gd_open_spots(game.spotsLeft),
                  ),
              ],
            ),
        ],
      ),
    ),
    if (waitlist.isNotEmpty)
      DabblerSection(
        style: DabblerSectionStyle.label,
        title: AppLocalizations.of(context).game_waitlist,
        children: [
          DabblerListGroup(
            children: [
              for (final w in waitlist)
                _playerRow(
                  context,
                  name: w.displayName,
                  avatarUrl: w.avatarUrl,
                  userId: w.userId,
                  profileId: w.profileId,
                  isHost: false,
                  isMe: w.userId == ctrl.currentUserId,
                  tag: '#${w.position}',
                  note: l.gd_waitlisted,
                ),
            ],
          ),
        ],
      ),
  ];
}

/// Where it is played (`:150-168`): the space and the venue, and the area.
Widget? gameWhereSection(BuildContext context, GameView game) {
  final title = [
    game.venueSpaceName,
    game.venueName,
  ].whereType<String>().join(', ');
  if (title.isEmpty && game.areaName == null) return null;
  return DabblerSection(
    style: DabblerSectionStyle.label,
    title: AppLocalizations.of(context).gd_where,
    children: [
      DabblerListGroup(
        children: [
          DabblerListRow(
            title: title.isEmpty ? game.areaName! : title,
            subtitle: title.isEmpty ? null : game.areaName,
          ),
        ],
      ),
    ],
  );
}

/// KAN-1002 (W2-F5): the lifecycle card; the server's is_organiser gates the controls.
/// QA KAN-1090: a cancelled game already carries its Cancelled badge, so the
/// lifecycle card ("Scheduled until …") is left out.
Widget gameLifecycleCard(GameView game) => game.isCancelled
    ? const SizedBox.shrink()
    : EventLifecycleCard(eventId: game.id);

/// The "Leave game?" confirm; true when the player confirms.
Future<bool> confirmLeaveGame(BuildContext context) async {
  final l = AppLocalizations.of(context);
  final confirmed = await showDabblerDialog<bool>(
    context: context,
    builder: (ctx) => DabblerDialog(
      title: l.game_leave_title,
      description: l.game_leave_body,
      destructive: true,
      onClose: () => Navigator.pop(ctx, false),
      secondaryAction: DabblerDialogAction(
        label: l.composer_cancel,
        onPressed: () => Navigator.pop(ctx, false),
      ),
      primaryAction: DabblerDialogAction(
        label: l.game_leave_confirm,
        onPressed: () => Navigator.pop(ctx, true),
      ),
    ),
  );
  return confirmed == true;
}
