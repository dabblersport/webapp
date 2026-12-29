/// The real shell with the five real tabs, every source faked, at any window
/// size: the pages of Web layout 1 (KAN-1127).
library;

import 'package:dabbler/core/maps/map_config.dart';
import 'package:dabbler/data/models/feed/feed_item.dart';
import 'package:dabbler/data/models/games/game.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/classes/data/class_cancel_seen.dart';
import 'package:dabbler/features/classes/domain/class_models.dart';
import 'package:dabbler/features/classes/presentation/providers/class_history_providers.dart';
import 'package:dabbler/features/classes/presentation/providers/classes_providers.dart';
import 'package:dabbler/features/classes/presentation/screens/classes_screen.dart';
import 'package:dabbler/features/explore/presentation/screens/venues_screen.dart';
import 'package:dabbler/features/games/data/models/nearby_game_model.dart';
import 'package:dabbler/features/games/presentation/providers/nearby_games_provider.dart';
import 'package:dabbler/features/location/domain/models/nearby_sort_order.dart';
import 'package:dabbler/features/location/providers/listing_city.dart';
import 'package:dabbler/features/meetups/domain/models/meetup_models.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_create_entry.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_filters.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_providers.dart';
import 'package:dabbler/features/news/providers/news_providers.dart';
import 'package:dabbler/features/play/presentation/screens/play_screen.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/social/presentation/screens/real_friends_screen.dart';
import 'package:dabbler/features/social/providers/feed_notifier.dart';
import 'package:dabbler/features/social/providers/post_providers.dart';
import 'package:dabbler/features/sports/presentation/providers/my_sports_provider.dart';
import 'package:dabbler/features/venues/data/models/venue_with_sport_model.dart';
import 'package:dabbler/features/venues/presentation/providers/venues_with_sports_providers.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../classes/classes_harness.dart';
import '../meetups/meetup_screens_harness.dart' hide settle;
import 'home_measure_fixtures.dart' show framePost;
import 'home_test_harness.dart';

const Size phoneWindow = Size(390, 844);
const Size mediumWindow = Size(768, 1024);
const Size wideWindow = Size(1440, 900);

const List<Sport> _sports = <Sport>[
  Sport(
    id: 's1',
    nameEn: 'Football',
    nameAr: 'كرة القدم',
    sportKey: 'football',
  ),
  Sport(id: 's2', nameEn: 'Padel', nameAr: 'بادل', sportKey: 'padel'),
];

List<Game> webGames(int count) => <Game>[
  for (var i = 1; i <= count; i++)
    Game(
      id: 'u$i',
      title: 'Thursday football $i',
      description: '',
      sport: 'Football',
      venueName: 'Al Quoz Pitch 3',
      scheduledDate: DateTime.now().add(Duration(days: i)),
      startTime: '18:00',
      endTime: '19:30',
      minPlayers: 2,
      maxPlayers: 10,
      currentPlayers: 4,
      organizerId: 'o',
      skillLevel: 'mixed',
      pricePerPlayer: 0,
      status: GameStatus.upcoming,
      isPublic: true,
      allowsWaitlist: false,
      checkInEnabled: false,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    ),
];

/// Classes across several days of the fake clock's month ([kNow]).
FakeClassesDataSource webClasses([int count = 14]) =>
    FakeClassesDataSource()
      ..listRows = <Map<String, dynamic>>[
        for (var i = 0; i < count; i++)
          classRow(
            id: 'c$i',
            title: 'Padel Fundamentals $i',
            start: DateTime(2030, 1, 5 + i ~/ 5, 12 + i % 5),
          ),
      ];

/// The viewer's booked classes, as the Upcoming row and Home's panel read them.
List<ClassUpcomingItem> webMyClasses(int count) => <ClassUpcomingItem>[
  for (var i = 0; i < count; i++)
    (
      row: MyClassRow.fromJson(<String, dynamic>{
        ...classRow(
          id: 'mine$i',
          title: 'Junior Football Skills $i',
          start: DateTime(2030, 1, 6 + i, 18),
          myStatus: 'booked',
        ),
        'booked_count': 4,
        'status': 'open',
      }),
      hosting: false,
    ),
];

