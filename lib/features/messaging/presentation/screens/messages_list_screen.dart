import 'package:dabbler/widgets/load_error.dart';
import 'package:dabbler/features/messaging/presentation/meetup_chat_route.dart';
import 'package:dabbler/core/navigation/list_detail_section.dart';
import 'package:dabbler/core/utils/clock_format.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:timeago/timeago.dart' as timeago;

import 'package:dabbler/core/fp/result.dart';
import 'package:dabbler/features/classes/domain/class_zone.dart';
import 'package:dabbler/features/messaging/domain/models/my_conversation.dart';
import 'package:dabbler/features/messaging/presentation/game_chat_route.dart';
import 'package:dabbler/features/messaging/presentation/messages_list_route.dart';
import 'package:dabbler/features/messaging/presentation/providers/messages_list_providers.dart';
import 'package:dabbler/features/messaging/presentation/providers/messaging_providers.dart';
import 'package:dabbler/features/messaging/presentation/widgets/messages_list_dm_row.dart';
import 'package:dabbler/features/messaging/presentation/widgets/messages_list_meetup_row.dart';
import 'package:dabbler/features/profile/presentation/screens/settings/header_collapse.dart';
import 'package:dabbler/l10n/app_localizations.dart';

/// The Messages list (KAN-549, KAN-562): the user's game chats and direct
/// messages in the server's order (newest activity first). A game row opens
/// the game chat; a DM row ([MessagesListDmRow]) shows the other person's
/// name and avatar and opens [messagesListDmRouteName]. Built from DS parts
/// only.
///
/// A row shows the game name, a sport mark, the game's date and time, the
/// relative last-activity time and the state as a quiet label. It shows NO
/// unread count, preview or sender name. States: loading (skeleton rows),
/// empty, error with Retry, populated. No Realtime: loads on open and Retry.
///
/// KAN-601: the header follows Settings and Profile. A tinted title hero
/// scrolls away with the list and the pinned bar takes over (title shown,
/// tint dropped) once the hero's measured height is passed, with hysteresis.
/// The tint is the `surfaceHeaderMessages` token, never a literal.
class MessagesListScreen extends ConsumerStatefulWidget {
  const MessagesListScreen({super.key});

  static const listKey = ValueKey<String>('messages-list');
  static const loadingKey = ValueKey<String>('messages-list-loading');
  static const emptyKey = ValueKey<String>('messages-list-empty');
  static const errorKey = ValueKey<String>('messages-list-error');

  static ValueKey<String> rowKey(String gameId) =>
      ValueKey<String>('messages-list-row-$gameId');

  static ValueKey<String> dmRowKey(String conversationId) =>
      ValueKey<String>('messages-list-dm-row-$conversationId');

  static ValueKey<String> meetupRowKey(String conversationId) =>
      ValueKey<String>('messages-list-meetup-row-$conversationId');

  static ValueKey<String> classRowKey(String conversationId) =>
      ValueKey<String>('messages-list-class-row-$conversationId');

  @override
  ConsumerState<MessagesListScreen> createState() => _MessagesListScreenState();
}

class _MessagesListScreenState extends ConsumerState<MessagesListScreen> {
  late final ScrollController _scroll = ScrollController(
    initialScrollOffset: sectionListOffset(context),
  );
  late final HeaderCollapseController _collapse;

  @override
  void initState() {
    super.initState();
    _collapse = HeaderCollapseController(_scroll);
  }

