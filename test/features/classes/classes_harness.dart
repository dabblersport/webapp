import 'package:dabbler/features/sports/presentation/providers/my_sports_provider.dart';
import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/core/maps/map_config.dart';
import 'package:dabbler/data/models/active_location.dart';
import 'package:dabbler/data/models/area.dart';
import 'package:dabbler/features/classes/data/class_cancel_seen.dart';
import 'package:dabbler/features/classes/data/classes_datasource.dart';
import 'package:dabbler/features/classes/domain/class_zone.dart';
import 'package:dabbler/features/classes/presentation/providers/class_history_providers.dart';
import 'package:dabbler/features/classes/presentation/providers/classes_providers.dart';
import 'package:dabbler/features/classes/presentation/widgets/classes_theme.dart';
import 'package:dabbler/features/location/providers/active_location_provider.dart';
import 'package:dabbler/features/play/presentation/providers/play_scope.dart';
import 'package:dabbler/features/profile/domain/models/persona_rules.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// The fixed clock of the classes tests: Mon 5 Jan 2030, 10:00 in the
/// class zone (Asia/Dubai). Every `DateTime` the tests build is a wall time
/// of that zone, whatever the machine's zone is.
final DateTime kNow = DateTime(2030, 1, 5, 10);

/// The server's UTC timestamp of a class-zone wall time.
String iso(DateTime d) => ClassZone.current.toUtc(d).toIso8601String();

/// A class row as `rpc_list_classes` / `kan1082_class_json` send it.
Map<String, dynamic> classRow({
  String id = 'c1',
  String? courseId,
  int? sessionIndex,
  int? sessionCount,
  String title = 'Padel Fundamentals',
  DateTime? start,
  int capacity = 12,
  int spotsLeft = 3,
  String? myStatus,
  int? position,
  bool cancelled = false,
  String? reason,
  bool owner = false,
  double? price = 120,
  String? mode,
  String? conversationId,
}) {
  final s = start ?? DateTime(2030, 1, 5, 18);
  return <String, dynamic>{
    'class_id': id,
    'course_id': courseId,
    'session_index': sessionIndex,
    'session_count': sessionCount,
    'kind': courseId == null ? 'individual' : 'course',
    'title': title,
    'sport_id': 's1',
    'sport_name_en': 'Padel',
    'sport_name_ar': 'بادل',
    'sport_emoji': '🎾',
    'level': 'beginner',
    'partner_name': 'Coach Karim',
    'place_label': 'Padel Pro JLT',
    'pin_lat': 25.1,
    'pin_lng': 55.2,
    'start_at': iso(s),
    'end_at': iso(s.add(const Duration(hours: 1))),
    'capacity': capacity,
    'spots_left': spotsLeft,
    'price_aed': price,
    'booking_mode': mode,
    'my_status': myStatus,
    'my_waitlist_position': position,
    'my_booking_id': myStatus == 'booked' ? 'b-me' : null,
    'is_cancelled': cancelled,
    'cancel_reason': reason,
    'is_owner': owner,
    'conversation_id': conversationId,
  };
}

Map<String, dynamic> courseRow({
  String id = 'co1',
  String mode = 'both',
  bool booked = false,
  bool owner = false,
}) => <String, dynamic>{
  'course_id': id,
  'title': 'Junior Football Skills',
  'sport_id': 's2',
  'sport_name_en': 'Football',
  'sport_name_ar': 'كرة القدم',
  'sport_emoji': '⚽',
  'level': 'beginner',
  'partner_name': 'Coach Karim',
  'place_label': 'Al Quoz Pitch 3',
  'pin_lat': 25.1,
  'pin_lng': 55.2,
  'capacity': 16,
  'days_of_week': <int>[1, 3],
  'start_time': '18:00:00',
  'duration_minutes': 60,
  'session_count': 3,
  'booking_mode': mode,
  'course_price_aed': mode == 'drop_in_only' ? null : 100,
  'drop_in_price_aed': mode == 'course_only' ? null : 60,
  'is_owner': owner,
  'my_course_booked': booked,
  'is_cancelled': false,
  'sessions': <Map<String, dynamic>>[
    classRow(
      id: 'k1',
      courseId: id,
      sessionIndex: 1,
      start: DateTime(2030, 1, 3, 18),
      price: null,
    ),
    classRow(
      id: 'k2',
      courseId: id,
      sessionIndex: 2,
      start: DateTime(2030, 1, 7, 18),
      price: null,
      spotsLeft: 4,
      capacity: 16,
    ),
    classRow(
      id: 'k3',
      courseId: id,
      sessionIndex: 3,
      start: DateTime(2030, 1, 9, 18),
      price: null,
    ),
  ],
};

