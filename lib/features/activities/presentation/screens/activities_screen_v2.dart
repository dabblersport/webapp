import 'package:dabbler/widgets/load_error.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dabbler/core/services/auth_service.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler/features/activities/presentation/controllers/activity_feed_controller.dart'
    show ActivityFeedState;
import 'package:dabbler/features/activities/presentation/providers/activity_providers.dart';
import 'package:dabbler/features/activities/presentation/widgets/activity_event_card.dart';
import 'package:dabbler/features/activities/data/models/activity_feed_event.dart';
import 'package:dabbler/l10n/app_localizations.dart';

/// **Activities Screen** - RPC-based Activity Feed
///
/// **Features:**
/// - Fetches data exclusively via rpc_get_activity_feed RPC
/// - Period filtering: All, Upcoming, Present, Past
/// - Cursor-based pagination
/// - Analytics tracking for user interactions
/// - Empty states, loading states, and error handling
/// - Future-proof: handles unknown subject types gracefully
///
/// Built from the design system only. No design frame exists for this screen:
/// it keeps its structure (titled bar, category chip rail, time-bucket
/// sections of activity rows) with design-system defaults.
class ActivitiesScreenV2 extends ConsumerStatefulWidget {
  const ActivitiesScreenV2({super.key});

  @override
  ConsumerState<ActivitiesScreenV2> createState() => _ActivitiesScreenV2State();
}

