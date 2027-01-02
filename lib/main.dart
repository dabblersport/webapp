import 'package:dabbler/core/utils/sport_short_names.dart';
import 'package:dabbler/core/navigation/section_address.dart';
import 'package:dabbler/core/sync/settings_sync.dart';
import 'package:dabbler/core/services/connectivity_service.dart';
import 'dart:async';
import 'package:dabbler/core/system_ui/system_chrome_sync.dart';
import 'package:dabbler/core/providers/locale_account_sync.dart';
import 'package:dabbler/core/providers/locale_provider.dart';
import 'package:dabbler/core/providers/time_format_provider.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/data/models/profile/user_profile.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/core/config/environment.dart';
import 'package:dabbler/core/config/feature_flags.dart';
import 'package:dabbler/core/errors/request_timeout.dart';
import 'package:dabbler/core/widgets/bootstrap_error_app.dart';
import 'package:dabbler/core/feedback/notification_popup_presenter.dart';
import 'package:dabbler/core/feedback/shell_toast_bridge.dart';
import 'package:dabbler/core/services/analytics/analytics_service.dart';
import 'package:dabbler/core/services/theme_service.dart';
import 'package:dabbler/core/services/app_lifecycle_manager.dart';
import 'package:dabbler/core/services/auth_service.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart'
    show DabblerColors, DabblerMotion, DabblerPressTracker;
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler/services/notifications/push_notification_service.dart'
    as push_facade;
import 'package:dabbler/services/notifications/push_notification_service_mobile.dart'
    as push_mobile;
import 'package:dabbler/services/notifications/push_app_wiring.dart';
import 'package:dabbler/services/live_activity/live_activity_providers.dart';
import 'package:dabbler/services/notifications/push_background.dart';
import 'package:dabbler/features/notifications/data/notification_settings_timezone.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'firebase_options.dart';
import 'package:flutter/material.dart';
import 'package:dabbler/features/app_boot/startup_splash.dart';
import 'package:dabbler/features/app_boot/min_build/min_build_gate.dart';
import 'package:dabbler/features/app_boot/min_build/min_build_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'url_strategy_stub.dart' if (dart.library.html) 'url_strategy_web.dart';
import 'app/app_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Top-level background message handler for Firebase
// This function must be a top-level function (not in a class)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Background messages run in their own isolate — Firebase must be
  // initialized here independently of the main isolate.
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint('Background message received: ${message.messageId}');
  // KAN-1016: a data-only push (RSVP, waitlist, message on Android) is drawn
  // here, on its channel with its actions; FCM draws the rest itself.
  try {
    await drawBackgroundPush(message);
  } catch (e) {
    debugPrint('Background push draw failed: $e');
  }
}

/// Navigate to a notification's deep-link route, waiting for the navigator to
/// be ready. On a cold start (app launched by a notification tap) the callback
/// can fire before the first frame; a fixed delay was racy, so retry briefly.
void _pushNotificationRoute(String route) {
  var attempts = 0;
  void tryPush() {
    final navigatorReady =
        appRouter.routerDelegate.navigatorKey.currentContext != null;
    if (navigatorReady) {
      debugPrint('Notification tap → navigating to $route');
      appRouter.push(route);
    } else if (attempts < 20) {
      attempts++;
      Future.delayed(DabblerMotion.delaySettle, tryPush);
    } else {
      debugPrint('Notification tap: navigator never became ready ($route)');
    }
  }

  Future.delayed(DabblerMotion.delaySettle, tryPush);
}

// Feature flags for future functionality
class AppFeatures {
  static const bool enableReferralProgram = false; // ✅ Toggle for future use
  static const bool enableDeepLinks =
      enableReferralProgram; // Links to referral feature
}

// Guard to send flags snapshot only once per session
bool _flagsLogged = false;

void _logFlagsOnce() {
  if (_flagsLogged) return;
  _flagsLogged = true;
  AnalyticsService.trackEvent('flags_snapshot', {
    'multiSport': FeatureFlags.multiSport,
    'organiserProfile': FeatureFlags.organiserProfile,
    'playerGameCreation': FeatureFlags.enablePlayerGameCreation,
    'organiserGameCreation': FeatureFlags.enableOrganiserGameCreation,
    'playerGameJoining': FeatureFlags.enablePlayerGameJoining,
    'organiserGameJoining': FeatureFlags.enableOrganiserGameJoining,
    'socialFeed': FeatureFlags.socialFeed,
    'messaging': FeatureFlags.messaging,
    'notifications': FeatureFlags.notifications,
    'venuesBooking': FeatureFlags.venuesBooking,
    'payments': FeatureFlags.enablePayments,
    'bookingFlow': FeatureFlags.enableBookingFlow,
    'rewards': FeatureFlags.enableEarlyBirdCheckIn,
  });
}

