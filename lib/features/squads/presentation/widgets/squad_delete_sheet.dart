// KAN-1075 D19: confirms deleting a squad whose founder is its only member.
// Closes with true when the founder confirms.

import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

Future<bool?> showSquadDeleteSheet({required BuildContext context}) {
  final l = AppLocalizations.of(context);
  return showDabblerSheet<bool>(
    context: context,
    title: l.squads_delete_confirm_title,
    detent: DabblerSheetDetent.content,
    builder: (sheetContext) => DabblerSheetBody(
      children: [
        DabblerText(
          l.squads_delete_confirm_body,
          style: DabblerType.subheadline,
        ),
        const DabblerGap.v(DabblerSpacing.space4),
        DabblerButton(
          key: const ValueKey<String>('squad-delete-confirm'),
          label: l.squads_delete,
          tone: DabblerButtonTone.destructive,
          fullWidth: true,
          onPressed: () => Navigator.of(sheetContext).pop(true),
        ),
      ],
    ),
  );
}