Map<String, dynamic> rosterRow({bool full = false}) => <String, dynamic>{
  'class_id': 'c1',
  'title': 'Padel Fundamentals',
  'start_at': iso(DateTime(2030, 1, 6, 18)),
  'capacity': full ? 2 : 3,
  'booked_count': 2,
  'paid_count': 1,
  'waitlist_count': 1,
  'is_cancelled': false,
  'booked': <Map<String, dynamic>>[
    {
      'booking_id': 'b1',
      'profile_id': 'p1',
      'display_name': 'Sara M.',
      'paid': true,
    },
    {
      'booking_id': 'b2',
      'profile_id': 'p2',
      'display_name': 'Omar K.',
      'paid': false,
    },
  ],
  'waitlist': <Map<String, dynamic>>[
    {'profile_id': 'p3', 'display_name': 'Adam S.', 'rank': 1},
  ],
};

/// A chosen place called [name].
ActiveLocationReady readyLocation(String name) => ActiveLocationReady(
  ActiveLocation(
    lat: 25.1,
    lng: 55.2,
    source: ActiveLocationSource.manual,
    area: Area(
      id: 'a1',
      name: name,
      district: '',
      city: 'Dubai',
      country: 'AE',
      centerLat: 25.1,
      centerLng: 55.2,
    ),
  ),
);

/// A settled active location: no device, no permission prompt.
class FakeActiveLocation extends ActiveLocationNotifier {
  FakeActiveLocation(this.initial);

  final ActiveLocationState initial;

  @override
  Future<ActiveLocationState> build() async => initial;
}

/// An in-memory [ClassesDataSource] that records every call.
class FakeClassesDataSource implements ClassesDataSource {
  List<Map<String, dynamic>> listRows = <Map<String, dynamic>>[];
  Map<String, Map<String, dynamic>> classes = <String, Map<String, dynamic>>{};
  Map<String, Map<String, dynamic>> courses = <String, Map<String, dynamic>>{};
  Map<String, dynamic> roster = rosterRow();
  List<Map<String, dynamic>> mine = <Map<String, dynamic>>[];
  final List<(String, Map<String, dynamic>)> calls =
      <(String, Map<String, dynamic>)>[];
  Object? failWith;

  @override
  Future<List<Map<String, dynamic>>> sports() async => <Map<String, dynamic>>[
    {'id': 's1', 'name_en': 'Padel', 'name_ar': 'بادل', 'emoji': '🎾'},
    {'id': 's2', 'name_en': 'Football', 'name_ar': 'كرة القدم', 'emoji': '⚽'},
    ...extraSports,
  ];

  /// More class sports, for the KAN-1093 my-sports scope tests.
  List<Map<String, dynamic>> extraSports = <Map<String, dynamic>>[];

  @override
  Future<List<Map<String, dynamic>>> list({
    List<String>? sportIds,
    required DateTime from,
    DateTime? to,
  }) async => <Map<String, dynamic>>[
    for (final r in listRows)
      if (sportIds == null ||
          sportIds.isEmpty ||
          sportIds.contains(r['sport_id']))
        r,
  ];

  @override
  Future<Map<String, dynamic>> getClass(String classId) async =>
      classes[classId] ?? (throw Exception('not_found'));

  @override
  Future<Map<String, dynamic>> getCourse(String courseId) async =>
      courses[courseId] ?? (throw Exception('not_found'));

  @override
  Future<String> create(String fn, Map<String, dynamic> params) async {
    calls.add((fn, params));
    if (failWith != null) throw failWith!;
    return 'new-id';
  }

  @override
  Future<Map<String, dynamic>> call(
    String fn,
    Map<String, dynamic> params,
  ) async {
    calls.add((fn, params));
    if (failWith != null) throw failWith!;
    if (fn == SupabaseConfig.rpcClassRosterFn) return roster;
    if (fn == SupabaseConfig.rpcBookClassFn) {
      return {'status': 'booked', 'booking_id': 'b-me'};
    }
    return <String, dynamic>{};
  }

  @override
  Future<List<Map<String, dynamic>>> myClasses(
    String role,
    String when, {
    int limit = 50,
    DateTime? before,
  }) async {
    calls.add((
      SupabaseConfig.rpcMyClassesFn,
      {'p_role': role, 'p_when': when},
    ));
    return mine;
  }

  /// Host avatars by profile id, as `profiles.avatar_url` holds them.
  Map<String, String?> hostAvatars = <String, String?>{};

  @override
  Future<String?> hostAvatar(String profileId) async => hostAvatars[profileId];

  /// Venue spaces by sport id (the creation flow's venue list).
  List<Map<String, dynamic>> spaces = <Map<String, dynamic>>[
    {
      'id': 'vs1',
      'name_en': 'Court 1',
      'name_ar': 'ملعب 1',
      'venue': {
        'name_en': 'Padel Pro JLT',
        'name_ar': 'بادل برو أبراج بحيرات جميرا',
        'area': 'JLT',
      },
    },
  ];

