// KAN-1085: the organiser's read-only waitlist on game detail
// (rpc_game_waitlist): position, avatar and name. Nothing for anyone else,
// and nothing while the list is empty.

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
  });

  final String gameId;
  final bool show;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!show) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final async = ref.watch(gameWaitlistProvider(gameId));
    return async.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => DabblerSection(
        key: const ValueKey<String>('game-waitlist'),
        title: l.inv_waitlist_title,
        children: <Widget>[
          DabblerText(
            l.inv_waitlist_failed,
            style: DabblerType.footnote,
            tone: DabblerTextTone.secondary,
          ),
        ],
      ),
      data: (list) {
        if (list.isEmpty) return const SizedBox.shrink();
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
