import 'package:dabbler/data/models/profile/sports_profile.dart';
import 'package:dabbler/data/models/profile/user_profile.dart';
import 'package:dabbler/data/models/social/post.dart';
import 'package:dabbler/data/models/social/post_enums.dart';
import 'package:dabbler/features/games/presentation/controllers/game_counts.dart';
import 'package:dabbler/features/profile/presentation/controllers/profile_controller.dart';
import 'package:dabbler/features/profile/presentation/controllers/sports_profile_controller.dart';
import 'package:dabbler/features/profile/presentation/models/contributor_profile_data.dart';
import 'package:dabbler/features/profile/presentation/providers/contributor_profile_provider.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/profile/presentation/providers/visited_profile_providers.dart';
import 'package:dabbler/features/profile/presentation/screens/profile/profile_screen.dart';
import 'package:dabbler/features/profile/presentation/screens/profile/user_profile_screen.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile_message_action.dart';
import 'package:dabbler/features/showup_rate/domain/showup_rate.dart';
import 'package:dabbler/features/showup_rate/providers/showup_rate_providers.dart';
import 'package:dabbler/features/social/block_providers.dart';
import 'package:dabbler/features/social/providers/post_providers.dart';
import 'package:dabbler/features/social/providers/public_activity_providers.dart';
import 'package:dabbler/features/squads/presentation/squads_providers.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../support/render_mode.dart';
import 'profile_followups_1101_support.dart' show kSports1101;

/// KAN-1113: the three Contributor frames of `Profiles.dc.html`, rendered by
/// the real screens holding the frames' own data.
enum ProfileFrame { own, visitor, newUser }