  @override
  void dispose() {
    _collapse.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Opens a conversation: beside the list on a wide window, in its place on a
  /// medium one, as a page on a phone.
  void _open(
    BuildContext context,
    String route,
    Map<String, String> parameters, [
    Object? extra,
  ]) => openInSection(
    context,
    context.namedLocation(route, pathParameters: parameters),
    extra: extra,
    push: () =>
        context.pushNamed(route, pathParameters: parameters, extra: extra),
  );

  /// Whether [c] is the conversation open beside the list, whichever of its
  /// addresses it was opened by.
  bool _isOpen(BuildContext context, MyConversation c) {
    final path = sectionOpenItem(context);
    if (path == null) return false;
    final meetupId = c.meetupId;
    final gameId = c.gameId;
    return path == '$messagesListRoutePath/thread/${c.conversationId}' ||
        (gameId != null && path == '$messagesListRoutePath/game/$gameId') ||
        (meetupId != null && path == meetupChatLocation(meetupId));
  }

  Widget _hero(BuildContext context, AppLocalizations l10n) => MeasuredHeader(
    onHeight: _collapse.measure,
    child: DabblerSettingsHeader(
      title: l10n.messaging_list_title,
      tint: DabblerColors.of(context).surfaceHeaderMessages,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(messagesListProvider);
    final result = async.valueOrNull;
    final Widget body;
    if (result == null || async.isLoading) {
      body = ListView(
        controller: _scroll,
        // The top bar already pads the status bar; the default MediaQuery
        // inset would open a page-ground band above the hero.
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          _hero(context, l10n),
          _MessagesListSkeleton(
            key: MessagesListScreen.loadingKey,
            semanticLabel: l10n.messaging_list_loading,
          ),
        ],
      );
    } else if (result is Ok<List<MyConversation>, Object>) {
      final chats = result.requireValue;
      body = chats.isEmpty
          ? ListView(
              controller: _scroll,
              // The top bar already pads the status bar; the default MediaQuery
              // inset would open a page-ground band above the hero.
              padding: EdgeInsets.zero,
              children: [
                _hero(context, l10n),
                DabblerEmptyState(
                  key: MessagesListScreen.emptyKey,
                  icon: 'messages',
                  title: l10n.messaging_list_empty_dm_title,
                  text: l10n.messaging_list_empty_dm_body,
                  size: DabblerEmptyStateSize.page,
                ),
              ],
            )
          : _list(context, l10n, chats);
    } else {
      body = ListView(
        controller: _scroll,
        // The top bar already pads the status bar; the default MediaQuery
        // inset would open a page-ground band above the hero.
        padding: EdgeInsets.zero,
        children: [
          _hero(context, l10n),
          LoadError(
            error: result.fold((e) => e, (_) => null),
            key: MessagesListScreen.errorKey,
            title: l10n.messaging_list_error_title,
            text: l10n.messaging_list_error_body,
            retryLabel: l10n.messaging_list_error_retry,
            onRetry: () => ref.invalidate(messagesListProvider),
          ),
        ],
      );
    }
    return ListenableBuilder(
      listenable: _collapse,
      builder: (context, _) => DabblerPage(
        topBar: DabblerNavigationTopBar.titled(
          title: l10n.messaging_list_title,
          backLabel: l10n.auth_back,
          onBack: sectionBack(
            context,
            () => context.canPop() ? context.pop() : null,
          ),
          scrollController: _scroll,
          titleRevealOffset: _collapse.revealOffset,
          heroTint: true,
          heroTone: DabblerNavigationHeroTone.messages,
        ),
        body: body,
      ),
    );
  }

  Widget _list(
    BuildContext context,
    AppLocalizations l10n,
    List<MyConversation> chats,
  ) {
    final locale = Localizations.localeOf(context).languageCode;
    final now = ref.watch(messagingClockProvider)();
    return ListView.builder(
      key: MessagesListScreen.listKey,
      controller: _scroll,
      // The top bar already pads the status bar; the default MediaQuery
      // inset would open a page-ground band above the hero.
      padding: EdgeInsets.zero,
      itemCount: chats.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) return _hero(context, l10n);
        final i = index - 1;
        final c = chats[i];
        if (c.isDm) {
          return _dmRow(context, l10n, c, now, locale, i < chats.length - 1);
        }
        if (c.isClassOrCourse) {
          return _classRow(context, l10n, c, now, locale, i < chats.length - 1);
        }
        if (c.isMeetup) {
          final time = messagesListGameTime(
            c.startAt,
            locale,
            use24h: use24HourClock(context),
          );
          return MessagesListMeetupRow(
            key: MessagesListScreen.meetupRowKey(c.conversationId),
            title: messagesListTitle(l10n, c),
            seed: c.conversationId,
            timestamp: messagesListRelative(c.lastActivityAt, now, locale),
            kindLabel: time == null
                ? l10n.messaging_meetup_mark_label
                : l10n.messaging_meetup_kind_time(time),
            stateLabel: messagesListStateLabel(l10n, c.state),
            divider: i < chats.length - 1,
            // KAN-559: the shared chat by conversation id, as a DM row opens.
            selected: _isOpen(context, c),
            onTap: () => _open(context, messagesListDmRouteName, {
              messagesListDmRouteParam: c.conversationId,
            }),
          );
        }
        final gameId = c.gameId ?? '';
        return DabblerConversationRow(
          key: MessagesListScreen.rowKey(gameId),
          kind: DabblerConversationKind.game,
          sport: messagesListSport(c.sport),
          seed: gameId,
          title: messagesListTitle(l10n, c),
          timestamp: messagesListRelative(c.lastActivityAt, now, locale),
          kindLabel: messagesListGameTime(
            c.startAt,
            locale,
            use24h: use24HourClock(context),
          ),
          state: DabblerConversationState(
            label: messagesListStateLabel(l10n, c.state),
          ),
          divider: i < chats.length - 1,
          selected: _isOpen(context, c),
          onTap: () =>
              _open(context, gameChatRouteName, {'gameId': gameId}, c.endAt),
        );
      },
    );
  }

  /// KAN-1093: a class or course chat, shown like a meetup row (title, sport,
  /// start time); it opens the shared chat by conversation id.
  Widget _classRow(
    BuildContext context,
    AppLocalizations l10n,
    MyConversation c,
    DateTime now,
    String locale,
    bool divider,
  ) {
    final time =
        messagesListClassTime(
          c.startAt,
          locale,
          use24h: use24HourClock(context),
        ) ??
        '';
    final isCourse = c.kind == MyConversationKind.courseChat;
    final mark = isCourse ? l10n.classes_tag_course : l10n.classes_tag_class;
    return DabblerConversationRow(
      key: MessagesListScreen.classRowKey(c.conversationId),
      kind: DabblerConversationKind.game,
      sport: messagesListSport(c.sport),
      seed: c.conversationId,
      title: messagesListTitle(l10n, c),
      timestamp: messagesListRelative(c.lastActivityAt, now, locale),
      kindLabel: time.isEmpty
          ? mark
          : isCourse
          ? l10n.messaging_course_kind_time(time)
          : l10n.messaging_class_kind_time(time),
      state: DabblerConversationState(
        label: messagesListStateLabel(l10n, c.state),
      ),
      divider: divider,
      selected: _isOpen(context, c),
      onTap: () => _open(context, messagesListDmRouteName, {
        messagesListDmRouteParam: c.conversationId,
      }),
    );
  }

  Widget _dmRow(
    BuildContext context,
    AppLocalizations l10n,
    MyConversation c,
    DateTime now,
    String locale,
    bool divider,
  ) {
    final avatar = messagesListDmAvatar(
      c.counterpartAvatar,
      c.counterpartUserId ?? c.conversationId,
    );
    return MessagesListDmRow(
      key: MessagesListScreen.dmRowKey(c.conversationId),
      name: messagesListDmName(l10n, c),
      avatarSeed: avatar.seed,
      timestamp: messagesListRelative(c.lastActivityAt, now, locale),
      kindLabel: l10n.messaging_dm_kind_label,
      mutedLabel: l10n.messaging_dm_muted_label,
      muted: c.muted,
      readOnlyLabel: c.isDmReadOnly ? l10n.messaging_dm_read_only_label : null,
      divider: divider,
      selected: _isOpen(context, c),
      onTap: () => _open(context, messagesListDmRouteName, {
        messagesListDmRouteParam: c.conversationId,
      }),
    );
  }
}

