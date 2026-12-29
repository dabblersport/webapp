import 'package:flutter/widgets.dart';

import 'package:dabbler/l10n/app_localizations.dart';

/// Returns the locale-appropriate label for a persona type.
///
/// The user only ever sees Contributor or Partner (KAN-1084). Legacy values
/// still found in old rows (`player`, `organiser`, `socialiser`, for example
/// in `posts.persona_type_snapshot`) read as Contributor, and the legacy
/// `host` reads as Partner. An empty or null type has no label.
String personaLabel(BuildContext context, String? type) {
  if (type == null || type.isEmpty) return '';
  final l10n = AppLocalizations.of(context);
  return isPartnerPersona(type)
      ? l10n.persona_label_partner
      : l10n.persona_label_contributor;
}

/// True for the Partner persona and its legacy name, `host`.
bool isPartnerPersona(String? type) {
  final t = type?.toLowerCase();
  return t == 'partner' || t == 'host';
}
