import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';

/// "Cancelled" on a history card.
DabblerListingTag historyCancelledTag(AppLocalizations l) => DabblerListingTag(
  label: l.history_cancelled,
  tone: DabblerListingTagTone.error,
);

/// "Completed" on a history card.
DabblerListingTag historyCompletedTag(AppLocalizations l) => DabblerListingTag(
  label: l.history_completed,
  tone: DabblerListingTagTone.neutral,
);