/// A DM row's name: the counterpart's public name, else "Dabbler user".
String messagesListDmName(AppLocalizations l10n, MyConversation c) {
  final name = c.counterpartName?.trim();
  return (name == null || name.isEmpty)
      ? l10n.messaging_dm_fallback_name
      : name;
}

/// The DS sport for the RPC's sport name (`sports.name_en`, e.g.
/// `Table Tennis`); null when the system has no such sport.
DabblerSport? messagesListSport(String? name) {
  if (name == null) return null;
  final key = name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '-');
  return key.isEmpty ? null : DabblerSport.fromKey(key);
}

/// The row title: the game's title, else one built from the sport name, else
/// the unknown-sport fallback.
String messagesListTitle(AppLocalizations l10n, MyConversation c) {
  final title = c.title?.trim();
  if (title != null && title.isNotEmpty) return title;
  final sport = c.sport?.trim();
  if (sport != null && sport.isNotEmpty) {
    return l10n.messaging_list_fallback_title(sport);
  }
  return l10n.messaging_list_fallback_unknown_sport;
}

String messagesListStateLabel(
  AppLocalizations l10n,
  MyConversationState state,
) => switch (state) {
  MyConversationState.send => l10n.messaging_list_state_send,
  MyConversationState.readOnly => l10n.messaging_list_state_read_only,
  MyConversationState.left => l10n.messaging_list_state_left,
};