  @override
  Future<List<Map<String, dynamic>>> venueSpaces(String sportId) async =>
      spaces;

  List<String> get fns => [for (final c in calls) c.$1];
}

/// Pumps [home] with the fake data source, LTR or RTL.
Future<void> pumpClasses(
  WidgetTester tester,
  Widget home,
  FakeClassesDataSource ds, {
  Locale locale = const Locale('en'),
  bool partner = false,
  bool personaPending = false,
  bool coldProfile = false,
  Size size = const Size(393, 1400),
  ClassCancelSeen? cancelSeen,
  String? hostName = 'Coach Karim',
  bool sectionTheme = false,
  DateTime? now,
  Widget Function(Widget child)? toastHost,
  MySports mySports = MySports.none,
  bool? playHasUpcoming = false,
  Set<String> soloSportIds = const <String>{},
  PersonaType? persona = PersonaType.player,
  GoRouter? router,
  Brightness brightness = Brightness.light,
  ({double lat, double lng})? origin,
  ActiveLocationState? location,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        classesDataSourceProvider.overrideWithValue(ds),
        // KAN-1093: the viewer's own sports (none: every sport).
        mySportsNowProvider.overrideWithValue(mySports),
        // The place card's live map: no network tiles in tests.
        mapTileLayerOverrideProvider.overrideWithValue(
          () => const SizedBox.shrink(),
        ),
        classesNowProvider.overrideWithValue(() => now ?? kNow),
        // KAN-1118: the header's location line, as the frames write it.
        activeLocationProvider.overrideWith(
          () => FakeActiveLocation(
            location ??
                readyLocation(
                  locale.languageCode == 'ar'
                      ? 'شارع الشيخة فاطمة بنت مبارك'
                      : 'Sheikha Fatima Bint Mubarak Street',
                ),
          ),
        ),
        // KAN-1116: the point the Upcoming tiles measure from.
        classesOriginProvider.overrideWithValue(origin),
        // KAN-1103: what the empty page's Join / Create button reads.
        playHasUpcomingProvider.overrideWith((ref, id) => playHasUpcoming),
        playScopeProvider.overrideWithValue(
          AsyncData(
            PlayScope(
              gameSports: const [],
              meetupSports: const [],
              includeGames: true,
              includeMeetups: true,
              soloIds: soloSportIds,
            ),
          ),
        ),
        activePersonaProvider.overrideWithValue(persona),
        // A cold deep link: the profile has not loaded, so the id comes
        // from the shared active-profile lookup, a moment later.
        classesProfileIdProvider.overrideWithValue(coldProfile ? null : 'me'),
        if (coldProfile)
          myProfileIdProvider.overrideWith((ref) async {
            await Future<void>.delayed(const Duration(milliseconds: 50));
            return 'me';
          }),
        classesHostNameProvider.overrideWithValue(hostName),
        isPartnerProvider.overrideWithValue(partner),
        classesPersonaPendingProvider.overrideWithValue(personaPending),
        // No platform store in tests: once per pumped scope.
        classCancelSeenProvider.overrideWithValue(
          cancelSeen ?? ClassCancelSeen(() => throw StateError('no store')),
        ),
      ],
      child: Builder(
        builder: (context) {
          // The app's class routes and sheets are drawn under the section
          // theme (ClassesThemed); the render tests opt in.
          Widget build(BuildContext context, Widget? child) {
            final themed = sectionTheme ? ClassesThemed(child: child!) : child!;
            return toastHost?.call(themed) ??
                DabblerToastProvider(child: themed);
          }

          final theme = DabblerDesignSystemTheme.withTokens(
            brightness == Brightness.dark
                ? ThemeData.dark()
                : ThemeData.light(),
          );
          return router != null
              ? MaterialApp.router(
                  debugShowCheckedModeBanner: false,
                  builder: build,
                  locale: locale,
                  localizationsDelegates:
                      AppLocalizations.localizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  theme: theme,
                  routerConfig: router,
                )
              : MaterialApp(
                  debugShowCheckedModeBanner: false,
                  builder: build,
                  locale: locale,
                  localizationsDelegates:
                      AppLocalizations.localizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  theme: theme,
                  home: home,
                );
        },
      ),
    ),
  );
  await settle(tester);
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

const locales = <Locale>[Locale('en'), Locale('ar')];

/// The creation flow's Continue / Publish button (KAN-1093): the page's one
/// button, which the DS page does not key.
Finder classContinue() => find.byKey(DabblerCreationFlowPage.continueKey);

/// The DS draws its copy as rich text; intl spaces the time with a narrow
/// no-break space.
Finder rich(String text) => find.byWidgetPredicate(
  (w) =>
      w is RichText &&
      w.text.toPlainText().replaceAll(RegExp('[\u00a0\u202f]'), ' ').trim() ==
          text,
);
