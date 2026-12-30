import 'package:dabbler/utils/helpers/share_links.dart';

/// Route paths used throughout the app
class RoutePaths {
  // Deep Link Configuration
  static const String deepLinkPrefix = 'dabbler://app';

  /// Public web origin for shareable universal links (game/venue/profile).
  /// The Flutter web app is deployed here, so the same host serves the
  /// .well-known association files AND renders the link in a browser when
  /// the native app isn't installed. On devices with the app, the OS opens
  /// /game/:id natively via the same redirect as dabbler://app/game/:id.
  static const String webLinkBase = 'https://app.dabbler.pro';

  /// The production origin; share links use [ShareLinks] (KAN-597), which picks the running environment's origin.
  static String gameLink(
    String gameId, {
    String? sharerProfileId,
    String? linkToken,
  }) => ShareLinks.game(
    gameId,
    sharerProfileId: sharerProfileId,
    linkToken: linkToken,
  );

  /// The public link to a meetup; the same host serves /meetups/:id, which the
  /// router opens (behind FeatureFlags.enableMeetups).
  static String meetupLink(String meetupId, {String? sharerProfileId}) =>
      ShareLinks.meetup(meetupId, sharerProfileId: sharerProfileId);

  /// Store listings for the "get the app" banner on mobile web.
  /// Empty until the apps are published — the banner hides install buttons
  /// when these are empty.
  static const String appStoreUrl = '';
  static const String playStoreUrl = '';

  // ── Deep Link entry paths (top-level, redirect into the shell) ──
  // dabbler://app/game/:gameId  → /sports/games/:gameId
  // dabbler://app/create-game  → /create-game (already top-level, works directly)

  // Landing & Authentication
  static const String aboutTerms = '/about/terms';
  static const String aboutPrivacy = '/about/privacy';
  static const String landing = '/landing';
  static const String emailInput = '/email_input';
  static const String otpVerification = '/otp_verification';
  static const String enterPassword = '/enter-password';
  static const String forgotPassword = '/forgot-password';
  static const String resetPassword = '/reset-password';
  static const String register = '/register';
  static const String createUserInfo = '/create-user-info';
  static const String interestsSelection = '/interests-selection';
  static const String intentSelection = '/intent-selection';
  static const String setUsername = '/set-username';
  static const String authWelcome = '/auth-welcome';
  static const String welcome = '/welcome';

  /// The location introduction that follows Welcome / Welcome Back.
  static const String locationIntro = '/location-intro';
  static const String emailVerification = '/email-verification';

  // Onboarding Routes
  static const String onboardingWelcome = '/onboarding-welcome';
  static const String onboardingBasicInfo = '/onboarding-basic-info';
  static const String onboardingPersonaSelection =
      '/onboarding-persona-selection';
  static const String onboardingInterestsSelection =
      '/onboarding-interests-selection';
  static const String onboardingPrimarySport = '/onboarding-primary-sport';

  // Main App
  static const String home = '/home';
  static const String community = '/community';
  static const String venuesTab = '/sports/venues';
  static const String gamesTab = '/sports/games';

  /// KAN-1090: the Play tab, games and meetups in one list. The old list
  /// paths ([gamesTab], [meetups]) redirect here.
  static const String play = '/play';
  static const String profile = '/profile';
  static const String sportProfile = '/profile/sport';
  static const String games = '/games';

  /// KAN-1117: the viewer's past games, from the History button of Play.
  static const String gamesHistory = '/games/history';
  static const String social = '/social';
  static const String sportsExplore = '/sports-explore';

  /// KAN-622: the public page of one sport (not a user's Sport Profile).
  static const String sportOverview = '/sport/:sportId';
  static String sportOverviewFor(String sportId) => '/sport/$sportId';
  static const String activities = '/activities';
  static const String notifications = '/notifications';

  // Organiser Venue Submissions
  static const String myVenueSubmissions = '/venue-submissions';
  static const String createVenueSubmission = '/venue-submissions/create';

  static String venueSubmissionDetail(String submissionId) =>
      '/venue-submissions/$submissionId';

  // Game & Venue detail paths (root-level, no shell)
  static String gameDetail(String gameId) => '/sports/games/$gameId';
  static const String meetups = '/meetups';
  static const String createMeetup = '/create-meetup';
  static String meetupDetail(String meetupId) => '/meetups/$meetupId';
  static String meetupManage(String meetupId) => '/meetups/$meetupId/manage';
  static String meetupEdit(String meetupId) => '/meetups/$meetupId/edit';

  // Classes and courses (KAN-1086/1087).
  static const String classes = '/classes';
  static const String createClass = '/create-class';
  static const String myClasses = '/my-classes';

