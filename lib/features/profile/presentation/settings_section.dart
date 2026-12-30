import 'package:dabbler/core/navigation/list_detail_section.dart';
import 'package:dabbler/features/profile/presentation/screens/settings/settings_screen.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/transitions/page_transitions.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// The page of a Settings address: the menu and [item], the page it opens
/// (Web layout 4). Null is the menu itself.
SharedAxisTransitionPage settingsSectionPage(
  GoRouterState state, [
  Widget? item,
  bool tabOnPhoneBack = false,
]) => SharedAxisTransitionPage(
  key: sectionPageKey(state, '/settings'),
  pageType: DabblerPageType.listAndDetail,
  child: ListDetailSection(
    root: '/settings',
    location: state.uri.toString(),
    extra: state.extra,
    holds: isSettingsPath,
    tabOnPhoneBack: tabOnPhoneBack,
    list: const SettingsScreen(),
    detail: item == null
        ? null
        : KeyedSubtree(key: ValueKey<String>('${state.uri}'), child: item),
    emptyDetail: const _NoSettingOpen(),
  ),
  type: SharedAxisType.horizontal,
);

class _NoSettingOpen extends StatelessWidget {
  const _NoSettingOpen();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DabblerPage(
      body: Center(
        child: DabblerEmptyState(
          icon: 'setting-2',
          title: l10n.settings_none_open_title,
          text: l10n.settings_none_open_text,
          size: DabblerEmptyStateSize.page,
        ),
      ),
    );
  }
}