Future<void> main() async {
  // Everything—including WidgetsFlutterBinding.ensureInitialized()—must live
  // inside the same zone as runApp(). Otherwise Flutter throws a
  // "Zone mismatch" assertion on web (and potentially on mobile).
  await runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      // Register Arabic locale messages for the timeago package so relative
      // times render in the user's selected language.
      timeago.setLocaleMessages('ar', timeago.ArMessages());

      // Use clean path-based URLs on web (removes the # fragment).
      if (kIsWeb) configureWebUrlStrategy();

      // Surface real errors in the browser console on Flutter web.
      FlutterError.onError = (FlutterErrorDetails details) {
        FlutterError.presentError(details);
        // ignore: avoid_print
        print('FlutterError: ${details.exceptionAsString()}');
        // ignore: avoid_print
        print(details.stack);
        // KAN-1068: report to Crashlytics on iOS/Android once Firebase is up.
        if (!kIsWeb && Firebase.apps.isNotEmpty) {
          FirebaseCrashlytics.instance.recordFlutterFatalError(details);
        }
      };

      PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
        // ignore: avoid_print
        print('Uncaught platform error: $error');
        // ignore: avoid_print
        print(stack);
        if (!kIsWeb && Firebase.apps.isNotEmpty) {
          FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        }
        return true;
      };

      // Enable edge-to-edge mode for Android 15+ compatibility (SDK 35+).
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

      // Disable inspector features for web debugging
      if (kIsWeb && kDebugMode) {
        debugProfileBuildsEnabled = false;
      }

      // The launch animation plays while bootstrap runs; the app replaces it
      // once both are done (see StartupSplash). Not a route.
      runApp(StartupSplash(bootstrap: _bootstrap()));
    },
    (Object error, StackTrace stack) {
      // ignore: avoid_print
      print('Uncaught zoned error: $error');
      // ignore: avoid_print
      print(stack);
    },
  );
}

/// Everything the app needs before its first real frame. Resolves to the app
/// to show; never fails (a failure resolves to [BootstrapErrorApp]).
Future<Widget> _bootstrap() async {
  try {
    await Environment.load();

    // Initialize Firebase before any FirebaseMessaging usage — without
    // this every FirebaseMessaging.instance access throws [core/no-app].
    // On web there is no native init, so Dart must do it.
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    if (!kIsWeb) {
      // KAN-1068: crash reports from release builds only.
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
        !kDebugMode,
      );
      FirebaseMessaging.onBackgroundMessage(
        _firebaseMessagingBackgroundHandler,
      );
    }

    // Initialize theme service before running the app
    // Location service is now initialized on-demand in sports screen
    await ThemeService().init();
    // KAN-1075 D7: the stored language applies from the first frame.
    await LocaleNotifier.preload();
    // KAN-1154: chips have their short sport names from the first frame.
    await SportShortNames.instance.preload();

    // Always use the JWT anon key for Supabase initialisation.
    // The publishable-key format (sb_publishable_*) is not a JWT and
    // is incompatible with the current supabase_flutter SDK, causing
    // every authenticated request to fail silently.
    final anonKey = Environment.supabaseAnonKey;

    // Initialize Supabase with deep-link detection enabled for auth flows
    // This is required so that OAuth providers (e.g. Google) can return
    // to the app and have the session detected from the redirect URL.
    await Supabase.initialize(
      url: Environment.supabaseUrl,
      anonKey: anonKey,
      authOptions: FlutterAuthClientOptions(
        authFlowType: AuthFlowType.pkce,
        // Must be true for Google sign-in to work correctly (PKCE flow).
        // Referral deep links can still be controlled separately via feature flags.
        detectSessionInUri: true,
        autoRefreshToken: true,
      ),
    );

    ThemeService().attachAccountSyncListener();

    // KAN-926: the minimum-supported-build check runs alongside the theme
    // hydration below, so the launch splash covers it. It never throws and is
    // bounded by a short timeout; any uncertainty resolves to "not blocked".
    final container = ProviderContainer();
    final minBuildCheck = container.read(minBuildStatusProvider.future);
    // KAN-977: the push registration carries the app locale; it is sent again
    // whenever the locale changes.
    container.listen<Locale>(localeProvider, (_, next) {
      unawaited(
        push_facade.PushNotificationService.instance.updateLocale(next),
      );
    }, fireImmediately: true);
    // Bounded (KAN-603): on a dead network the launch carries on with the
    // theme already stored on the device instead of waiting on the account.
    try {
      await ThemeService().hydrateFromAccount().timeout(kRequestTimeout);
    } catch (_) {
      // Timeout or failure: local theme state stands.
    }

    // Push notification service — initialize on mobile to set up
    // foreground handling, token refresh, and notification tap listeners.
    // Wire the tap callback BEFORE init so getInitialMessage can use it.
    if (!kIsWeb) {
      push_mobile.PushNotificationService.instance.onNotificationTap =
          _pushNotificationRoute;
      // KAN-992: the open chat, the app-icon badge, notification actions and
      // the target-state sheet for a push whose target is gone.
      wirePushToApp(
        container: container,
        router: appRouter,
        openRoute: _pushNotificationRoute,
      );
      // Init push service (Firebase, foreground listener, onMessageOpenedApp, etc.)
      unawaited(push_mobile.PushNotificationService.instance.init());
      // KAN-1005: Live Activities (flag-gated, best-effort, never awaited).
      wireLiveActivities(container);
    } else {
      // Web push: wires token save + refresh if permission is already
      // granted; the permission prompt itself comes from the Home drawer
      // or onboarding. Taps deep-link via the service worker (URL).
      unawaited(push_facade.PushNotificationService.instance.init());
    }

    // KAN-991: the notification time zone follows the device (now, on
    // sign-in and on resume).
    NotificationSettingsTimezoneSync.instance.start();

    // Log the Supabase authorization token (JWT) after initialization and sign-in
    final authService = Supabase.instance.client.auth;
    final session = authService.currentSession;
    final accessToken = session?.accessToken;
    if (accessToken != null) {
      // Use debugPrint for logging in development
    } else {}

    // Log feature flags snapshot once per session
    _logFlagsOnce();

    // Initialize app lifecycle manager
    AppLifecycleManager().init();

    // Proactively refresh session on resume to avoid "JWT expired" loops.
    // This is best-effort; failures will be handled by per-request retry.
    AppLifecycleManager().onResume(() {
      unawaited(AuthService().refreshSession());
    });

    // TODO(post-rebuild): reinitialize realtime post updates when new service is ready

    await minBuildCheck;

    // The root: the min-build gate covers the whole app, before routing and
    // auth, so a signed-out user below the minimum is gated too.
    return UncontrolledProviderScope(
      container: container,
      child: SportShortNamesScope(child: const MinBuildGate(child: MyApp())),
    );
  } catch (e, st) {
    // Always log bootstrap errors so production web isn't a black box.
    // ignore: avoid_print
    print('App bootstrap failed: $e');
    // ignore: avoid_print
    print(st);

    // KAN-196: always render a real, visible error screen instead of a
    // debug-mode rethrow (silent on web/iOS, see BootstrapErrorApp's own
    // doc comment) or a release "best-effort" runApp(MyApp()) that threw
    // again deeper with nothing on screen either way.
    return BootstrapErrorApp(error: e, stackTrace: st);
  }
}

