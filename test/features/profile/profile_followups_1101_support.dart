import 'package:dabbler/data/models/profile/profile_statistics.dart';
import 'package:dabbler/data/models/profile/sports_profile.dart';
import 'package:dabbler/data/models/profile/user_profile.dart';
import 'package:dabbler/data/models/social/post.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/profile/presentation/controllers/profile_controller.dart';
import 'package:dabbler/features/profile/presentation/controllers/sports_profile_controller.dart';
import 'package:dabbler/features/profile/presentation/models/contributor_profile_data.dart';
import 'package:dabbler/features/profile/presentation/providers/contributor_profile_provider.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/profile/presentation/screens/profile/profile_screen.dart';
import 'package:dabbler/features/showup_rate/domain/showup_rate.dart';
import 'package:dabbler/features/showup_rate/providers/showup_rate_providers.dart';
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

/// The real own ProfileScreen as a Contributor, holding the design frame's
/// data (KAN-1101).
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

Sport _sport(String key, String en, String ar) =>
    Sport(id: 'sport-$key', nameEn: en, nameAr: ar, sportKey: key, emoji: 'x');

final List<Sport> kSports1101 = <Sport>[
  _sport('padel', 'Padel', 'بادل'),
  _sport('football', 'Football', 'كرة القدم'),
  _sport('basketball', 'Basketball', 'كرة السلة'),
  _sport('running', 'Running', 'الجري'),
];

ContributorEntity game1101(
  String id,
  DateTime at, {
  String? title,
  String sport = 'football',
  bool org = false,
  bool play = false,
  int? n,
  int? cap,
}) => ContributorEntity(
  kind: ContributorEntityKind.game,
  id: id,
  title: title ?? 'Game $id',
  sportId: 'sport-$sport',
  startAt: at,
  isOrganiser: org,
  takesPart: play,
  venueName: 'Al Quoz Pitches',
  rosterCount: n,
  capacity: cap,
  seriesFrequency: org ? 'weekly' : null,
);

ContributorProfileData data1101(List<ContributorEntity> games) =>
    ContributorProfileData(
      profileId: 'profile-c',
      isOwner: true,
      games: SourceData<List<ContributorEntity>>(games),
      meetups: SourceData<List<ContributorEntity>>(<ContributorEntity>[
        if (games.isNotEmpty)
          ContributorEntity(
            kind: ContributorEntityKind.meetup,
            id: 'm1',
            sportId: 'sport-padel',
            startAt: DateTime(2026),
            isOrganiser: true,
          ),
      ]),
      sports: const SourceData<List<ContributorSport>>(<ContributorSport>[]),
    );

/// The frame's list, from two and a half days before Thursday's game.
List<ContributorEntity> frameGames1101(DateTime now) => <ContributorEntity>[
  game1101('old', now.subtract(const Duration(days: 9)), play: true),
  game1101(
    'tue',
    now.add(const Duration(hours: 9)),
    title: 'Padel doubles',
    sport: 'padel',
    play: true,
    n: 3,
    cap: 4,
  ),
  game1101(
    'thu',
    now.add(const Duration(days: 2, hours: 10)),
    title: '6-a-side football',
    org: true,
    n: 10,
    cap: 12,
  ),
  game1101(
    'sat',
    now.add(const Duration(days: 4)),
    title: 'Saturday padel mix-in',
    sport: 'padel',
    org: true,
    play: true,
    n: 7,
    cap: 8,
  ),
];

Future<void> pumpOwnProfile1101(
  WidgetTester tester, {
  required Future<ContributorProfileData> Function() data,
  Locale locale = const Locale('en'),
  String name = 'Moataz',
  ShowUpRate? rate,
  List<String> played = const <String>['padel', 'football'],
  double height = 1900,
  Key? shotKey,
  List<Override> overrides = const <Override>[],
}) async {
  tester.view.physicalSize = Size(393, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final GoRouter router = GoRouter(
    routes: <RouteBase>[
      GoRoute(path: '/', builder: (_, _) => const ProfileScreen()),
      GoRoute(path: '/:rest(.*)', builder: (_, _) => const SizedBox.shrink()),
    ],
  );
  addTearDown(router.dispose);
  Future<List<Post>> posts(Ref ref, ({String profileId, int page}) p) async =>
      <Post>[];
  await tester.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        profileControllerProvider.overrideWith(
          (ref) => _Profile(
            ProfileState(
              profile: UserProfile(
                id: 'profile-c',
                userId: 'user-1',
                username: 'moatazmustapha',
                displayName: name,
                bio:
                    'Padel most weeks, football on Thursdays. I set up the '
                    'Thursday game and play in it.',
                city: 'Dubai',
                personaType: 'contributor',
                profileType: 'personal',
                primarySport: 'sport-padel',
                interests: const <String>[
                  'sport-padel',
                  'sport-basketball',
                  'sport-running',
                ],
                statistics: const ProfileStatistics(),
                createdAt: DateTime(2026),
                updatedAt: DateTime(2026),
              ),
            ),
          ),
        ),
        sportsProfileControllerProvider.overrideWith(
          (ref) => _Sports(<SportProfile>[
            for (final String key in played)
              SportProfile(
                sportId: key,
                sportName: key,
                skillLevel: SkillLevel.intermediate,
              ),
          ]),
        ),
        contributorProfileProvider.overrideWith((ref, args) => data()),
        showUpRateProvider.overrideWith((ref, id) async => rate),
        squadPlayerProfileIdProvider.overrideWith((ref) async => 'profile-c'),
        profileTakedownProvider.overrideWith((ref, id) async => false),
        myPostsCountProvider.overrideWith((ref) async => 74),
        followingCountProvider.overrideWith((ref, id) async => 212),
        followersCountProvider.overrideWith((ref, id) async => 640),
        sportsProvider.overrideWith((ref) async => kSports1101),
        userPostsProvider.overrideWith(posts),
        userCommentedPostsProvider.overrideWith(posts),
        userLikedPostsProvider.overrideWith(posts),
        userRepostedPostsProvider.overrideWith(posts),
        userActivitiesProvider.overrideWith((ref, id) => _Acts()),
        activeProfileTypeProvider.overrideWith((ref) => 'contributor'),
        availableProfilesProvider.overrideWith((ref) async => <UserProfile>[]),
        ...overrides,
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        routerConfig: router,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => DabblerToastProvider(
          child: RepaintBoundary(key: shotKey, child: child),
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
}
