/// Feature flags for MVP launch
///
/// This file controls which features are gated in the app. KAN-32 removed 98
/// flags that nothing in the codebase read — a flag that gates no code is not
/// a feature, it's a promise nobody can verify. Every flag below is read by
/// at least one call site; see the file history / KAN-32 for the removed list.
class FeatureFlags {
  // ============================================================================
  // LIVE FEATURE GATES
  // ============================================================================

  /// Meetups (KAN-428). ON for the Alpha test build (CEO decision 2026-10-05);
  /// the live DB migrations are still pending, so the screens rely on their
  /// error/empty states. MUST be turned off again before any merge to
  /// Canary/main. Every Meetups surface (nav item, create entry, listings tab,
  /// details route) is gated on this flag. Free, public, organiser-created only.
  static const bool enableMeetups = true;

  /// Favourites screen (venues, games, meetups; reached from the listings'
  /// heart). Read-only apart from removing a favourite.
  static const bool enableFavourites = true;

  /// KAN-1065: Squads screens (My squads, create, detail, invite, invites)
  /// and their Profile entry. ON for the 2026-12-16 public launch.
  static const bool enableSquads = true;

  /// Bench mode (KAN-706): the Settings row, the Bench screen route and the
  /// Home / Profile benched indicators.
  static const bool benchMode = true;

  /// Games & Matches
  static const bool enableGameBrowsing = true;

  /// KAN-629: Google Places UI Kit cover experiment for nine venues. OFF by
  /// default; reachable only in a development build started with
  /// `--dart-define=PLACES_UI_KIT_EXPERIMENT=true`. Off means no SDK
  /// initialisation and no Google request. Never turn this on for a release.
  static const bool placesUiKitExperiment = bool.fromEnvironment(
    'PLACES_UI_KIT_EXPERIMENT',
  );

  /// KAN-622: the public Sport Overview page (a sport's listings and tagged
  /// posts). On in Alpha; every entry point and the route are gated on it.
  static const bool sportOverview = true;

  /// Central MVP feature flags (UI gating only; do not delete code).
  static const bool socialFeed = true;
  // KAN-554: messaging launch. The master flag for game chat and direct
  // messages. ROLLBACK: set the Worker variable MESSAGING_ACCESS_MODE to "off"
  // (takes seconds, no release); to withdraw the app surfaces, revert the
  // KAN-554 flag commit and redeploy.
  static const bool messaging = true;

  /// Messaging P2 game chat (KAN-507, KAN-496 report 5.1). Compile-time; a
  /// sub-flag of [messaging], which stays the master kill switch: the game
  /// chat surface is reachable only when both are true. INVARIANT:
  /// [enableMessagingReporting] must be true whenever this or [messaging] is
  /// true (see [messagingFlagsConsistent]). On at the KAN-554 launch.
  static const bool enableMessagingGameChat = true;

  /// Messaging direct messages from a profile (KAN-557). Compile-time; a
  /// sub-flag of [messaging], which stays the master kill switch: the
  /// "Message" action on another user's profile is drawn only when both are
  /// true. On at the KAN-554 launch (DMs and the Home list are in the launch
  /// per the CEO ruling of 2026-10-15).
  static const bool enableMessagingDirect = true;

  /// Reporting of messages to moderation (KAN-507, KAN-496 report 5.1).
  /// INVARIANT: must be true whenever any chat flag ([messaging],
  /// [enableMessagingGameChat]) is true — chat never ships without a way to
  /// report it. It may be true on its own. On at the KAN-554 launch.
  static const bool enableMessagingReporting = true;

  /// Realtime wake-ups for the game chat (KAN-544, Realtime R4). A sub-flag
  /// of [messaging] and [enableMessagingGameChat]: it only means something
  /// when both are on (see [messagingRealtimeConsistent]). When true the app
  /// listens on the user's private Realtime topic and fetches new messages as
  /// soon as a wake arrives; polling stays as the fallback. When false the
  /// chat polls exactly as before. On at the KAN-554 launch; its kill is the
  /// same Worker switch (MESSAGING_ACCESS_MODE = "off").
  static const bool messagingRealtime = true;
  static const bool notifications = true;

  // Gates the 3-tier "Early Bird" check-in surface only (rewards tab route,
  // profile check-in widget, check-in modal). There is no broader rewards
  // system (points/badges/tiers/leaderboard) behind this flag — none exists
  // in the app, so there is nothing wider for it to toggle. The name says
  // what it gates: the check-in surface, and only that.
  static const bool enableEarlyBirdCheckIn = false;

  // KAN-52/KAN-103/P-029: PDPL data export is real legal scope, not a
  // product descope — the PO ruled it must be built, not waived. But
  // "built" means all data categories: several tables it depends on are
  // genuinely missing from the schema and are their own future sprint.
  // Until then, silently omitting categories from a PDPL export is exactly
  // the advertised-affordance-that-does-nothing pattern this flag family
  // exists to hide (same rule as `messaging` above). KAN-1068 (launch): on; the
  // export runs through the send-export-email edge function. Gates the Settings export entry point in
  // account_management_screen.dart.
  static const bool enableDataExport = true;

