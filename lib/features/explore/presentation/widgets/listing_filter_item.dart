import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

/// One applied filter in a listing's rail. Its remove glyph is named in the
/// app's language: the design system's own default is English
/// (`Remove <label>`), which a screen reader read out in Arabic (KAN-1101).
DabblerFilterRailItem listingFilterItem(
  AppLocalizations l10n, {
  required String label,
  required VoidCallback onRemove,
}) => DabblerFilterRailItem(
  label: label,
  removeSemanticLabel: l10n.play_remove_filter(label),
  onRemove: onRemove,
);
