// Moved verbatim from lib/app/app_router.dart under KAN-124 (P0-3b); the only
// change is the removal of the leading underscore, because a private class
// cannot be reached from a sibling module file.

import 'package:dabbler/core/navigation/back_or_tab.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

/// Placeholder screen for routes that don't have screens implemented yet.
///
/// Built from the design system: a [DabblerPage] with a titled top bar (the
/// back action pops the route) and a [DabblerEmptyState] body.
class PlaceholderScreen extends StatelessWidget {
  final String title;

  const PlaceholderScreen({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return DabblerPageLayout(
      type: DabblerPageType.details,
      topBar: DabblerNavigationTopBar.titled(
        title: title,
        backLabel: AppLocalizations.of(context).auth_back,
        onBack: () => backOrTab(context),
      ),
      child: Center(
        child: DabblerEmptyState(
          icon: 'setting-2',
          title: '$title\nComing Soon',
          action: DabblerButton(
            label: AppLocalizations.of(context).gd_go_back,
            tone: DabblerButtonTone.secondary,
            onPressed: () => backOrTab(context),
          ),
        ),
      ),
    );
  }
}