  /// KAN-697: the Repeat control in the game composer (recurring series via
  /// `rpc_create_game_series`, KAN-693).
  static const bool enableRecurringGames = true;

  /// Game Creation Features (Split by profile type)
  static const bool enablePlayerGameCreation =
      true; // Players CANNOT create games in MVP
  static const bool enableOrganiserGameCreation =
      true; // Organisers can create organized games in MVP

  /// Game Joining Features (Split by profile type)
  static const bool enablePlayerGameJoining =
      true; // Players CAN join games in MVP
  static const bool enableOrganiserGameJoining =
      true; // Organisers CANNOT join games in MVP (they create/organize)

  /// Payments & Bookings
  static const bool enablePayments = false;

  /// KAN-1010 (F-12): booking and payment notification cards. Off: booking
  /// and payments are not live, so no such card shows (and there is no
  /// Booking chip, category or settings row either way).
  static const bool bookingNotifications = false;

  /// Community tab (RealFriendsScreen) in the compact mobile bottom-nav pill.
  /// The pill redesign (KAN-41 audit finding, 2223e77) only has room for two
  /// segmented groups + one icon slot, so Community was left reachable via
  /// the desktop side-nav only. Flip this on once the mobile nav has a slot
  /// for it again (see KAN-85).
  static const bool enableCommunityMobileNav = false;

  // ============================================================================
  // ANALYTICS-ONLY FLAGS
  // ============================================================================
  // KAN-32 judgment call: these 4 are read only by the flags_snapshot
  // analytics event in lib/main.dart:78-93. Unlike the deleted 98, that read
  // has a real consequence — AnalyticsService.trackEvent forwards to the
  // live `rpc_track_event` RPC, which writes into the `analytics_events`
  // table (verified 2026-08-29/31; it is NOT the no-op the original ticket
  // description assumed). Deleting these would silently drop real product
  // telemetry dimensions, so they are kept rather than removed.
  static const bool multiSport = true;
  static const bool organiserProfile = true;
  static const bool venuesBooking = true; // venues remain read-only
  static const bool enableBookingFlow = true;

  /// KAN-998 (G-04): the player check-in screen and its entries in the game
  /// and meetup details. Off hides the entries and the route.
  static const bool playerCheckIn = true;

  /// KAN-999 (G-05, G-06): the organiser's attendance list and the no-show
  /// review screens, and their entries. Off hides the entries and routes.
  static const bool organiserAttendance = true;

  /// KAN-1002 (W2-F5): the lifecycle card in the game and meetup details
  /// (Start, Confirm end, Did not happen, the end-of-activity states).
  static const bool eventLifecycle = true;

  /// KAN-1008 (W3-F1): the pinned ongoing-activity card on Home (above the
  /// feed, never inside it) and at the top of the Notification Center.
  static const bool ongoingCard = true;

  /// KAN-1000 (G-02, G-03): the post-activity flow, the organiser's result
  /// approval and the final score screens, and their notice routes.
  static const bool postActivity = true;

  /// KAN-1003 (W2-F6): the sign-in review and the sign-in list screens, and
  /// their links from the account screen, the inbox and the Activity log.
  static const bool securityScreens = true;

  /// KAN-1005 (W3-N1): the Live Activity bridge (iOS ActivityKit, Android
  /// Live Update). KAN-1066: on; the iOS sender is enabled server-side.
  static const bool liveActivities = true;

  // ============================================================================
  // SPORT CONFIGURATION
  // ============================================================================

  /// Sports available in MVP
  /// Three main sports: football, cricket, padel
  static const List<String> enabledSports = [
    'football',
    'cricket',
    'padel',
    'basketball',
    'tennis',
    'volleyball',
    'handball',
    'badminton',
    'table_tennis',
    'squash',
    'baseball',
    'rugby',
    'hockey',
    // KAN-1081
    'gym_training',
    'road_cycling',
    'running',
    'swimming',
  ];

  /// All sports (for future enablement)
  static const List<String> allSports = [
    'football',
    'cricket',
    'padel',
    'basketball',
    'tennis',
    'volleyball',
    'badminton',
    'table_tennis',
    'squash',
    'baseball',
    'rugby',
    'hockey',
  ];

  /// Check if a sport is enabled
  static bool isSportEnabled(String sport) {
    return enabledSports.contains(sport.toLowerCase());
  }

  /// Check if all sports should be available in interests
  /// For MVP, all sports are available as interests even if not main sports
  static bool isAllSportsInInterests = true;

  /// Get sports available for interests selection
  static List<String> getSportsForInterests() {
    return isAllSportsInInterests ? allSports : enabledSports;
  }

  // ============================================================================
  // LANGUAGE CONFIGURATION
  // ============================================================================