/// The location on top of the router's stack (a pushed route included).
String _routerLocation() {
  final config = appRouter.routerDelegate.currentConfiguration;
  return config.isEmpty ? '/' : config.last.matchedLocation;
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  // Use a single ThemeService instance to avoid recreating listeners on rebuilds
  static final ThemeService _themeService = ThemeService();

  static final RouterConfig<Object> _routerConfig = withSectionAddress(
    appRouter,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The one connection state stays alive for the whole app (KAN-603): it
    // listens to the OS and to every guarded request's outcome.
    ref.watch(connectivityProvider);
    // KAN-608: the offline settings queue lives as long as the app.
    ref.watch(settingsSyncProvider.notifier);
    // KAN-1058: the saved account language drives the locale from app start.
    ref.watch(localeAccountSyncProvider);
    final locale = ref.watch(localeProvider);
    final hourFormat = ref.watch(hourFormatProvider);
    ref.listen<UserProfile?>(currentUserProfileProvider, (prev, next) {
      if (next == null) return;
      ref.read(localeProvider.notifier).hydrateFromProfile(next);
    });
    return AnimatedBuilder(
      animation: _themeService,
      builder: (context, child) {
        return MaterialApp.router(
          title: 'Dabbler',
          routerConfig: _routerConfig,
          theme: DabblerDesignSystemTheme.withTokens(
            ThemeData(brightness: Brightness.light),
            theme: _themeService.dabblerTheme,
          ),
          darkTheme: DabblerDesignSystemTheme.withTokens(
            ThemeData(brightness: Brightness.dark),
            theme: _themeService.dabblerTheme,
          ),
          themeMode: _themeService.effectiveThemeMode,
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          debugShowCheckedModeBanner: false,
          builder: (context, child) {
            if (child == null) return const SizedBox.shrink();
            final base = Theme.of(context);
            // Font root: the design-system sans family (Glory, Meral Sans for
            // Arabic), bundled by `dabbler_design_system`.
            // One toast queue for the whole app, mounted above the router, and
            // the design system's page ground behind every route.
            // The user's 12/24-hour choice, for every clock on every route.
            return MediaQuery(
              data: applyHourFormat(MediaQuery.of(context), hourFormat),
              child: Theme(
                data: DabblerDesignSystemTheme.withFonts(base, locale: locale),
                child: Builder(
                  builder: (context) => SystemChromeSync(
                    child: ColoredBox(
                      color: DabblerColors.of(context).bgPrimary,
                      // Where a menu stands: beside the last thing pressed.
                      child: DabblerPressTracker(
                        // Shell-aware: on the main shell a toast is presented by
                        // the Action Area; elsewhere it is the standard toast.
                        child: ShellAwareToastProvider(
                          // KAN-993: the in-app pop-up for a notification that
                          // arrives while the app is open.
                          child: NotificationPopupPresenter(
                            currentLocation: _routerLocation,
                            openRoute: (String route) => appRouter.push(route),
                            child: child,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
