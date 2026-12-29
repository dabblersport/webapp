import 'package:dabbler_design_system/dabbler_design_system.dart';

import 'package:dabbler/features/messaging/presentation/view_models/game_chat_view_state.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';

/// The top bar title of a chat opened by conversation id (KAN-1093): the
/// class, course or meetup title, else the generic chat title.
String groupThreadTitle(AppLocalizations l10n, GroupThreadInfo? group) {
  final title = group?.title?.trim();
  return (title == null || title.isEmpty) ? l10n.messaging_chat_title : title;
}

/// The detail screen a class or course chat links to; null for a meetup (its
/// own chat route carries that link) or a row without an id.
String? groupThreadDetailPath(GroupThreadInfo? group) {
  final id = group?.entityId;
  if (group == null || id == null || id.isEmpty) return null;
  return switch (group.kind) {
    GroupThreadKind.classChat => RoutePaths.classDetail(id),
    GroupThreadKind.courseChat => RoutePaths.courseDetail(id),
    GroupThreadKind.game || GroupThreadKind.meetup => null,
  };
}

/// The header action that opens the class or course detail screen; null
/// when there is nothing to open.
DabblerNavigationAction? groupThreadDetailsAction(
  AppLocalizations l10n,
  GroupThreadInfo? group,
  void Function(String path) open,
) {
  final path = groupThreadDetailPath(group);
  if (group == null || path == null) return null;
  return DabblerNavigationAction(
    icon: 'info-circle',
    label: switch (group.kind) {
      GroupThreadKind.courseChat => l10n.messaging_course_chat_details,
      _ => l10n.messaging_class_chat_details,
    },
    onPressed: () => open(path),
  );
}

/// Whether [group] is a class or course chat (for its closed-chat notice).
bool groupThreadIsClass(GroupThreadInfo? group) =>
    group?.kind == GroupThreadKind.classChat ||
    group?.kind == GroupThreadKind.courseChat;