  /// Languages available in MVP
  /// Only English and Arabic for initial launch
  static const List<String> enabledLanguages = ['en', 'ar'];

  /// All supported languages (for future)
  static const List<String> allLanguages = [
    'en',
    'ar',
    'es',
    'fr',
    'de',
    'it',
    'pt',
    'ru',
    'zh',
    'ja',
    'ko',
    'hi',
    'bn',
    'pa',
    'te',
    'mr',
    'ta',
    'ur',
    'gu',
    'kn',
    'ml',
    'or',
    'as',
    'ne',
    'si',
    'my',
    'km',
    'lo',
    'th',
    'vi',
    'id',
  ];

  /// Check if a language is enabled
  static bool isLanguageEnabled(String languageCode) {
    return enabledLanguages.contains(languageCode.toLowerCase());
  }

  // ============================================================================
  // PROFILE TYPE CONFIGURATION
  // ============================================================================

  /// Available profile types in MVP
  static const List<String> enabledProfileTypes = ['player', 'organiser'];

  /// All profile types
  static const List<String> allProfileTypes = ['player', 'organiser'];

  /// Check if profile type is enabled
  static bool isProfileTypeEnabled(String profileType) {
    return enabledProfileTypes.contains(profileType.toLowerCase());
  }

  // ============================================================================
  // GAME TYPE CONFIGURATION
  // ============================================================================

  /// Game types visible in MVP
  static const List<String> enabledGameTypes = [
    'pickup',
    'organized',
    'tournament',
  ];

  /// All game types
  static const List<String> allGameTypes = [
    'pickup',
    'organized',
    'tournament',
  ];

  /// Check if game type is enabled
  static bool isGameTypeEnabled(String gameType) {
    return enabledGameTypes.contains(gameType.toLowerCase());
  }

  // ============================================================================
  // PRIVACY CONFIGURATION
  // ============================================================================

  /// Privacy levels available in MVP
  /// Only public games for simplicity
  static const List<String> enabledPrivacyLevels = [
    'public',
    'private',
    'invite_only',
  ];

  /// All privacy levels
  static const List<String> allPrivacyLevels = [
    'public',
    'private',
    'invite_only',
  ];

  // ============================================================================
  // UTILITY METHODS
  // ============================================================================

  /// Get all enabled feature names (for analytics/debugging)
  static List<String> getEnabledFeatures() {
    return [
      if (enableGameBrowsing) 'game_browsing',
      if (enablePlayerGameCreation) 'player_game_creation',
      if (enableOrganiserGameCreation) 'organiser_game_creation',
      if (socialFeed) 'social_feed',
      if (messaging) 'messaging',
      if (enableMessagingGameChat) 'messaging_game_chat',
      if (enableMessagingReporting) 'messaging_reporting',
      if (messagingRealtime) 'messaging_realtime',
      if (notifications) 'notifications',
      if (enablePayments) 'payments',
      if (enableEarlyBirdCheckIn) 'rewards',
    ];
  }

  /// Get feature flag value by name (for dynamic checking)
  static bool getFeatureFlag(String featureName) {
    switch (featureName) {
      case 'game_browsing':
        return enableGameBrowsing;
      case 'player_game_creation':
        return enablePlayerGameCreation;
      case 'organiser_game_creation':
        return enableOrganiserGameCreation;
      case 'social_feed':
        return socialFeed;
      case 'messaging':
        return messaging;
      case 'messaging_game_chat':
        return enableMessagingGameChat;
      case 'messaging_reporting':
        return enableMessagingReporting;
      case 'messaging_realtime':
        return messagingRealtime;
      case 'notifications':
        return notifications;
      case 'payments':
        return enablePayments;
      case 'rewards':
        return enableEarlyBirdCheckIn;
      default:
        return false;
    }
  }

  /// The messaging flag invariant (KAN-507): reporting must be on whenever
  /// any chat flag is on. All-false is consistent; reporting on by itself is
  /// consistent. Pure, so a test can check every combination.
  static bool messagingFlagsConsistent(
    bool messaging,
    bool gameChat,
    bool reporting,
  ) {
    if (messaging || gameChat) return reporting;
    return true;
  }

  /// The realtime flag is only valid together with the master chat flag and
  /// the game-chat flag: realtime on while either is off is inconsistent
  /// (KAN-544). All-false is consistent. Pure, so a test can check every
  /// combination.
  static bool messagingRealtimeConsistent(
    bool messaging,
    bool gameChat,
    bool realtime,
  ) => !realtime || (messaging && gameChat);

  /// MVP readiness check
  static bool isMvpReady() {
    return enableGameBrowsing;
  }

  /// Get MVP version identifier
  static String getMvpVersion() {
    return 'MVP-1.0.0';
  }

  /// Get feature rollout phase
  static String getPhase() {
    if (!isMvpReady()) return 'pre-mvp';
    if (!socialFeed) return 'mvp';
    if (!enablePayments) return 'post-mvp-social';
    return 'full-features';
  }
}