/// The game's local date and time, e.g. `Thu, Oct 16 7:30 PM`; empty when
/// unknown.
String? messagesListGameTime(
  DateTime? start,
  String locale, {
  bool use24h = false,
}) => start == null
    ? null
    : DateFormat.MMMEd(locale).addClock(use24h: use24h).format(start.toLocal());

/// A class or course session's date and time on the class's own clock
/// ([ClassZone.current], the zone Classes shows), not the device's, so the
/// Messages row and the class screens agree (KAN-1102); null when unknown.
String? messagesListClassTime(
  DateTime? start,
  String locale, {
  bool use24h = false,
}) => start == null
    ? null
    : DateFormat.MMMEd(
        locale,
      ).addClock(use24h: use24h).format(ClassZone.current.wall(start));

bool _arRegistered = false;

/// The relative last-activity time (`5 minutes ago`), localized; empty when
/// unknown.
String messagesListRelative(DateTime? at, DateTime now, String locale) {
  if (at == null) return '';
  if (!_arRegistered) {
    timeago.setLocaleMessages('ar', timeago.ArMessages());
    _arRegistered = true;
  }
  return timeago.format(at, locale: locale == 'ar' ? 'ar' : 'en', clock: now);
}

/// Skeleton rows shaped like conversation rows: a DS circle for the avatar
/// and DS text bars, with directional insets so it mirrors in RTL.
class _MessagesListSkeleton extends StatelessWidget {
  const _MessagesListSkeleton({super.key, required this.semanticLabel});

  final String semanticLabel;

  static const int _rows = 6;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: semanticLabel,
    child: ExcludeSemantics(
      child: Column(
        children: [
          for (var i = 0; i < _rows; i++)
            const Padding(
              padding: EdgeInsetsDirectional.symmetric(
                horizontal: DabblerConversationRow.paddingInline,
                vertical: DabblerConversationRow.paddingBlock,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DabblerSkeleton.circle(
                    width: DabblerConversationRow.avatarSize,
                  ),
                  SizedBox(width: DabblerSpacing.space4),
                  Expanded(child: DabblerSkeleton.text(lines: 3)),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}
