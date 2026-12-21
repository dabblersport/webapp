import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

import 'package:dabbler/l10n/app_localizations.dart';

/// Asks the author to confirm deleting their own post (KAN-1084).
/// Returns true only when they pressed Delete.
Future<bool> confirmDeletePost(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showDabblerDialog<bool>(
    context: context,
    builder: (ctx) => DabblerDialog(
      title: l10n.post_delete_confirm_title,
      description: l10n.post_delete_confirm_body,
      destructive: true,
      onClose: () => Navigator.pop(ctx, false),
      secondaryAction: DabblerDialogAction(
        label: l10n.composer_cancel,
        onPressed: () => Navigator.pop(ctx, false),
      ),
      primaryAction: DabblerDialogAction(
        label: l10n.post_delete_confirm_action,
        onPressed: () => Navigator.pop(ctx, true),
      ),
    ),
  );
  return confirmed == true;
}
