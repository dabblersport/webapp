library;

export 'core/providers/locale_provider.dart';
export 'core/providers/locale_account_sync.dart';
export 'core/providers/time_format_provider.dart';
export 'core/services/analytics/analytics_service.dart';
export 'core/services/connectivity_service.dart';
export 'core/offline/cached_read.dart';
export 'core/offline/game_codec.dart';
export 'core/analytics/analytics_helpers.dart';
export 'features/app_boot/providers.dart';
export 'features/attendance/data/attendance_repository.dart';
export 'features/attendance/presentation/check_in_controller.dart';
export 'features/attendance/data/attendance_review_repository.dart';
export 'features/attendance/presentation/attendance_list_controller.dart';
export 'features/attendance/presentation/no_show_controller.dart';
export 'features/lifecycle/data/lifecycle_repository.dart';
export 'features/lifecycle/presentation/lifecycle_controller.dart';
export 'features/ongoing/data/ongoing_repository.dart';
export 'features/ongoing/presentation/ongoing_controller.dart';
export 'features/post_activity/data/post_activity_repository.dart';
export 'features/post_activity/presentation/post_activity_controller.dart';
export 'features/post_activity/presentation/result_approval_controller.dart';
export 'features/app_boot/schema_guard.dart';
export 'features/app_boot/min_build/min_build_providers.dart';
export 'features/app_boot/min_build/min_build_repository.dart';
export 'features/app_boot/min_build/min_build_gate.dart';
export 'features/profile/presentation/providers/sport_profile_view_provider.dart';
export 'features/profile/providers.dart';
export 'features/profile/presentation/providers/sport_profiles_providers.dart';
export 'features/profile/presentation/providers/partner_profile_provider.dart';
export 'features/profile/presentation/providers/visited_profile_providers.dart';
export 'features/venues/providers.dart';
export 'features/venue_submissions/providers.dart';
export 'core/data/supabase_remote_data_source.dart';
export 'features/social/block_providers.dart';
export 'features/social/circles_providers.dart';
export 'features/social/providers.dart';
export 'features/social/providers/post_providers.dart';
export 'features/social/providers/post_card_reads.dart';
export 'features/social/providers/post_composer_providers.dart';
export 'features/social/presentation/providers/hashtag_follow_providers.dart';
export 'features/social/providers/tab_feed_notifier.dart';
export 'features/social/providers/active_feed_notifier.dart';
export 'features/social/providers/feed_impressions.dart';
export 'features/social/providers/public_activity_providers.dart';
// KAN-962: Home tab tags and the feed scopes they derive.
export 'features/home/presentation/widgets/home_tab_tags.dart'
    show homeTabPicksProvider;
export 'features/home/presentation/providers/home_feed_scopes.dart';
// KAN-852: Home bell → Activity log (merged personal log).
export 'features/activities/presentation/providers/activity_providers.dart'
    show activityLogControllerProvider;
export 'features/venues/presentation/providers/place_providers.dart';
export 'features/location/providers/location_providers.dart';
export 'features/home/presentation/providers/home_providers.dart';

// Onboarding
export 'features/auth_onboarding/presentation/controllers/onboarding_controller.dart';
export 'features/auth_onboarding/data/repositories/onboarding_repository.dart';

// Explore / Nearby
export 'features/explore/providers/nearby_games_providers.dart';
export 'features/explore/providers/feed_providers.dart';

// Games
export 'features/games/providers/game_history_providers.dart';
export 'features/games/providers/games_history_provider.dart';
export 'features/games/data/repositories/game_series_repository.dart';
export 'features/games/data/repositories/game_host_repository.dart';

// News
export 'features/meetups/presentation/providers/meetup_providers.dart';
export 'features/play/presentation/providers/play_upcoming.dart';
export 'features/news/providers/news_providers.dart';
export 'features/news/providers/news_actions_provider.dart';
export 'features/news/providers/news_comments_provider.dart';

// Messaging (KAN-507; repository defaults to the in-memory fake)
export 'features/messaging/presentation/providers/meetup_chat_providers.dart';
export 'features/messaging/presentation/providers/messaging_providers.dart';
export 'features/messaging/presentation/providers/messaging_realtime_providers.dart';

// Classes: the Upcoming row and the history (KAN-1116)
export 'features/classes/presentation/providers/class_history_providers.dart';

// Feedback (Action Area semantic layer)
export 'core/feedback/feedback_center.dart';
export 'core/feedback/feedback_intent.dart';
export 'core/feedback/presentation_context.dart';
export 'features/sports/presentation/providers/sport_overview_providers.dart';
export 'features/bench/presentation/providers/bench_providers.dart';
export 'features/showup_rate/providers/showup_rate_providers.dart';
export 'services/live_activity/live_activity_providers.dart';
export 'features/sports/presentation/providers/my_sports_provider.dart';
export 'features/squads/presentation/squads_providers.dart';
export 'features/squads/data/squad_people_source.dart';