  /// Classes history (KAN-1116).
  static const String classHistory = '/classes/history';
  static String classDetail(String classId) => '/classes/$classId';
  static String classManage(String classId) => '/classes/$classId/manage';
  static String courseDetail(String courseId) => '/courses/$courseId';
  static String courseManage(String courseId) => '/courses/$courseId/manage';
  static String classEdit(String classId) => '/classes/$classId/edit';
  static String courseEdit(String courseId) => '/courses/$courseId/edit';
  static String venueDetail(String venueId) => '/sports/venues/$venueId';

  /// KAN-998 (G-04): the player check-in screen of one event (games.id and
  /// meetups.id are their events.id). The screen reads the title and venue
  /// from the server (rpc_attendance_my), not from the URL.
  static String checkIn(String eventId) => '/check-in/$eventId';

  /// KAN-999 (G-05): the organiser's attendance list of one event.
  static String attendance(String eventId, {String? title}) => Uri(
    path: '/attendance/$eventId',
    queryParameters: title == null || title.isEmpty ? null : {'title': title},
  ).toString();

  /// KAN-999 (G-06): the player's no-show and review state for one event.
  static String noShow(String eventId, {String? title}) => Uri(
    path: '/no-show/$eventId',
    queryParameters: title == null || title.isEmpty ? null : {'title': title},
  ).toString();

  /// KAN-1000 (G-02): the post-activity flow of one event.
  static String postActivity(String eventId, {String? title}) =>
      _evt('/post-activity/$eventId', title);

  /// KAN-1000 (G-03): the result tally and the organiser's approval.
  static String resultApproval(String eventId, {String? title}) =>
      _evt('/result/$eventId', title);

  /// KAN-1000 (G-03): the organiser's final score entry.
  static String resultFinal(String eventId, {String? title}) =>
      _evt('/result/$eventId/final', title);

  static String _evt(String path, String? title) => Uri(
    path: path,
    queryParameters: title == null || title.isEmpty ? null : {'title': title},
  ).toString();

  /// KAN-1003 (W2-F6): the review of one security notice ([kind] is
  /// `new_signin`, `password_changed` or `email_changed`; [signInId] the
  /// ledger row of a new sign-in) and the sign-in list.
  static String securityReview(String kind, {String? signInId, String? at}) {
    final q = <String, String>{
      if (signInId != null && signInId.isNotEmpty) 'id': signInId,
      if (at != null && at.isNotEmpty) 'at': at,
    };
    return Uri(
      path: '/security/review/$kind',
      queryParameters: q.isEmpty ? null : q,
    ).toString();
  }

  static const String securitySignIns = '/security/sign-ins';

  /// The account screen with the password change sheet open.
  static const String settingsAccountPassword = '/settings/account?password=1';

  // News detail (root-level, no shell)
  static String newsDetail(String newsId) => '/news/$newsId';

  // Rewards & Leaderboard
  static const String rewards = '/rewards';

  // Game Creation Routes
  static const String createGame = '/create-game';
  // KAN-1091: Step 0, the one entry to Create game and Create meet-up.
  static const String createPlay = '/create-play';
  static const String editGame = '/edit-game/:gameId';
  static const String createGameBasicInfo = '/create-game-basic-info';

  // Social Routes
  static const String socialFeed = '/social-feed';
  static const String socialPostDetail = '/social-post-detail';
  static const String userProfile = '/user-profile';
  static const String socialChat = '/social-chat';
  static const String socialMessages = '/social-messages';
  static const String messagesAlias = '/messages';
  static const String socialFriends = '/social-friends';
  static const String following = '/following';
  static const String followers = '/followers';
  static const String socialNotifications = '/social-notifications';
  static const String socialSearch = '/social-search';

  /// KAN-1065: Squads. `squadDetail` / `squadInvite` take the squad id.
  static const String squads = '/squads';
  static const String squadCreate = '/squads/create';
  static const String squadInvites = '/squads/invites';
  static String squadDetail(String id) => '/squads/$id';
  static String squadInvite(String id) => '/squads/$id/invite';

  /// The Favourites screen; `?tab=venue|game|meetup` picks the tab.
  static const String favourites = '/favourites';

  /// Bench mode (KAN-706), reached from the Settings row.
  static const String settingsBench = '/settings/bench';
  static const String hashtagFeed = '/hashtag';
  static const String socialCreatePost = '/social-create-post';
  static const String socialEditPost = '/social-edit-post';
  static const String socialAnalytics = '/social-analytics';
  static const String postComposer = '/post-composer';

  // Social Onboarding Routes
  static const String socialOnboardingWelcome = '/social-onboarding-welcome';
  static const String socialOnboardingFriends = '/social-onboarding-friends';
  static const String socialOnboardingPrivacy = '/social-onboarding-privacy';
  static const String socialOnboardingNotifications =
      '/social-onboarding-notifications';
  static const String socialOnboardingComplete = '/social-onboarding-complete';

