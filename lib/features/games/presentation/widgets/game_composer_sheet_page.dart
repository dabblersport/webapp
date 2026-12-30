import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler/utils/transitions/app_sheet_route.dart';
import 'package:dabbler/utils/transitions/page_transitions.dart' show TypedPage;
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Closes the routed composer. Reached directly (a cold load of
/// `/create-game`, a bookmark, a reload) it is the only route and `maybePop`
/// does nothing, so it goes home instead (KAN-1094, as Step 0 does).
void closeComposerRoute<T>(BuildContext context, [T? result]) {
  final navigator = Navigator.of(context);
  final router = GoRouter.maybeOf(context);
  if (navigator.canPop() || router == null) {
    navigator.pop<T>(result);
  } else {
    router.go(RoutePaths.home);
  }
}

/// The Create game routes' page (KAN-472, Orchestrator ruling D-035): the
/// route presents the composer exactly as Create meet-up's
/// `showMeetupComposerSheet` does — the design-system sheet
/// ([DabblerSheetRoute]) on the page colour, content-sized up to 94%
/// (`sheetP94`, `Home Feed.dc.html:925-927`), over the DS scrim, a scrim tap
/// closing it, with the frame's sticky header: the title in 22/28 display and a
/// small neutral Cancel.
///
/// Only the presentation changes: the go_router route keeps its path, name,
/// redirect and gate; [child] is what the route built before.
class GameComposerSheetPage extends Page<void> implements TypedPage {
  const GameComposerSheetPage({
    super.key,
    required this.child,
    this.editing = false,
  });

  /// The routed composer (with its gate).
  final Widget child;

  /// Titles the sheet "Edit Game" instead of "Create game".
  final bool editing;

  @override
  DabblerPageType get pageType => DabblerPageType.form;

  /// The scrim, Esc and Cancel: off a phone the form asks first.
  static void _cancel(BuildContext context) =>
      DabblerWindowSize.of(context).isPhone
      ? closeComposerRoute<void>(context)
      : Navigator.of(context).maybePop();

  @override
  Route<void> createRoute(BuildContext context) => AppSheetRoute<void>(
    settings: this,
    wide: DabblerSheetWide.form,
    detent: DabblerSheetDetent.content,
    contentMaxFraction: DabblerSheet.contentMaxFractionFull,
    pageBackground: true,
    showCloseButton: false,
    titleWidget: GameComposerSheetTitle(editing: editing),
    onClose: _cancel,
    headerActionBuilder: (sheetContext) =>
        GameComposerCancel(onPressed: () => _cancel(sheetContext)),
    builder: (_) => child,
  );
}

/// The frame's title: `Create game` (or `Edit Game`), display 22/28 ink.
class GameComposerSheetTitle extends StatelessWidget {
  const GameComposerSheetTitle({super.key, this.editing = false});

  final bool editing;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DabblerText(
      editing ? l.game_edit : l.game_create,
      style: DabblerType.title2,
    );
  }
}

/// The frame's small neutral Cancel.
class GameComposerCancel extends StatelessWidget {
  const GameComposerCancel({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => DabblerButton(
    label: AppLocalizations.of(context).composer_cancel,
    tone: DabblerButtonTone.neutral,
    size: DabblerButtonSize.small,
    onPressed: onPressed,
  );
}
