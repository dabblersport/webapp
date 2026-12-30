// KAN-1085: the organiser's read-only waitlist on game detail
// (rpc_game_waitlist): position, avatar and name. Nothing for anyone else.
// QA D3: while the game takes a waitlist ([enabled]) an empty list shows the
// section with an empty line; without a waitlist an empty list shows nothing.

import 'package:dabbler/core/errors/error_text.dart';
import 'package:dabbler/widgets/load_error.dart';
import 'package:dabbler/core/utils/avatar_url_resolver.dart';
import 'package:dabbler/features/invites/data/invites_repository.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class GameWaitlistSection extends ConsumerWidget {
  const GameWaitlistSection({
    super.key,
    required this.gameId,
    required this.show,
    this.enabled = false,
  });

  final String gameId;
  final bool show;

  /// The game takes a waitlist (`games.allows_waitlist`).
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!show) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final async = ref.watch(gameWaitlistProvider(gameId));
    return async.when(
      skipError: isConnectionError(async.error),
      loading: () => const SizedBox.shrink(),
      error: (e, _) => DabblerSection(
        key: const ValueKey<String>('game-waitlist'),
        title: l.inv_waitlist_title,
        children: <Widget>[
          LoadError(
            error: e,
            title: l.inv_waitlist_failed,
            size: DabblerEmptyStateSize.inline,
            onRetry: () => ref.invalidate(gameWaitlistProvider(gameId)),
          ),
        ],
      ),
      data: (list) {
        if (list.isEmpty && !enabled) return const SizedBox.shrink();
        if (list.isEmpty) {
          return DabblerSection(
            key: const ValueKey<String>('game-waitlist'),
            title: l.inv_waitlist_title,
            children: <Widget>[
              DabblerText(
                l.inv_waitlist_empty,
                key: const ValueKey<String>('game-waitlist-empty'),
                style: DabblerType.footnote,
                tone: DabblerTextTone.secondary,
              ),
            ],
          );
        }
        return DabblerSection(
          key: const ValueKey<String>('game-waitlist'),
          title: l.inv_waitlist_title,
          subtitle: '${list.length}',
          children: <Widget>[
            DabblerListGroup(
              children: <Widget>[
                for (final w in list)
                  DabblerListRow(
                    key: ValueKey<String>('waitlist-${w.profileId}'),
                    leading: DabblerAvatar(
                      seed: w.displayName ?? w.profileId,
                      imageUrl: avatarImageUrl(w.avatarUrl),
                      size: DabblerAvatarSize.sm,
                    ),
                    title: w.displayName ?? '',
                    trailing: DabblerText(
                      l.inv_waitlist_position(w.position),
                      style: DabblerType.footnote,
                      tone: DabblerTextTone.secondary,
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}
