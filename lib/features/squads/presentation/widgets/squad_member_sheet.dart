// KAN-1065: a captain's options for one roster entry: make / remove captain
// (founder only) and remove from the squad. Closes with the chosen action.

import 'package:dabbler/features/squads/domain/squad_view.dart';
import 'package:dabbler/features/squads/presentation/widgets/squad_common.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

enum SquadMemberAction { makeCaptain, removeCaptain, remove }

Future<SquadMemberAction?> showSquadMemberSheet({
  required BuildContext context,
  required SquadRosterEntry entry,
  required bool canSetCaptain,
}) {
  final l = AppLocalizations.of(context);
  return showDabblerSheet<SquadMemberAction>(
    context: context,
    wide: DabblerSheetWide.menu,
    title: squadPersonName(l, entry.person),
    detent: DabblerSheetDetent.content,
    builder: (sheetContext) => DabblerSheetBody(
      children: [
        if (canSetCaptain)
          DabblerButton(
            key: const ValueKey<String>('squad-member-captain'),
            label: entry.isCaptain
                ? l.squads_remove_captain
                : l.squads_make_captain,
            tone: DabblerButtonTone.secondary,
            fullWidth: true,
            onPressed: () => Navigator.of(sheetContext).pop(
              entry.isCaptain
                  ? SquadMemberAction.removeCaptain
                  : SquadMemberAction.makeCaptain,
            ),
          ),
        if (canSetCaptain) const DabblerGap.v(DabblerSpacing.space3),
        DabblerButton(
          key: const ValueKey<String>('squad-member-remove'),
          label: l.squads_remove_member,
          tone: DabblerButtonTone.destructive,
          fullWidth: true,
          onPressed: () =>
              Navigator.of(sheetContext).pop(SquadMemberAction.remove),
        ),
      ],
    ),
  );
}