class _ActivitiesScreenV2State extends ConsumerState<ActivitiesScreenV2> {
  final AuthService _authService = AuthService();
  final ScrollController _scrollController = ScrollController();
  bool _hasTrackedTabOpened = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = _authService.getCurrentUser();
      if (user != null) {
        // Load initial activities (all periods)
        ref.read(activityFeedControllerProvider.notifier).loadActivities('all');

        // Track analytics
        _trackTabOpened();
      }
    });

    // Set up scroll listener for pagination
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    // Load more when user scrolls near the bottom (80% of scroll extent)
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.8) {
      final state = ref.read(activityFeedControllerProvider);
      if (!state.isLoadingMore && state.hasMore && state.error == null) {
        ref.read(activityFeedControllerProvider.notifier).loadMore();
      }
    }
  }

  Future<void> _trackTabOpened() async {
    if (_hasTrackedTabOpened) return;
    _hasTrackedTabOpened = true;

    final analytics = ref.read(activityAnalyticsDatasourceProvider);
    await analytics.trackActivityTabOpened(source: 'bottom_nav');
  }

  Future<void> _handleItemTap(ActivityFeedEvent event) async {
    final analytics = ref.read(activityAnalyticsDatasourceProvider);
    await analytics.trackActivityItemClicked(
      subjectType: event.subjectType,
      verb: event.verb,
      timeBucket: event.timeBucket,
    );

    // TODO: Navigate to detail screen based on subject_type and subject_id
    // For now, we just track the analytics
  }

  @override
  Widget build(BuildContext context) {
    final user = _authService.getCurrentUser();
    final l10n = AppLocalizations.of(context);

    return DabblerPageLayout(
      type: DabblerPageType.details,
      topBar: DabblerNavigationTopBar.titled(
        title: l10n.activities_title,
        backLabel: l10n.auth_back,
        onBack: () => context.go('/home'),
      ),
      child: user == null
          ? _buildSignInPrompt(context)
          : DabblerRefresh(
              onRefresh: () async {
                await ref
                    .read(activityFeedControllerProvider.notifier)
                    .refresh();
              },
              child: CustomScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                slivers: [
                  // Category Filter Chips
                  const DabblerGap.sliver(DabblerSpacing.space4),
                  SliverPadding(
                    padding: DabblerInsets.screen,
                    sliver: SliverToBoxAdapter(
                      child: _buildCategoryFilters(context),
                    ),
                  ),
                  // Activities List
                  SliverPadding(
                    padding: DabblerInsets.screen,
                    sliver: _buildActivitiesList(context),
                  ),
                  const DabblerGap.sliver(DabblerSpacing.floatingBarClearance),
                ],
              ),
            ),
    );
  }

  Widget _buildCategoryFilters(BuildContext context) {
    final state = ref.watch(activityFeedControllerProvider);

    final l10n = AppLocalizations.of(context);

    return DabblerChipRail(
      size: DabblerChipSize.small,
      items: [
        for (final value in const <String?>[
          null,
          'Games',
          'Booking',
          'Community',
          'Payment',
          'Rewards',
        ])
          _categoryItem(state, _categoryName(l10n, value), value),
      ],
    );
  }

  String _categoryName(AppLocalizations l10n, String? category) =>
      switch (category) {
        'Games' => l10n.notif_chip_games,
        'Booking' => l10n.activities_filter_booking,
        'Community' => l10n.nav_community,
        'Payment' => l10n.activities_filter_payment,
        'Rewards' => l10n.notif_chip_rewards,
        _ => l10n.notif_chip_all,
      };

  DabblerChipRailItem _categoryItem(
    ActivityFeedState state,
    String name,
    String? value,
  ) {
    final isSelected = state.currentCategory == value;
    // Count activities for this category
    final count = value == null
        ? state.activities.length
        : _getCategoryCount(state.activities, value);
    return DabblerChipRailItem(
      label: name,
      count: count > 0 ? '$count' : null,
      selected: isSelected,
      onTap: () {
        if (!isSelected) {
          ref
              .read(activityFeedControllerProvider.notifier)
              .changeCategory(value);
        }
      },
    );
  }

  int _getCategoryCount(List<ActivityFeedEvent> activities, String category) {
    final categoryMap = {
      'Games': 'game',
      'Booking': 'booking',
      'Community': 'social',
      'Payment': 'payment',
      'Rewards': 'reward',
    };

    final subjectType = categoryMap[category];
    if (subjectType == null) return 0;

    return activities
        .where((activity) => activity.subjectType == subjectType)
        .length;
  }

  Widget _buildActivitiesList(BuildContext context) {
    final state = ref.watch(activityFeedControllerProvider);
    final l10n = AppLocalizations.of(context);

    // Loading state (initial load)
    if (state.isLoading) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(child: DabblerSpinner(label: l10n.activities_loading)),
      );
    }

    // Error state
    if (state.error != null && state.activities.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: _buildErrorState(context, state.error!),
      );
    }

    // Empty state
    if (state.activities.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: _buildEmptyState(context, state.currentPeriod),
      );
    }

    // Get filtered activities based on category
    final filteredActivities = state.filteredActivities;

    // Empty state after filtering
    if (filteredActivities.isEmpty && state.activities.isNotEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: _buildEmptyFilteredState(
          context,
          _categoryName(l10n, state.currentCategory),
        ),
      );
    }

    // Group activities by time_bucket
    final groupedActivities = _groupActivitiesByTimeBucket(filteredActivities);

    // Build list items (one section per time bucket)
    final listItems = <Widget>[];
    for (final entry in groupedActivities.entries) {
      final timeBucket = entry.key;
      final activities = entry.value;

      listItems.add(const DabblerGap.v(DabblerSpacing.space4));
      listItems.add(
        DabblerSection(
          title: _sectionTitle(l10n, timeBucket),
          children: [
            for (final event in activities)
              ActivityEventCard(
                event: event,
                onTap: () => _handleItemTap(event),
              ),
          ],
        ),
      );
    }

    // Add loading more indicator
    if (state.isLoadingMore) {
      listItems.add(
        Center(child: DabblerSpinner(label: l10n.activities_loading_more)),
      );
    }

    // Add "no more items" indicator
    if (!state.hasMore && filteredActivities.isNotEmpty) {
      listItems.add(
        Center(
          child: DabblerText(
            l10n.activities_no_more,
            style: DabblerType.footnote,
            tone: DabblerTextTone.secondary,
          ),
        ),
      );
    }

    // Build list
    return SliverList(
      delegate: SliverChildBuilderDelegate((context, index) {
        if (index < listItems.length) {
          return listItems[index];
        }
        return const SizedBox.shrink();
      }, childCount: listItems.length),
    );
  }

  Map<String, List<ActivityFeedEvent>> _groupActivitiesByTimeBucket(
    List<ActivityFeedEvent> activities,
  ) {
    final grouped = <String, List<ActivityFeedEvent>>{};

    for (final activity in activities) {
      final bucket = activity.timeBucket;
      grouped.putIfAbsent(bucket, () => []).add(activity);
    }

    // Order: upcoming, present, past
    final ordered = <String, List<ActivityFeedEvent>>{};
    if (grouped.containsKey('upcoming')) {
      ordered['upcoming'] = grouped['upcoming']!;
    }
    if (grouped.containsKey('present')) {
      ordered['present'] = grouped['present']!;
    }
    if (grouped.containsKey('past')) {
      ordered['past'] = grouped['past']!;
    }

    return ordered;
  }

  String _sectionTitle(AppLocalizations l10n, String timeBucket) {
    switch (timeBucket) {
      case 'upcoming':
        return l10n.activities_section_upcoming;
      case 'present':
        return l10n.activities_section_present;
      case 'past':
        return l10n.activities_section_past;
      default:
        return timeBucket;
    }
  }

  Widget _buildEmptyState(BuildContext context, String period) {
    final l10n = AppLocalizations.of(context);
    return DabblerEmptyState(
      icon: 'calendar-remove',
      title: l10n.activity_empty_no_activity,
      text: l10n.activities_empty_text,
      size: DabblerEmptyStateSize.page,
      action: period == 'all'
          ? DabblerButton(
              label: l10n.activities_find_games,
              icon: 'search-normal',
              onPressed: () => context.go(RoutePaths.play),
            )
          : null,
    );
  }

  Widget _buildEmptyFilteredState(BuildContext context, String category) {
    final l10n = AppLocalizations.of(context);
    return DabblerEmptyState(
      icon: 'filter-search',
      title: l10n.activities_empty_category(category),
      text: l10n.activities_empty_category_text,
      size: DabblerEmptyStateSize.page,
    );
  }

  Widget _buildErrorState(BuildContext context, Object error) {
    return LoadError(
      error: error,
      title: AppLocalizations.of(context).act_error_title,
      onRetry: () {
        final state = ref.read(activityFeedControllerProvider);
        ref
            .read(activityFeedControllerProvider.notifier)
            .loadActivities(state.currentPeriod);
      },
    );
  }

  Widget _buildSignInPrompt(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: DabblerEmptyState(
        icon: 'user-remove',
        title: l10n.activities_signed_out_title,
        text: l10n.activities_signed_out_text,
        size: DabblerEmptyStateSize.page,
        action: DabblerButton(
          label: l10n.activities_sign_in,
          onPressed: () => context.go(RoutePaths.authWelcome),
        ),
      ),
    );
  }
}