  // Admin Routes
  static const String adminModerationQueue = '/admin/moderation-queue';
  static const String adminSafetyOverview = '/admin/safety-overview';
  static const String adminMessageReports = '/admin/message-reports';

  // Error Routes
  static const String error = '/error';
}

/// Route names for semantic navigation
class RouteNames {
  // Core Routes
  static const String home = 'home';
  static const String error = 'error';

  // Profile Onboarding Routes
  static const String onboardingWelcome = 'onboarding-welcome';
  static const String onboardingPersonaSelection =
      'onboarding-persona-selection';
  static const String onboardingInterestsSelection =
      'onboarding-interests-selection';
  static const String onboardingPrimarySport = 'onboarding-primary-sport';

  // Feature Routes
  static const String profile = 'profile';
  static const String sportProfile = 'sport-profile';

  // Games Routes
  static const String gameDetail = 'game-detail';
  static const String meetups = 'meetups';
  static const String createMeetup = 'create-meetup';
  static const String meetupDetail = 'meetup-detail';
  static const String meetupManage = 'meetup-manage';
  static const String meetupEdit = 'meetup-edit';
  static const String classes = 'classes';
  static const String createClass = 'create-class';
  static const String myClasses = 'my-classes';
  static const String classHistory = 'class-history';
  static const String classDetail = 'class-detail';
  static const String classManage = 'class-manage';
  static const String courseDetail = 'course-detail';
  static const String courseManage = 'course-manage';
  static const String classEdit = 'class-edit';
  static const String courseEdit = 'course-edit';
  static const String checkIn = 'check-in';
  static const String attendance = 'attendance';
  static const String noShow = 'no-show';
  static const String postActivity = 'post-activity';
  static const String resultApproval = 'result-approval';
  static const String resultFinal = 'result-final';
  static const String securityReview = 'security-review';
  static const String securitySignIns = 'security-sign-ins';

  // Game Creation Routes
  static const String locationIntro = 'location-intro';
  static const String createGame = 'create-game';
  static const String createPlay = 'create-play';
  static const String editGame = 'edit-game';
  static const String createGameBasicInfo = 'create-game-basic-info';

  // Venue Routes
  static const String venueDetail = 'venue-detail';

  // News Routes
  static const String newsDetail = 'news-detail';

  // Organiser Venue Submissions
  static const String myVenueSubmissions = 'my-venue-submissions';
  static const String createVenueSubmission = 'create-venue-submission';
  static const String venueSubmissionDetail = 'venue-submission-detail';

  // Social Routes
  static const String social = 'social';
  static const String socialFeed = 'social-feed';
  static const String socialPostDetail = 'social-post-detail';
  static const String userProfile = 'user-profile';
  static const String socialChat = 'social-chat';
  static const String socialMessages = 'social-messages';
  static const String socialFriends = 'social-friends';
  static const String following = 'following';
  static const String followers = 'followers';
  static const String socialNotifications = 'social-notifications';
  static const String socialSearch = 'social-search';
  static const String squads = 'squads';
  static const String squadCreate = 'squad-create';
  static const String squadInvites = 'squad-invites';
  static const String squadDetail = 'squad-detail';
  static const String squadInvite = 'squad-invite';
  static const String favourites = 'favourites';
  static const String settingsBench = 'settings-bench';
  static const String hashtagFeed = 'hashtag-feed';
  static const String socialCreatePost = 'social-create-post';
  static const String socialEditPost = 'social-edit-post';
  static const String socialAnalytics = 'social-analytics';
  static const String postComposer = 'post-composer';

  // Main Navigation Routes
  static const String sports = 'sports';
  static const String sportOverview = 'sport-overview';
  static const String community = 'community';
  static const String venuesTab = 'venues-tab';
  static const String gamesTab = 'games-tab';
  static const String gamesHistory = 'games-history';
  static const String play = 'play';
  static const String activities = 'activities';

  // Rewards & Leaderboard
  static const String rewards = 'rewards';

  // Social Onboarding Routes
  static const String socialOnboardingWelcome = 'social-onboarding-welcome';
  static const String socialOnboardingFriends = 'social-onboarding-friends';
  static const String socialOnboardingPrivacy = 'social-onboarding-privacy';
  static const String socialOnboardingNotifications =
      'social-onboarding-notifications';
  static const String socialOnboardingComplete = 'social-onboarding-complete';
}

/// Route parameters used in dynamic routes
class RouteParams {
  // Organiser Venue Submissions
  static const String submissionId = 'submissionId';
}
