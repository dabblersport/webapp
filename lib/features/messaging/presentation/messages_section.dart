import 'package:dabbler/core/navigation/list_detail_section.dart';
import 'package:dabbler/features/messaging/presentation/messages_list_route.dart';
import 'package:dabbler/features/messaging/presentation/providers/messages_list_providers.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/transitions/page_transitions.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// The page of a Messages address: the list and [chat], the open conversation
/// (Web layout 4). Null is the list itself. With messaging off, [enabled]
/// false, it is the one page the address had.
FadeThroughTransitionPage messagesSectionPage(
  GoRouterState state, {
  Widget? chat,
  required bool enabled,
}) => FadeThroughTransitionPage(
  key: sectionPageKey(state, messagesListRoutePath),
  pageType: DabblerPageType.listAndDetail,
  child: _MessagesSection(state: state, chat: chat, enabled: enabled),
);

class _MessagesSection extends ConsumerWidget {
  const _MessagesSection({
    required this.state,
    required this.chat,
    required this.enabled,
  });

  final GoRouterState state;
  final Widget? chat;
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!enabled) return chat ?? const MessagesListRouteBody();
    ref.read(chatBesideListProvider).value = DabblerWindowSize.of(
      context,
    ).isWide;
    return ListDetailSection(
      root: messagesListRoutePath,
      location: state.uri.toString(),
      extra: state.extra,
      holds: isMessagesPath,
      list: const MessagesListRouteBody(),
      detail: chat == null
          ? null
          : KeyedSubtree(key: ValueKey<String>(state.uri.path), child: chat!),
      emptyDetail: const _NoChatOpen(),
    );
  }
}

class _NoChatOpen extends StatelessWidget {
  const _NoChatOpen();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DabblerPage(
      body: Center(
        child: DabblerEmptyState(
          icon: 'messages-2',
          title: l10n.messaging_none_open_title,
          text: l10n.messaging_none_open_text,
          size: DabblerEmptyStateSize.page,
        ),
      ),
    );
  }
}