class _Profile extends StateNotifier<ProfileState>
    implements ProfileController {
  _Profile(super.state);
  @override
  Future<void> loadProfile(
    String userId, {
    String? profileType,
    bool filterActive = true,
    String? profileId,
  }) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Sports extends StateNotifier<SportsProfileState>
    implements SportsProfileController {
  _Sports(List<SportProfile> profiles)
    : super(
        SportsProfileState(profiles: profiles, lastSyncTime: DateTime(2026)),
      );
  @override
  Future<void> loadSportsProfiles(String userId, {String? profileId}) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Acts extends StateNotifier<PublicActivitiesState>
    implements PublicActivitiesNotifier {
  _Acts() : super(const PublicActivitiesState(loaded: true));
  @override
  Future<void> load() async {}
  @override
  Future<void> loadMore() async {}
  @override
  Future<void> ensureLoaded() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The frame's Tuesday the 19th: the first one still ahead of the real clock,
/// which the counts are cut at.
DateTime frameTuesday() {
  final DateTime now = DateTime.now();
  for (int m = 0; ; m++) {
    final DateTime d = DateTime(now.year, now.month + m, 19);
    if (d.weekday == DateTime.tuesday && d.isAfter(now)) return d;
  }
}

ContributorEntity _game(
  int i, {
  required bool play,
  required bool org,
  required int minutes,
}) {
  final DateTime at = DateTime(2025, 1, 1, 18).add(Duration(days: i));
  return ContributorEntity(
    kind: ContributorEntityKind.game,
    id: 'past-$i',
    sportId: i.isEven ? 'sport-padel' : 'sport-football',
    startAt: at,
    endAt: at.add(Duration(minutes: minutes)),
    takesPart: play,
    isOrganiser: org,
  );
}

/// The three games of the frame's Upcoming list.
List<ContributorEntity> frameUpcoming() {
  final DateTime tue = frameTuesday();
  ContributorEntity g(
    String id,
    String title,
    DateTime at,
    String venue,
    int n,
    int cap,
    String sport, {
    bool org = false,
    bool play = false,
  }) => ContributorEntity(
    kind: ContributorEntityKind.game,
    id: id,
    title: title,
    sportId: 'sport-$sport',
    startAt: at,
    endAt: at.add(const Duration(hours: 1)),
    isOrganiser: org,
    takesPart: play,
    venueName: venue,
    rosterCount: n,
    capacity: cap,
    seriesFrequency: org ? 'weekly' : null,
  );
  DateTime on(int day, int hour) => DateTime(tue.year, tue.month, day, hour);
  return <ContributorEntity>[
    g(
      'tue',
      'Padel doubles',
      on(19, 19),
      'Reform Padel Club',
      3,
      4,
      'padel',
      play: true,
    ),
    g(
      'thu',
      '6-a-side football',
      on(21, 20),
      'Al Quoz Pitches',
      10,
      12,
      'football',
      org: true,
    ),
    g(
      'sat',
      'Saturday padel mix-in',
      on(23, 9),
      'Reform Padel Club',
      7,
      8,
      'padel',
      org: true,
      play: true,
    ),
  ];
}

/// 89 games and meetups, 64 played, 38 organised, 1,130 minutes.
ContributorProfileData frameData({required bool isNew, bool owner = true}) =>
    ContributorProfileData(
      profileId: 'profile-c',
      isOwner: owner,
      games: SourceData<List<ContributorEntity>>(
        isNew
            ? const <ContributorEntity>[]
            : <ContributorEntity>[
                for (int i = 0; i < 86; i++)
                  _game(
                    i,
                    play: i < 64,
                    org: i >= 50,
                    minutes: i == 0 ? 185 : 15,
                  ),
                ...frameUpcoming(),
              ],
      ),
      meetups: const SourceData<List<ContributorEntity>>(<ContributorEntity>[]),
      sports: SourceData<List<ContributorSport>>(<ContributorSport>[
        if (!isNew) ...const <ContributorSport>[
          ContributorSport(sportId: 'sport-padel', sportKey: 'padel'),
          ContributorSport(sportId: 'sport-football', sportKey: 'football'),
        ],
      ]),
    );

/// The lists under the bento show the frame's games, not the 36 past ones
/// behind the Organised figure: two ahead, one ended, and one more, so View
/// all has something to show.
GameCounts _lists(bool isNew) {
  final DateTime now = frameTuesday();
  ContributorEntity past(String id, String title, String venue, int days) {
    final DateTime at = DateTime(now.year, now.month, now.day - days, 19, 30);
    return ContributorEntity(
      kind: ContributorEntityKind.game,
      id: id,
      title: title,
      sportId: 'sport-football',
      startAt: at,
      endAt: at.add(const Duration(hours: 1)),
      isOrganiser: true,
      venueName: venue,
      rosterCount: 10,
      capacity: 10,
    );
  }

  return buildContributorScope(
    games: isNew
        ? const <ContributorEntity>[]
        : <ContributorEntity>[
            ...frameUpcoming(),
            past('five', 'Tuesday 5-a-side', 'Dubai Sports City', 21),
            past('older', 'Older game', 'Dubai Sports City', 28),
          ],
    meetups: const <ContributorEntity>[],
    now: now,
  ).counts;
}

UserProfile _moataz(bool isNew, {String? city = 'Dubai'}) => UserProfile(
  id: 'profile-c',
  userId: 'user-1',
  username: 'moatazmustapha',
  displayName: 'Moataz',
  bio: isNew
      ? 'New to Dabbler. Looking for padel and football in Dubai.'
      : 'Padel most weeks, football on Thursdays. I set up the '
            'Thursday game and play in it.',
  city: city,
  personaType: 'contributor',
  profileType: 'personal',
  primarySport: 'sport-padel',
  interests: isNew
      ? const <String>['sport-football', 'sport-padel']
      : const <String>['sport-padel', 'sport-basketball', 'sport-running'],
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

Post framePost(
  String id,
  String body,
  Duration ago,
  int likes,
  int replies,
  int v,
) {
  final DateTime at = DateTime.now().subtract(ago);
  return Post(
    id: id,
    authorProfileId: 'profile-c',
    authorUserId: 'user-1',
    authorDisplayName: 'Moataz',
    authorUsername: 'moatazmustapha',
    personaTypeSnapshot: 'contributor',
    kind: PostKind.original,
    visibility: PostVisibility.public,
    body: body,
    likeCount: likes,
    commentCount: replies,
    viewCount: v,
    createdAt: at,
    updatedAt: at,
  );
}

Map<String, dynamic> _person(String id, String name) => <String, dynamic>{
  'id': id,
  'user_id': 'u-$id',
  'display_name': name,
  'username': id,
};

const Key kFrameShot = Key('frame-shot');

Future<List<String>> pumpProfileFrame(
  WidgetTester tester,
  ProfileFrame frame, {
  Locale locale = const Locale('en'),
  double height = 1800,
  bool withPosts = true,
  String? city = 'Dubai',
  ShowUpRate? rate = const ShowUpRate(
    confirmed: 25,
    attended: 24,
    noShows: 1,
    rate: 96,
    enough: true,
  ),
  Future<ContributorProfileData> Function()? data,
  // KAN-1115: the Partner frames bring their own profile, posts and reads.
  UserProfile? profile,
  List<Post>? framePosts,
  List<String> played = const <String>['padel', 'football'],
  List<Override> extra = const <Override>[],
  DateTime? now,
}) async {
  final bool isNew = frame == ProfileFrame.newUser;
  final bool visitor = frame == ProfileFrame.visitor;
  tester.view.physicalSize = Size(393, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final List<String> pushed = <String>[];
  final DateTime tue = frameTuesday();
  final GoRouter router = GoRouter(
    routes: <RouteBase>[
      GoRoute(
        path: '/',
        builder: (_, _) => visitor
            ? const UserProfileScreen(userId: 'user-1')
            // Tuesday morning, two days and some hours before Thursday's game.
            : ProfileScreen(
                now: now ?? tue.add(const Duration(hours: 9, minutes: 41)),
              ),
      ),
      GoRoute(
        path: '/:rest(.*)',
        builder: (_, s) {
          pushed.add(s.uri.toString());
          return const SizedBox.shrink();
        },
      ),
    ],
  );
  addTearDown(router.dispose);
  Future<List<Post>> none(Ref ref, ({String profileId, int page}) p) async =>
      <Post>[];
  final List<Post> posts = framePosts != null
      ? framePosts
      : isNew || !withPosts
      ? <Post>[]
      : <Post>[
          framePost(
            'post-1',
            'Thursday football at Al Quoz still needs two. I am playing too, '
                'so it will not be one-sided.',
            const Duration(hours: 2),
            18,
            14,
            1100,
          ),
          framePost(
            'post-2',
            'Lost 4-6 in the second set at Reform. Good game, better company.',
            const Duration(days: 2),
            39,
            8,
            1600,
          ),
        ];
  await tester.pumpWidget(
    ProviderScope(
      key: ValueKey<String>('$frame$locale'),
      overrides: <Override>[
        profileControllerProvider.overrideWith(
          (ref) => _Profile(
            ProfileState(profile: profile ?? _moataz(isNew, city: city)),
          ),
        ),
        visitedProfileControllerProvider.overrideWith(
          (ref, key) => _Profile(
            ProfileState(profile: profile ?? _moataz(false, city: city)),
          ),
        ),
        visitedSportsProfileControllerProvider.overrideWith(
          (ref, key) => _Sports(<SportProfile>[]),
        ),
        sportsProfileControllerProvider.overrideWith(
          (ref) => _Sports(<SportProfile>[
            if (!isNew)
              for (final String key in played)
                SportProfile(
                  sportId: key,
                  sportName: key,
                  skillLevel: SkillLevel.intermediate,
                ),
          ]),
        ),
        contributorProfileProvider.overrideWith(
          (ref, args) =>
              (data ?? () async => frameData(isNew: isNew, owner: !visitor))(),
        ),
        profileGameCountsProvider.overrideWith(
          (ref, args) async => _lists(isNew),
        ),
        showUpRateProvider.overrideWith((ref, id) async => rate),
        squadPlayerProfileIdProvider.overrideWith((ref) async => null),
        profileTakedownProvider.overrideWith((ref, id) async => false),
        myPostsCountProvider.overrideWith((ref) async => isNew ? 0 : 74),
        followingCountProvider.overrideWith((ref, id) async => isNew ? 3 : 212),
        followersCountProvider.overrideWith((ref, id) async => isNew ? 0 : 640),
        visitedFollowingCountProvider.overrideWith((ref, id) async => 212),
        visitedFollowersCountProvider.overrideWith((ref, id) async => 640),
        visitedPostsCountProvider.overrideWith((ref, id) async => 74),
        sportsProvider.overrideWith((ref) async => kSports1101),
        userPostsProvider.overrideWith((ref, p) async => posts),
        userCommentedPostsProvider.overrideWith(none),
        userLikedPostsProvider.overrideWith(none),
        userRepostedPostsProvider.overrideWith(none),
        userActivitiesProvider.overrideWith((ref, id) => _Acts()),
        activeProfileTypeProvider.overrideWith((ref) => 'contributor'),
        availableProfilesProvider.overrideWith((ref) async => <UserProfile>[]),
        profileMessageActionFlagsProvider.overrideWithValue((
          messaging: true,
          direct: true,
        )),
        profileMessageViewerIdProvider.overrideWithValue('u-me'),
        currentUserProvider.overrideWithValue(null),
        myProfileIdProvider.overrideWith((ref) async => 'p-me'),
        isFollowingProvider.overrideWith((ref, key) async => false),
        isBlockedProvider.overrideWith((ref, key) async => false),
        isUserBlockedProvider.overrideWith((ref, id) async => false),
        followersListProvider.overrideWith(
          (ref, id) async => <Map<String, dynamic>>[
            _person('aisha', 'Aisha Khan'),
            _person('rami', 'Rami Haddad'),
            _person('leo', 'Leo Fernandes'),
            for (int i = 0; i < 3; i++) _person('k$i', 'Known $i'),
            _person('stranger', 'Stranger'),
          ],
        ),
        followingListProvider.overrideWith(
          (ref, id) async => <Map<String, dynamic>>[
            _person('aisha', 'Aisha Khan'),
            _person('rami', 'Rami Haddad'),
            _person('leo', 'Leo Fernandes'),
            for (int i = 0; i < 3; i++) _person('k$i', 'Known $i'),
            _person('other', 'Other'),
          ],
        ),
        ...extra,
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        routerConfig: router,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => DabblerToastProvider(
          child: RepaintBoundary(key: kFrameShot, child: child),
        ),
        theme: DabblerDesignSystemTheme.withFonts(
          DabblerDesignSystemTheme.withTokens(renderThemeBase()),
          locale: locale,
        ),
      ),
    ),
  );
  for (int i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  return pushed;
}