/// Pumps the shell in a window of [size], on Home.
Future<void> pumpWeb(
  WidgetTester tester, {
  required Size size,
  Locale locale = const Locale('en'),
  Brightness? brightness,
  Key? boundaryKey,
  int games = 2,
  int classes = 4,
  int venues = 14,
  List<RouteBase> routes = const <RouteBase>[],
  List<Override> more = const <Override>[],
  int listed = 8,
  int meetupRows = 6,
  int classRows = 14,
  NewsTabState newsState = const NewsTabState(isLoading: true),
}) async {
  final meetups = FakeMeetupRepository()
    ..list = <MeetupListItem>[
      for (var i = 0; i < meetupRows; i++)
        meetupRow(
          'm$i',
          title: 'Sunrise run $i',
          startsIn: Duration(hours: 5 + i),
        ),
    ];
  await pumpHome(
    tester,
    size: size,
    locale: locale,
    brightness: brightness,
    boundaryKey: boundaryKey,
    inShell: true,
    routes: routes,
    locationName: locale.languageCode == 'ar' ? 'أبراج بحيرات جميرا' : 'JLT',
    newsState: newsState,
    upcoming: webGames(games),
    feedState: FeedData(
      items: <FeedItem>[
        for (var i = 0; i < 30; i++)
          FeedPostItem(framePost('p$i', 'Name $i', 'Body $i', 'football', 1)),
      ],
      hasMore: false,
    ),
    tabs: <String, Widget>{
      '/community': const RealFriendsScreen(initialTab: 1),
      '/venues': const VenuesScreen(),
      '/play': const PlayScreen(),
      '/classes': ClassesScreen(onOpen: (_) {}),
    },
    overrides: <Override>[
      followersListProvider.overrideWith((ref, id) async => const []),
      followingListProvider.overrideWith((ref, id) async => const []),
      meetupActorProfileIdProvider.overrideWithValue(null),
      meetupsEnabledProvider.overrideWithValue(true),
      activeChallengeSportsByProfileCountryProvider.overrideWith(
        (ref) async => _sports,
      ),
      activeSportsByProfileCountryProvider.overrideWith((ref) async => _sports),
      nearbyGamesProvider.overrideWith(
        (ref, p) async => <NearbyGameModel>[
          for (var i = 1; i <= listed; i++)
            NearbyGameModel(
              id: 'g$i',
              title: 'Evening game $i',
              sportName: 'Football',
              scheduledAt: DateTime.now().add(Duration(hours: 3 + i)),
              status: 'upcoming',
              venueName: 'Dubai Sports City',
              distanceMeters: 2000.0 + i * 100,
              playerCount: 6,
              spotsRemaining: 4,
              isPublic: true,
            ),
        ],
      ),
      listingCityAreaIdsProvider.overrideWith((ref, city) async => ['a1']),
      myPinnedGamesProvider.overrideWith(
        (ref, s) async => const <NearbyGameModel>[],
      ),
      venuesBySportWithFiltersProvider.overrideWith(
        (ref, f) async => <VenueWithSportModel>[
          for (var i = 1; i <= venues; i++)
            VenueWithSportModel(
              id: 'v$i',
              sportId: 's1',
              nameEn: 'Court $i',
              nameAr: 'ملعب $i',
              city: 'Dubai',
              rating: 4.5,
              ratingCount: 12,
            ),
        ],
      ),
      nearbyGamesFilterEnabledProvider.overrideWith((ref) => true),
      nearbyGameSortProvider.overrideWith(
        (ref) => NearbySortOrder.defaultOrder,
      ),
      meetupRepositoryProvider.overrideWithValue(meetups),
      meetupRadiusProvider.overrideWith((ref) => 5000),
      isFollowingProvider.overrideWith((ref, p) async => false),
      classesDataSourceProvider.overrideWithValue(webClasses(classRows)),
      mySportsNowProvider.overrideWithValue(MySports.none),
      mySportsNavProvider.overrideWithValue(MySports.none),
      mapTileLayerOverrideProvider.overrideWithValue(
        () => const SizedBox.shrink(),
      ),
      classesNowProvider.overrideWithValue(() => kNow),
      classesOriginProvider.overrideWithValue(null),
      classMyUpcomingProvider.overrideWith(
        (ref) async => webMyClasses(classes),
      ),
      classCancelSeenProvider.overrideWithValue(
        ClassCancelSeen(() => throw StateError('no store')),
      ),
      ...more,
    ],
  );
  await settle(tester);
}

/// Opens a tab from the side navigation (medium and wide windows).
Future<void> openTab(WidgetTester tester, String id) async {
  await tester.tap(find.byKey(DabblerSideNavigation.itemKeyFor(id)));
  await settle(tester);
}

Future<void> resize(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  await settle(tester);
}

/// Lets the pages load and the short animations run out.
Future<void> settleWeb(WidgetTester tester) => settle(tester);

void goTo(BuildContext context, String location) =>
    GoRouter.of(context).go(location);
