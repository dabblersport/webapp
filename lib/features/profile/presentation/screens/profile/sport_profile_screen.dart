import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:dabbler/core/utils/sport_keys.dart';
import 'package:dabbler/features/profile/presentation/models/sport_profile_route_args.dart';
import 'package:dabbler/features/profile/presentation/providers/sport_profile_view_provider.dart';
import 'package:dabbler/features/profile/presentation/widgets/sport_achievements_section.dart';
import 'package:dabbler/features/profile/presentation/widgets/sport_activity_section.dart';
import 'package:dabbler/features/profile/presentation/widgets/sport_game_history_section.dart';
import 'package:dabbler/features/profile/presentation/widgets/sport_preferences_sheet.dart';
import 'package:dabbler/features/profile/presentation/widgets/sport_tracker_section.dart';
import 'package:dabbler/l10n/app_localizations.dart';

/// Sport profile tracker (`Sport Profile v2.dc.html`, KAN-1113).
///
/// The header, the section tabs and the tracker are the frame's. Its
/// "Personal bests" tab has no data source and the design draws nothing under
/// it, so it is not built. Achievements and History keep the app's own
/// sections: the design names those tabs without drawing them.
class SportProfileScreen extends ConsumerStatefulWidget {
  const SportProfileScreen({super.key, required this.args});

  final SportProfileRouteArgs args;

  @override
  ConsumerState<SportProfileScreen> createState() => _SportProfileScreenState();
}

class _SportProfileScreenState extends ConsumerState<SportProfileScreen> {
  static const String _tabTracker = 'tracker';
  static const String _tabAchievements = 'achievements';
  static const String _tabHistory = 'history';

  /// The page column: `max-width` of the app's wide layout.
  static const _column = BoxConstraints(maxWidth: 700);
  static const _gutter = EdgeInsets.symmetric(
    horizontal: DabblerSpacing.space6,
  );

  String _tab = _tabTracker;

  // Drives the top bar's scroll-revealed title.
  final ScrollController _scroll = ScrollController();

  /// The frame's `scrolled`: past 18 the bar shows its title and hairline.
  static const double _revealAt = DabblerSpacing.space6;
  bool _scrolled = false;

  SportProfileRouteArgs get args => widget.args;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final scrolled = _scroll.offset > _revealAt;
      if (scrolled != _scrolled) setState(() => _scrolled = scrolled);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final core = ref.watch(sportProfileCoreProvider(args)).valueOrNull;
    final isOwnProfile =
        Supabase.instance.client.auth.currentUser?.id == args.userId;
    final hasPreferences =
        core?.playerProfile != null || core?.organiserProfile != null;
    final sport = localizedSportName(
      l,
      languageCode: Localizations.localeOf(context).languageCode,
      key: args.sportKey,
      nameEn: args.sportName,
    );

    // The page paints immediately; each section resolves independently so a
    // slow query never blocks the header.
    return DabblerPage(
      topBar: DabblerNavigationTopBar.titled(
        title: sport,
        centerTitle: true,
        scrollController: _scroll,
        titleRevealOffset: _revealAt,
        border: _scrolled,
        backLabel: l.auth_back,
        onBack: () => Navigator.of(context).maybePop(),
        actions: [
          // The owner's own settings; a visitor has nothing behind "more".
          if (isOwnProfile && hasPreferences)
            DabblerNavigationAction(
              // The frame's three-dot triangle.
              icon: 'more-2',
              label: l.meetups_more,
              onPressed: () =>
                  showSportPreferencesSheet(context, args: args, data: core!),
            ),
        ],
      ),
      body: SingleChildScrollView(
        controller: _scroll,
        padding: const EdgeInsets.only(bottom: DabblerSpacing.space8),
        child: Center(
          child: ConstrainedBox(
            constraints: _column,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DabblerSpacing.space5,
              children: [
                Padding(
                  padding: _gutter,
                  child: _Header(sport: sport, data: core),
                ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Padding(
                    padding: _gutter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: DabblerSportTrackerFrame.tabsWidth,
                      ),
                      child: _tabs(l),
                    ),
                  ),
                ),
                ..._tabContent(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tabs(AppLocalizations l) => DabblerTabs(
    variant: DabblerTabsVariant.segmented,
    labelFit: DabblerTabsLabelFit.scroll,
    roomyTrack: true,
    mutedInactive: true,
    label: l.sport_trk_tabs,
    value: _tab,
    onChanged: (id) => setState(() => _tab = id),
    items: [
      DabblerTabItem(id: _tabTracker, label: l.tab_tracker),
      DabblerTabItem(id: _tabAchievements, label: l.notif_chip_achievements),
      DabblerTabItem(id: _tabHistory, label: l.tab_history),
    ],
  );

  List<Widget> _tabContent() => switch (_tab) {
    _tabAchievements => [
      Padding(
        padding: _gutter,
        child: SportAchievementsSection(args: args),
      ),
    ],
    // Shown on every profile; the provider only returns games the viewer is
    // allowed to see.
    _tabHistory => [
      Padding(
        padding: _gutter,
        child: SportGameHistorySection(args: args),
      ),
      Padding(
        padding: _gutter,
        child: SportActivitySection(args: args),
      ),
    ],
    _ => [
      SportTrackerSection(
        args: args,
        onSeeAll: () => setState(() => _tab = _tabHistory),
      ),
    ],
  };
}

class _Header extends StatelessWidget {
  const _Header({required this.sport, required this.data});

  final String sport;
  final SportProfileCoreData? data;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // 0 means the level has not been worked out yet, not a level of zero.
    final level = data?.playerProfile?.overallLevel ?? 0;
    final tier = data?.playerTier;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: DabblerSpacing.space3,
      children: [
        DabblerSportTitle(
          name: sport,
          subtitle: level > 0
              ? l.sport_profile_overall_level(sport, level.toStringAsFixed(1))
              : null,
        ),
        if (tier != null)
          DabblerTierPill(
            label: tier.key.toUpperCase(),
            number: data?.tierNumber?.toString(),
          ),
      ],
    );
  }
}
