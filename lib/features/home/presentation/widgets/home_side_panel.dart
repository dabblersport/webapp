import 'package:dabbler/core/feedback/shell_action_area_host.dart';
import 'package:dabbler/features/classes/presentation/providers/class_history_providers.dart';
import 'package:dabbler/features/classes/presentation/providers/classes_providers.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_upcoming_row.dart';
import 'package:dabbler/features/home/presentation/widgets/home_upcoming.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Whether [HomeSidePanel] has anything to show; without it the panel is not
/// drawn and the feed stays centred. Watch it on a wide window only.
bool watchHomeSidePanelHasItems(WidgetRef ref) {
  final classes = ref.watch(classMyUpcomingProvider).valueOrNull;
  final games = watchHomeGames(ref);
  return games.isNotEmpty || (classes?.isNotEmpty ?? false);
}

/// Beside the feed on a wide window (Web layout 1, `WEB-LAYOUT.md` §3, type
/// 1): the viewer's upcoming games, which leave the top of the feed for it,
/// and their upcoming classes, both from the providers the Home and Classes
/// tabs already read.
class HomeSidePanel extends ConsumerWidget {
  const HomeSidePanel({super.key, required this.collapsed});

  /// Whether the games stack is folded, shared with the feed's.
  final ValueNotifier<bool> collapsed;

  static const panelKey = ValueKey<String>('home-side-panel');

  /// The nearest classes shown; the rest are on the My classes page.
  static const int maxClasses = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final classes =
        ref.watch(classMyUpcomingProvider).valueOrNull ??
        const <ClassUpcomingItem>[];
    final now = ref.watch(classesNowProvider)();
    return SingleChildScrollView(
      key: panelKey,
      padding: EdgeInsetsDirectional.only(
        top: DabblerSpacing.space4,
        end: DabblerSpacing.space6,
        bottom: DabblerSpacing.space8 + ShellOverlayInset.of(context),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DabblerSpacing.space3,
        children: <Widget>[
          HomeUpcoming(inPanel: true, collapsed: collapsed),
          if (classes.isNotEmpty)
            DabblerText(l.nav_classes, style: DabblerType.displayLabel),
          for (final (i, item) in classes.take(maxClasses).indexed)
            ClassUpcomingTile(
              key: ValueKey<String>('home-class-${item.row.classId}'),
              item: item,
              index: i,
              single: true,
              now: now,
            ),
          if (classes.length > maxClasses)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: DabblerTextLink(
                label: l.home_upcoming_see_all(classes.length),
                onPressed: () => context.push(RoutePaths.myClasses),
              ),
            ),
        ],
      ),
    );
  }
}
