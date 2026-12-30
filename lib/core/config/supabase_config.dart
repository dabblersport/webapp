class SupabaseConfig {
  // Storage bucket names
  static const String avatarsBucket = 'Avatar';
  static const String venueImagesBucket = 'venue';
  static const String postMediaBucket = 'post-media';
  static const String dabblerNewsBucket = 'dabbler-news';

  // Table names
  static const String usersTable =
      'profiles'; // Changed from 'users' to 'profiles' to match actual database schema
  static const String venuesTable = 'venues';
  static const String matchesTable = 'matches';
  static const String matchParticipantsTable = 'match_participants';
  static const String matchWaitlistTable = 'match_waitlist';

  // News
  static const String feedPostsView = 'feed_posts';
  static const String publishedNewsTable = 'published_news';

  // Social timeline
  static const String publicActivitiesTable = 'public_activities';

  // RPC function names
  static const String searchMatchesFunction = 'search_matches';
  static const String toggleFavoriteRpc = 'toggle_favorite';

  /// KAN-595 / KAN-957: the Home Active stream, filtered by event type and
  /// city on the server, paged by (event_at, event_type, entity_id).
  static const String activeStreamRpc = 'active_stream';

  /// Per game, how many people the viewer follows are in it (count only).
  static const String gamesFollowingJoinedRpc = 'rpc_games_following_joined';

  /// Messaging (KAN-547/KAN-550): the signed-in user's game chats.
  static const String msgMyConversationsRpc = 'msg_my_conversations';

  /// KAN-1093: opt-in for class and course rows of [msgMyConversationsRpc].
  static const String msgMyConversationsIncludeClassesParam =
      'p_include_classes';

  /// KAN-551: admin-only list of message reports (ids, reason, status, time).
  static const String msgListMessageReportsRpc = 'msg_list_message_reports';

  /// KAN-872: deletes the caller's own events older than the cutoff
  /// (clamped to at least 2 years); returns the number deleted.
  static const String retentionCleanupOwnEventsRpc =
      'retention_cleanup_own_events';

  /// KAN-872: exports the caller's own events with description,
  /// cancellation fields, request_id and roster.
  static const String exportOwnEventsRpc = 'export_own_events';
  static const String getNearbyVenuesFunction = 'get_nearby_venues';
  static const String amenitiesCatalogTable = 'amenities_catalog';

  // Real-time channels
  static const String matchesChannel = 'matches';
  static const String participantsChannel = 'match_participants';

  // Auth settings
  static const bool enableEmailConfirmations = false;
  static const bool enablePhoneConfirmations = true;
  static const int sessionTimeout = 3600; // 1 hour in seconds

  // API settings
  static const int maxRowsPerRequest = 1000;
  static const int defaultPageSize = 20;

  // Cache settings
  static const Duration cacheTimeout = Duration(minutes: 5);
  static const int maxCacheSize = 100; // number of items

  // File upload settings
  static const int maxFileSize = 5 * 1024 * 1024; // 5MB
  static const List<String> allowedImageTypes = ['jpg', 'jpeg', 'png', 'webp'];
  static const List<String> allowedDocumentTypes = ['pdf', 'doc', 'docx'];

  // Validation rules
  static const int minPasswordLength = 8;
  static const int maxTitleLength = 100;
  static const int maxDescriptionLength = 500;
  static const int maxParticipants = 50;
  static const int minParticipants = 2;

  // Error messages
  static const String networkErrorMessage =
      'Network error. Please check your connection.';
  static const String authErrorMessage =
      'Authentication failed. Please try again.';
  static const String permissionErrorMessage =
      'You don\'t have permission to perform this action.';
  static const String validationErrorMessage =
      'Please check your input and try again.';
  static const String serverErrorMessage =
      'Server error. Please try again later.';

  // Success messages
  static const String matchCreatedMessage = 'Match created successfully!';
  static const String matchUpdatedMessage = 'Match updated successfully!';
  static const String matchJoinedMessage = 'Successfully joined the match!';
  static const String matchLeftMessage = 'Left the match successfully.';
  static const String profileUpdatedMessage = 'Profile updated successfully!';

  // Default values
  static const String defaultAvatarUrl =
      'https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?w=150';
  static const String defaultVenueImageUrl =
      'https://images.unsplash.com/photo-1571019613454-1cb2f99b2d8b?w=800';
  static const double defaultRating = 4.5;
  static const List<String> defaultAmenities = ['Parking', 'Equipment'];

  // Sports configuration (KAN-1081: every active sport, by sports.sport_key)
  static const Map<String, List<String>> sportFormats = {
    'football': ['Futsal', 'Competitive', 'Substitutional', 'Association'],
    'basketball': ['3 vs 3', '5 vs 5'],
    'tennis': ['Singles', 'Doubles'],
    'padel': ['Singles', 'Doubles'],
    'squash': ['Singles', 'Doubles'],
    'cricket': ['Box Cricket', 'T10', 'T20'],
    'badminton': ['Singles', 'Doubles'],
    'volleyball': ['Indoor 6 vs 6', 'Beach 2 vs 2'],
    'gym_training': ['Strength', 'HIIT', 'Circuit'],
    'road_cycling': ['Social Ride', 'Training Ride', 'Group Ride'],
    'running': ['Social Run', 'Tempo', 'Long Run'],
    'swimming': ['Pool Training', 'Lane Session', 'Open Water'],
  };

  static const Map<String, int> sportDefaultDurations = {
    'football': 90,
    'basketball': 60,
    'tennis': 120,
    'padel': 90,
    'squash': 60,
    'cricket': 180,
    'badminton': 60,
    'volleyball': 90,
    'gym_training': 60,
    'road_cycling': 120,
    'running': 60,
    'swimming': 60,
  };

  static const Map<String, int> sportMaxParticipants = {
    'football': 22,
    'basketball': 10,
    'tennis': 4,
    'padel': 4,
    'squash': 4,
    'cricket': 22,
    'badminton': 4,
    'volleyball': 12,
    'gym_training': 10,
    'road_cycling': 30,
    'running': 30,
    'swimming': 12,
  };

  // ---- P4-1: table name constants (auto-generated from call sites) ----
  /// KAN-926: minimum supported app build per platform (web/ios/android).
  static const String appMinVersionsTable = 'app_min_versions';
  static const String areasTable = 'areas';
  static const String refCitiesTable = 'ref_cities';
  static const String banTermsTable = 'ban_terms';
  static const String circleMembersTable = 'circle_members';
  static const String circlesTable = 'circles';
  static const String commentsTable = 'comments';

  /// KAN-710/711: shared parent of games and meetups; a game's event row has
  /// `id == game.id`.
  static const String eventsTable = 'events';
  static const String friendEdgesTable = 'friend_edges';

  /// KAN-950: Realtime nudge per game listing change; `games` itself never
  /// delivers Realtime (RLS, no policy).
  static const String gameListingNudgesTable = 'game_listing_nudges';
  static const String gameRatingAggregateTable = 'game_rating_aggregate';
  static const String gamesTable = 'games';
  static const String geoLocationsTable = 'geo_locations';
  static const String hashtagsTable = 'hashtags';
  static const String likesTable = 'likes';
  static const String moderationActionsTable = 'moderation_actions';
  static const String moderationBanTermsTable = 'moderation_ban_terms';
  static const String moderationFlagsTable = 'moderation_flags';
  static const String moderationReportsTable = 'moderation_reports';
  static const String moderationTicketsTable = 'moderation_tickets';
  static const String notificationKindsTable = 'notification_kinds';
  static const String notificationSettingsTable = 'notification_settings';
  static const String notificationsTable = 'notifications';
  static const String payoutsTable = 'payouts';
  static const String postCirclesTable = 'post_circles';
  static const String postHashtagsTable = 'post_hashtags';
  static const String userHashtagPreferencesTable = 'user_hashtag_preferences';
  static const String postMediaTable = 'post_media';
  static const String postRepostsTable = 'post_reposts';
  static const String postSquadsTable = 'post_squads';
  static const String postThemesTable = 'post_themes';
  static const String postViewsTable = 'post_views';
  static const String postsTable = 'posts';
  static const String profileFollowsTable = 'profile_follows';
  static const String profileLocationsTable = 'profile_locations';
  static const String ratingsTable = 'ratings';
  static const String reactionsTable = 'reactions';
  static const String spaceSlotGridTable = 'space_slot_grid';
  static const String spaceSlotHoldsTable = 'space_slot_holds';
  static const String sportsTable = 'sports';
  static const String meetupsTable = 'meetups';
  static const String meetupRsvpsTable = 'meetup_rsvps';
  static const String vMeetupListView = 'v_meetup_list';
  // Meetups composer: only sports where this column is true can host a meetup.
  static const String sportsCanSoloColumn = 'can_solo';
  static const String squadInvitesTable = 'squad_invites';
  static const String squadJoinRequestsTable = 'squad_join_requests';
  static const String squadLinkTokensTable = 'squad_link_tokens';
  static const String squadMembersTable = 'squad_members';
  static const String squadsTable = 'squads';
  static const String userBlocksTable = 'user_blocks';
  static const String userReputationAggregateTable =
      'user_reputation_aggregate';
  static const String vCircleTable = 'v_circle';
  static const String vFeedCircleTable = 'v_feed_circle';
  static const String vSquadCardTable = 'v_squad_card';
  static const String vSquadDetailTable = 'v_squad_detail';
  static const String venueOpeningHoursTable = 'venue_opening_hours';
  static const String venuePriceRulesTable = 'venue_price_rules';
  static const String venueRatingAggregateTable = 'venue_rating_aggregate';
  static const String venueSpacesTable = 'venue_spaces';
  static const String venueSubmissionsTable = 'venue_submissions';
  static const String vibesTable = 'vibes';
  static const String walletLedgerTable = 'wallet_ledger';
  static const String walletsTable = 'wallets';

  // ---- P4-1: RPC name constants ----
  static const String isAdminFn = 'is_admin';
  static const String rpcBlockUserFn = 'rpc_block_user';
  // Meetups (canonical overloads only; rpc_meetup_create and
  // rpc_meetup_rsvp(profile_type,status) are retired and must never be called).
  static const String rpcCreateMeetupFn = 'rpc_create_meetup';
  static const String rpcMeetupRsvpFn = 'rpc_meetup_rsvp';
  static const String rpcMeetupCancelFn = 'rpc_meetup_cancel';
  static const String rpcMeetupCardFn = 'rpc_meetup_card';
  static const String rpcMeetupAttendeesFn = 'rpc_meetup_attendees';
  static const String rpcMeetupUpdateFn = 'rpc_meetup_update';
  static const String rpcMeetupDecideRequestFn = 'rpc_meetup_decide_request';
  static const String rpcMeetupRemoveAttendeeFn = 'rpc_meetup_remove_attendee';
  static const String getNearbyMeetupsFn = 'getnearbymeetups';
  // Classes and courses (KAN-1082).
  static const String rpcListClassesFn = 'rpc_list_classes';
  static const String rpcGetClassFn = 'rpc_get_class';
  static const String rpcGetCourseFn = 'rpc_get_course';
  static const String rpcCreateClassFn = 'rpc_create_class';
  static const String rpcCreateCourseFn = 'rpc_create_course';
  static const String rpcUpdateClassFn = 'rpc_update_class';
  static const String rpcUpdateCourseFn = 'rpc_update_course';
  static const String rpcCancelClassFn = 'rpc_cancel_class';
  static const String rpcCancelCourseFn = 'rpc_cancel_course';
  static const String rpcBookClassFn = 'rpc_book_class';
  static const String rpcBookCourseFn = 'rpc_book_course';
  static const String rpcLeaveClassFn = 'rpc_leave_class';
  static const String rpcLeaveCourseFn = 'rpc_leave_course';
  static const String rpcClassMarkPaidFn = 'rpc_class_mark_paid';
  static const String rpcClassRosterFn = 'rpc_class_roster';
  static const String rpcClassPromoteWaitlistFn = 'rpc_class_promote_waitlist';
  static const String rpcMyClassesFn = 'rpc_my_classes';
  // KAN-1115: the Partner profile page (counts, venues, classes, next sessions).
  static const String rpcPartnerProfileFn = 'rpc_partner_profile';
  static const String rpcToggleClassFavouriteFn = 'rpc_toggle_class_favourite';
  static const String canCreateMeetupFn = 'can_create_meetup';
  static const String canCurrentUserRsvpMeetupFn =
      'can_current_user_rsvp_meetup';
  static const String rpcCircleListFn = 'rpc_circle_list';
  static const String rpcUnblockUserFn = 'rpc_unblock_user';

  // ---- P4-1 (batch 2): additional table constants ----
  static const String auditEventsTable = 'audit_events';
  static const String auditLogsTable = 'audit_logs';
  static const String bookingsTable = 'bookings';
  static const String consentRecordsTable = 'consent_records';
  static const String dataCleanupAuditTable = 'data_cleanup_audit';
  static const String dataExportRequestsTable = 'data_export_requests';
  static const String deviceInfoTable = 'device_info';
  static const String exportDownloadLogsTable = 'export_download_logs';
  static const String fcmTokensTable = 'fcm_tokens';
  static const String gameJoinRequestsTable = 'game_join_requests';
  static const String gameRatingsTable = 'game_ratings';
  static const String gameRosterTable = 'game_roster';
  static const String gameWaitlistTable = 'game_waitlist';
  static const String gdprComplianceLogTable = 'gdpr_compliance_log';
  static const String gracePeriodRequestsTable = 'grace_period_requests';
  static const String hostTable = 'host';
  static const String locationDataTable = 'location_data';
  static const String loginHistoryTable = 'login_history';
  static const String messagesTable = 'messages';
  static const String onboardingAnalyticsTable = 'onboarding_analytics';
  static const String onboardingProgressTable = 'onboarding_progress';
  static const String organiserTable = 'organiser';
  static const String paymentIntentsTable = 'payment_intents';
  static const String paymentMethodsTable = 'payment_methods';
  static const String paymentRecordsTable = 'payment_records';
  static const String performanceMetricsTable = 'performance_metrics';
  static const String playerTable = 'player';
  static const String privacySettingsTable = 'privacy_settings';
  static const String profileTiersTable = 'profile_tiers';
  static const String refCountriesTable = 'ref_countries';
  static const String scheduledCleanupTasksTable = 'scheduled_cleanup_tasks';
  static const String sportProfileEventsTable = 'sport_profile_events';
  static const String sportProfileProfileBadgesTable =
      'sport_profile_profile_badges';
  static const String sportProfileTiersTable = 'sport_profile_tiers';
  static const String sportProfilesTable = 'sport_profiles';
  static const String sportVariantsTable = 'sport_variants';
  static const String thirdPartyConnectionsTable = 'third_party_connections';
  static const String tiersTable = 'tiers';
  static const String userAnalyticsTable = 'user_analytics';
  static const String userBadgesTable = 'user_badges';
  static const String userGameStatisticsTable = 'user_game_statistics';
  static const String userMediaTable = 'user_media';
  static const String userPointsTable = 'user_points';
  static const String userPreferencesTable = 'user_preferences';
  static const String userProfilesTable = 'user_profiles';
  static const String userRetentionPoliciesTable = 'user_retention_policies';
  static const String userSettingsTable = 'user_settings';
  static const String favoritesTable = 'favorites';
  static const String vGameCardTable = 'v_game_card';
  static const String vModQueueOpenTable = 'v_mod_queue_open';
  static const String vMyGamesTable = 'v_my_games';
  static const String vSafetyOverviewTable = 'v_safety_overview';
  static const String vVenuesWithSportsTable = 'v_venues_with_sports';
  static const String venuePhotosTable = 'venue_photos';
  static const String venueReviewsTable = 'venue_reviews';

  // ---- P4-1 (batch 2): additional RPC constants ----
  static const String deleteMyAccountFn = 'delete_my_account';
  static const String getDataSourceMetricsFn = 'get_data_source_metrics';
  static const String getHomeFeedFn = 'get_home_feed';
  // KAN-966: records the For you Active cards the viewer has seen
  // (`p_items` = [{entity_type, entity_id, feed_at}], at most 200; returns the count
  // newly recorded) in `home_feed_impressions`.
  static const String markFeedImpressionsFn = 'rpc_mark_feed_impressions';
  static const String homeFeedImpressionsTable = 'home_feed_impressions';
  static const int markFeedImpressionsMaxItems = 200;

  /// The most rows one read returns (`max_rows` in `supabase/config.toml`).
  static const int maxRowsPerRead = 1000;
  // KAN-103: SECURITY DEFINER wrappers over auth.audit_log_entries /
  // auth.identities, scoped to auth.uid() — see
  // 20260901170000_kan103_login_history_and_linked_identities_wrappers.sql
  static const String getMyLoginHistoryFn = 'get_my_login_history';
  static const String getMyLinkedIdentitiesFn = 'get_my_linked_identities';
  static const String incrementNotificationInteractionFn =
      'increment_notification_interaction';
  static const String processQueuedEventsFn = 'process_queued_events';
  static const String rpcCreateGameFn = 'rpc_create_game';

  /// KAN-693/KAN-697: creates a recurring series and its first occurrences.
  static const String rpcCreateGameSeriesFn = 'rpc_create_game_series';

  /// KAN-697 (CTO ruling): `p_timezone` of a series. Series times assume UAE
  /// local time until a device timezone source exists.
  static const String defaultSeriesTimezone = 'Asia/Dubai';

  /// KAN-694/KAN-698: edit one game of a series, the future games, or cancel it.
  static const String rpcEditGameSeriesOccurrenceFn =
      'rpc_edit_game_series_occurrence';
  static const String rpcEditGameSeriesFutureFn = 'rpc_edit_game_series_future';
  static const String rpcCancelGameSeriesFn = 'rpc_cancel_game_series';
  static const String rpcCreateSportProfileFn = 'rpc_create_sport_profile';
  // KAN-1059 sports model: follow (interests) vs my sports (active cards).
  static const String rpcFollowSportFn = 'rpc_follow_sport';
  static const String rpcUnfollowSportFn = 'rpc_unfollow_sport';
  static const String rpcAddMySportFn = 'rpc_add_my_sport';
  static const String rpcRemoveMySportFn = 'rpc_remove_my_sport';
  static const String rpcSetSportLevelFn = 'rpc_set_sport_level';

  /// KAN-678/KAN-680: the 5-argument overload that carries the sport key.
  static const String rpcChallengeCreateFn = 'rpc_challenge_create';
  static const String rpcJoinGameFn = 'rpc_join_game';

  /// KAN-937: host cancels one game (p_game_id, p_reason; reason may be null).
  static const String rpcCancelGameFn = 'rpc_cancel_game';

  /// KAN-939: host mints a join-link token for a link-policy game.
  static const String rpcMintJoinLinkFn = 'rpc_mint_join_link';

  /// KAN-939: the game card for a holder of a valid link token (zero rows
  /// otherwise) — the detail read when v_game_card hides the game.
  static const String rpcGameCardByLinkFn = 'rpc_game_card_by_link';

  /// KAN-621/KAN-622: the Sport Overview aggregates (followers, city-scoped counts).
  static const String rpcSportOverviewFn = 'rpc_sport_overview';
  static const String rpcLeaveGameFn = 'rpc_leave_game';
  static const String rpcOnboardProfileFn = 'rpc_onboard_profile';

  /// KAN-650: the unified onboarding RPC (S2 contract).
  static const String rpcOnboardUnifiedProfileFn =
      'rpc_onboard_unified_profile';
  static const String rpcUpdateGameFn = 'rpc_update_game';
  static const String rpcDecideJoinRequestFn = 'rpc_decide_join_request';
  static const String rpcRemovePlayerFn = 'rpc_remove_player';
  // KAN-1014: organiser bans. Removal RPCs take p_ban_scope 'none'|'event'|'organiser'.
  static const String organiserBansTable = 'organiser_bans';
  static const String rpcListMyBansFn = 'rpc_list_my_bans';
  static const String rpcLiftBanFn = 'rpc_lift_ban';
  static const String rpcUnfollowUserFn = 'rpc_unfollow_user';

  /// KAN-1065: a squad captain accepts / declines a join request.
  static const String rpcActorIsPlayer = 'actor_is_player';
  static const String rpcSquadAcceptJoinRequest =
      'rpc_squad_accept_join_request';
  static const String rpcSquadDeclineJoinRequest =
      'rpc_squad_decline_join_request';

  /// KAN-1075: a sole founder soft-deletes their squad.
  static const String rpcSquadDelete = 'rpc_squad_delete';
  static const String rpcIsFollowingUserFn = 'rpc_is_following_user';
  static const String rpcTrackEventFn = 'rpc_track_event';
  static const String sendBookingRemindersFn = 'send_booking_reminders';

  // ---- Bench mode (KAN-706) ----
  /// The viewer's own bench row (RLS `user_status_select_self`).
  static const String userStatusTable = 'user_status';

  /// Read-only view over `user_status`; not granted SELECT to `authenticated`
  /// in the baseline, so the client reads [userStatusTable].
  static const String vBenchStatusView = 'v_bench_status';
  static const String rpcToggleBenchFn = 'rpc_toggle_bench';
  static const String rpcEndBenchFn = 'rpc_end_bench';

  // ---- Edge Functions (invoked via supabase.functions.invoke) ----
  // KAN-52: Resend-backed export delivery. Requires RESEND_API_KEY set as
  // an Edge Function secret; caller must be authenticated and `to` must
  // match the caller's own auth email (self-serve only, not a mailer).
  static const String sendExportEmailFn = 'send-export-email';

  // ---- Notifications v2 (KAN-973) ----
  /// KAN-977: registers or refreshes this installation's FCM token (one row
  /// per installation in `fcm_tokens`). Returns the row id.
  static const String rpcRegisterPushToken = 'rpc_register_push_token';

  /// KAN-977: removes this installation's row; called before sign-out.
  static const String rpcUnregisterPushToken = 'rpc_unregister_push_token';

  // KAN-978 (W0-5): every other table and RPC name of the Epic, so the Wave 1
  // tickets read one place. Existing: notificationsTable,
  // notificationKindsTable, notificationSettingsTable (above).
  /// KAN-974: the v2 sender (server side; listed for reference and tests).
  static const String notifyV2Fn = 'notify_v2';

  /// KAN-975: the viewer's settings, read and written through these RPCs.
  static const String rpcGetMyNotificationSettings =
      'rpc_get_my_notification_settings';
  static const String rpcUpdateMyNotificationSettings =
      'rpc_update_my_notification_settings';
  static const String rpcSetMyNotificationTimezone =
      'rpc_set_my_notification_timezone';

  /// KAN-976: the event change outbox and the event's timezone.
  static const String eventChangesTable = 'event_changes';
  static const String eventTimezoneFn = 'event_timezone';

  /// W1-B1 / W1-B2 / W1-B5: delivery rows, grouped rows, reminder jobs.
  static const String notificationDeliveriesTable = 'notification_deliveries';
  static const String notificationAggregatesTable = 'notification_aggregates';
  static const String notificationJobsTable = 'notification_jobs';

  /// KAN-1045: notification channels (groups = category) and per-user channel mutes.
  static const String notificationChannelsTable = 'notification_channels';
  static const String notificationChannelMutesTable =
      'notification_channel_mutes';
  static const String rpcListNotificationChannels =
      'rpc_list_notification_channels';
  static const String rpcSetNotificationChannelMuted =
      'rpc_set_notification_channel_muted';
  static const String rpcSetNotificationGroupMuted =
      'rpc_set_notification_group_muted';

  /// KAN-990: the viewer's personal Activity log.
  static const String rpcGetActivityFeed = 'rpc_get_activity_feed';

  /// KAN-998 (G-04): the player's own check-in state, and the check-in.
  static const String rpcAttendanceMyFn = 'rpc_attendance_my';
  static const String rpcAttendanceCheckInFn = 'rpc_attendance_check_in';

  /// KAN-999 (G-05, G-06): the organiser's list, correction, finalize and
  /// review decision; the player's review request.
  static const String rpcAttendanceListFn = 'rpc_attendance_list';
  static const String rpcAttendanceCorrectFn = 'rpc_attendance_correct';
  static const String rpcAttendanceFinalizeFn = 'rpc_attendance_finalize';
  static const String rpcAttendanceRequestReviewFn =
      'rpc_attendance_request_review';
  static const String rpcAttendanceDecideReviewFn =
      'rpc_attendance_decide_review';

  /// KAN-1002 (W2-F5): the organiser's optional Start and the end
  /// confirmation (`played` / `did_not_happen`), KAN-995.
  static const String rpcEventStartFn = 'rpc_event_start';
  static const String rpcEventConfirmEndFn = 'rpc_event_confirm_end';

  /// KAN-1002: the lifecycle state an attendee or organiser sees.
  static const String rpcEventLifecycleReadFn = 'rpc_event_lifecycle_read';

  /// KAN-1008: the caller's ongoing/imminent events for the in-app ongoing card.
  static const String rpcMyOngoingEventsFn = 'rpc_my_ongoing_events';

  /// KAN-968: MVP vote (cast/change) and my vote + candidates.
  static const String rpcMvpVoteFn = 'rpc_mvp_vote';
  static const String rpcMvpGetFn = 'rpc_mvp_get';

  /// KAN-1000 (G-02, G-03): results (KAN-996) and ratings (KAN-997).
  static const String rpcResultGetFn = 'rpc_result_get';
  static const String rpcResultSubmitFn = 'rpc_result_submit';
  static const String rpcResultApproveFn = 'rpc_result_approve';
  static const String rpcResultSetFinalFn = 'rpc_result_set_final';
  static const String rpcRatingGetFn = 'rpc_rating_get';
  static const String rpcRatePlayerFn = 'rpc_rate_player';
  static const String rpcRateOrganiserFn = 'rpc_rate_organiser';
  static const String rpcRateVenueFn = 'rpc_rate_venue';
  static const String rpcRatingSubmitFn = 'rpc_rating_submit';
  static const String rpcRatingDismissFn = 'rpc_rating_dismiss';
  static const String reputationDimensionsTable = 'reputation_dimensions';
  static const String venueRatingDimensionsTable = 'venue_rating_dimensions';

  /// KAN-1003 (W2-F6, backend KAN-985): the sign-in ledger read, "This was
  /// me" and "Not me" (signs out that one device).
  static const String rpcSecuritySignInsFn = 'rpc_security_sign_ins';
  static const String rpcSecurityConfirmSignInFn =
      'rpc_security_confirm_sign_in';
  static const String rpcSecurityNotMeFn = 'rpc_security_not_me';
  static const String rpcSecurityRegisterSignInFn =
      'rpc_security_register_sign_in';

  /// KAN-983: the 09:00 "confirm your attendance" answer (`going` /
  /// `not_going`), also the push's Going / Not going actions (KAN-992).
  static const String rpcAnswerMeetupAttendance =
      'rpc_answer_meetup_attendance';

  /// KAN-982: gives up a waitlist-promoted place with no penalty; the push's
  /// Cancel my place action (KAN-992).
  static const String rpcCancelWaitlistPlace = 'rpc_cancel_waitlist_place';

  // KAN-1085: invites. Errors are raised as P0001 with the code as message.
  static const String rpcInviteUserFn = 'rpc_invite_user';
  static const String rpcMeetupInviteUserFn = 'rpc_meetup_invite_user';
  static const String rpcAcceptGameInviteFn = 'rpc_accept_game_invite';
  static const String rpcAcceptMeetupInviteFn = 'rpc_accept_meetup_invite';
  static const String rpcDeclineGameInviteFn = 'rpc_decline_game_invite';
  static const String rpcDeclineMeetupInviteFn = 'rpc_decline_meetup_invite';
  static const String rpcMyPendingInvitesFn = 'rpc_my_pending_invites';
  static const String rpcGameWaitlistFn = 'rpc_game_waitlist';

  /// KAN-1001: a user's show-up rate from settled attendance (KAN-994).
  static const String rpcShowUpRate = 'rpc_showup_rate';

  /// KAN-1004/1005: Live Activity sessions of this installation.
  static const String rpcLiveActivitySessions = 'rpc_live_activity_sessions';

  /// KAN-1004/1005: a started activity's push token or notification id.
  static const String rpcLiveActivityRegister = 'rpc_live_activity_register';

  /// KAN-1004b/1005: the iOS 17.2+ push-to-start token of this installation.
  static const String rpcLiveActivityRegisterPushToStart =
      'rpc_live_activity_register_push_to_start';

  /// KAN-1004/1005: Live Activities on or off for this installation.
  static const String rpcLiveActivityOptOut = 'rpc_live_activity_opt_out';
}
