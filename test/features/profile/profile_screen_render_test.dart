import 'dart:io';
import 'dart:ui' as ui;

import 'package:dabbler/data/models/profile/profile_statistics.dart';
import 'package:dabbler/data/models/profile/sports_profile.dart';
import 'package:dabbler/data/models/profile/user_profile.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/profile/domain/services/persona_service.dart';
import 'package:dabbler/features/profile/presentation/controllers/profile_controller.dart';
import 'package:dabbler/features/profile/presentation/controllers/sports_profile_controller.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/profile/presentation/screens/profile/profile_screen.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/own_profile_feed.dart';
import 'package:dabbler/features/social/providers/post_providers.dart';
import 'package:dabbler/features/social/providers/public_activity_providers.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/data/models/social/post.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../home/home_test_harness.dart';
import '../../support/render_mode.dart';

const String _shotsDir = String.fromEnvironment(
  'PROFILE_SHOTS_DIR',
  defaultValue: '$kShotsRoot/profile',
);
const Key _key = Key('shot');

Future<void> _shoot(WidgetTester tester, String name) async {
  await tester.runAsync(() async {
    final RenderRepaintBoundary boundary =
        tester.renderObject(find.byKey(_key)) as RenderRepaintBoundary;
    final ui.Image image = await boundary.toImage(pixelRatio: 2);
    final ByteData? png = await image.toByteData(
      format: ui.ImageByteFormat.png,
    );
    Directory(_shotsDir).createSync(recursive: true);
    File('$_shotsDir/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}

class _Profile extends StateNotifier<ProfileState>
    implements ProfileController {
  _Profile(super.state);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Sports extends StateNotifier<SportsProfileState>
    implements SportsProfileController {
  _Sports(List<SportProfile> profiles)
    : super(
        SportsProfileState(profiles: profiles, lastSyncTime: DateTime(2026)),
      );
  _Sports.state(super.state);
  void set(SportsProfileState next) => state = next;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Persona extends PersonaServiceNotifier {
  _Persona(PersonaState initial) : super(Supabase.instance.client) {
    state = initial;
  }
  @override
  Future<void> fetchUserPersonas() async {}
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

UserProfile _profile(String persona, {String? name}) => UserProfile(
  id: 'profile-$persona',
  userId: 'user-1',
  username: 'moataz.m',
  displayName: name ?? 'Moataz Mustapha',
  bio: 'Five-a-side on Thursdays, padel when the courts are free.',
  age: 29,
  city: 'Dubai',
  personaType: persona,
  profileType: 'personal',
  primarySport: 'sport-football',
  preferredSport: 'sport-padel',
  interests: const ['sport-football', 'sport-padel', 'sport-basketball'],
  statistics: const ProfileStatistics(
    totalGamesPlayed: 99,
    totalHoursPlayed: 24.5,
    averageRating: 4.6,
  ),
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

const List<Sport> _sports = [
  Sport(
    id: 'sport-football',
    nameEn: 'Football',
    sportKey: 'football',
    emoji: 'x',
  ),
  Sport(id: 'sport-padel', nameEn: 'Padel', sportKey: 'padel', emoji: 'x'),
  Sport(
    id: 'sport-basketball',
    nameEn: 'Basketball',
    sportKey: 'basketball',
    emoji: 'x',
  ),
];

Future<void> _pump(
  WidgetTester tester, {
  required ProfileState profileState,
  Locale locale = const Locale('en'),
  bool takedown = false,
  bool postsError = false,
  PersonaState personaState = const PersonaState(),
  List<UserProfile> available = const [],
  List<SportProfile>? cards,
  _Sports? sports,
}) async {
  tester.view.physicalSize = const Size(393, 852);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, __) => const ProfileScreen()),
      GoRoute(path: '/:rest(.*)', builder: (_, __) => const SizedBox.shrink()),
    ],
  );
  addTearDown(router.dispose);

  Future<List<Post>> posts(Ref ref, ({String profileId, int page}) p) async {
    if (postsError) throw StateError('offline');
    return <Post>[];
  }

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        profileControllerProvider.overrideWith((ref) => _Profile(profileState)),
        sportsProfileControllerProvider.overrideWith(
          (ref) =>
              sports ??
              _Sports(
                cards ??
                    (profileState.profile?.personaType == 'player'
                        ? const <SportProfile>[
                            SportProfile(
                              sportId: 'sport-football',
                              sportName: 'Football',
                              skillLevel: SkillLevel.advanced,
                              isPrimarySport: true,
                              gamesPlayed: 40,
                              averageRating: 4.6,
                            ),
                            SportProfile(
                              sportId: 'sport-padel',
                              sportName: 'Padel',
                              skillLevel: SkillLevel.advanced,
                              isPrimarySport: true,
                              gamesPlayed: 35,
                              averageRating: 4.6,
                            ),
                            SportProfile(
                              sportId: 'sport-basketball',
                              sportName: 'Basketball',
                              skillLevel: SkillLevel.intermediate,
                              isPrimarySport: true,
                              gamesPlayed: 24,
                              averageRating: 4.6,
                            ),
                          ]
                        : const <SportProfile>[]),
              ),
        ),
        profileTakedownProvider.overrideWith((ref, id) async => takedown),
        myPostsCountProvider.overrideWith((ref) async => 12),
        followingCountProvider.overrideWith((ref, id) async => 48),
        followersCountProvider.overrideWith((ref, id) async => 1204),
        sportsProvider.overrideWith((ref) async => _sports),
        userPostsProvider.overrideWith(posts),
        userCommentedPostsProvider.overrideWith(posts),
        userLikedPostsProvider.overrideWith(posts),
        userRepostedPostsProvider.overrideWith(posts),
        userActivitiesProvider.overrideWith((ref, id) => _Acts()),
        activeProfileTypeProvider.overrideWith(
          (ref) => profileState.profile?.personaType,
        ),
        availableProfilesProvider.overrideWith((ref) async => available),
        personaServiceProvider.overrideWith((ref) => _Persona(personaState)),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        builder: (context, child) => DabblerToastProvider(
          child: RepaintBoundary(key: _key, child: child),
        ),
        routerConfig: router,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: DabblerDesignSystemTheme.withFonts(
          DabblerDesignSystemTheme.withTokens(renderThemeBase()),
          locale: locale,
        ),
      ),
    ),
  );
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(() async {
    await initHomeTestSupabase();
    await loadRenderFonts();
  });

  // KAN-1064 (staging): while the cards load, Profile shows a placeholder,
  // never "No sports added yet" or a 0 sports count; then the real values.
  testWidgets('cards loading shows no empty state, then both sports', (
    tester,
  ) async {
    final sports = _Sports.state(const SportsProfileState(isLoading: true));
    await _pump(
      tester,
      profileState: ProfileState(profile: _profile('player')),
      sports: sports,
    );
    final l10n = AppLocalizations.of(
      tester.element(find.byType(ProfileScreen)),
    );
    expect(find.text(l10n.profile_empty_no_sports), findsNothing);
    expect(
      find.descendant(
        of: find.byType(DabblerStatTile),
        matching: find.text('0'),
      ),
      findsNothing,
    );
    expect(find.byType(DabblerSkeleton), findsWidgets);

    sports.set(
      SportsProfileState(
        lastSyncTime: DateTime(2026),
        profiles: const <SportProfile>[
          SportProfile(
            sportId: 'football',
            sportName: 'Football',
            skillLevel: SkillLevel.advanced,
            gamesPlayed: 3,
          ),
          SportProfile(
            sportId: 'padel',
            sportName: 'Padel',
            skillLevel: SkillLevel.advanced,
            gamesPlayed: 2,
          ),
        ],
      ),
    );
    await _settle(tester);
    expect(find.text(l10n.profile_empty_no_sports), findsNothing);
    expect(find.byType(DabblerSkeleton), findsNothing);
    expect(find.text('Football · Padel'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(DabblerStatTile),
        matching: find.text('2'),
      ),
      findsOneWidget,
    );
  });

  // KAN-1061 (staging): cards from the database carry the sport's text key
  // (`sport_profiles.sport`) as sportId, not its UUID.
  testWidgets('a contributor with two active cards shows both, count 2', (
    tester,
  ) async {
    await _pump(
      tester,
      profileState: ProfileState(
        profile: _profile(
          'contributor',
        ).copyWith(interests: const ['sport-football']),
      ),
      cards: const <SportProfile>[
        SportProfile(
          sportId: 'football',
          sportName: 'Football',
          skillLevel: SkillLevel.advanced,
        ),
        SportProfile(
          sportId: 'padel',
          sportName: 'Padel',
          skillLevel: SkillLevel.intermediate,
        ),
      ],
    );
    expect(tester.takeException(), isNull);
    for (final name in ['Football', 'Padel']) {
      expect(
        find.byWidgetPredicate((w) => w is DabblerChip && w.label == name),
        findsWidgets,
      );
    }
    expect(find.text('Sports played'), findsOneWidget);
    expect(find.text('2'), findsWidgets);
  });

  // KAN-1061: My sports and the sports count come from the active cards,
  // not from interests.
  testWidgets('My sports are active cards only, not interests', (tester) async {
    final UserProfile p = _profile(
      'player',
    ).copyWith(interests: const ['sport-football', 'sport-padel']);
    await _pump(
      tester,
      profileState: ProfileState(profile: p),
      cards: const <SportProfile>[
        SportProfile(
          sportId: 'sport-football',
          sportName: 'Football',
          skillLevel: SkillLevel.advanced,
          gamesPlayed: 4,
        ),
      ],
    );
    expect(tester.takeException(), isNull);
    expect(
      find.byWidgetPredicate((w) => w is DabblerChip && w.label == 'Padel'),
      findsNothing,
    );
    expect(
      find.byWidgetPredicate((w) => w is DabblerChip && w.label == 'Football'),
      findsWidgets,
    );
    final Finder sportsTile = find.text('Sports played');
    expect(sportsTile, findsOneWidget);
    expect(find.text('1'), findsWidgets);
    expect(find.textContaining('Padel'), findsNothing);
  });

  for (final Locale locale in const <Locale>[Locale('en'), Locale('ar')]) {
    final String dir = locale.languageCode == 'ar' ? 'rtl' : 'ltr';

    for (final String persona in const [
      'player',
      'organiser',
      'host',
      'socialiser',
    ]) {
      testWidgets('profile renders for $persona - $dir', (tester) async {
        await _pump(
          tester,
          locale: locale,
          profileState: ProfileState(profile: _profile(persona)),
        );
        expect(tester.takeException(), isNull);
        expect(find.byType(DabblerPage), findsOneWidget);
        expect(find.byType(DabblerTabs), findsOneWidget);
        expect(find.byType(DabblerAvatar), findsWidgets);
        await _shoot(tester, 'profile-$persona-$dir');
      });
    }

    testWidgets('profile loading - $dir', (tester) async {
      await _pump(tester, locale: locale, profileState: const ProfileState());
      expect(tester.takeException(), isNull);
      expect(find.byType(DabblerSpinner), findsWidgets);
      await _shoot(tester, 'profile-loading-$dir');
    });

    testWidgets('profile posts error - $dir', (tester) async {
      await _pump(
        tester,
        locale: locale,
        postsError: true,
        profileState: ProfileState(profile: _profile('player')),
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(DabblerEmptyState), findsWidgets);
      await _shoot(tester, 'profile-error-$dir');
    });

    testWidgets('profile takedown - $dir', (tester) async {
      await _pump(
        tester,
        locale: locale,
        takedown: true,
        profileState: ProfileState(profile: _profile('player')),
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(DabblerEmptyState), findsOneWidget);
      await _shoot(tester, 'profile-takedown-$dir');
    });

    testWidgets(
      'profile tabs switch; owner has no Activity tab (KAN-852) - $dir',
      (tester) async {
        await _pump(
          tester,
          locale: locale,
          profileState: ProfileState(profile: _profile('player')),
        );
        final l10n = AppLocalizations.of(
          tester.element(find.byType(ProfileScreen)),
        );
        // The owner's personal activity moved to Home bell -> Activity log.
        expect(find.text(l10n.profile_tab_activity), findsNothing);
        await tester.ensureVisible(find.text(l10n.profile_tab_replies));
        await tester.tap(find.text(l10n.profile_tab_replies));
        await _settle(tester);
        expect(tester.takeException(), isNull);
        expect(find.text(l10n.profile_empty_no_replies), findsOneWidget);
      },
    );

    testWidgets('visitor feed keeps the Activity tab (KAN-852) - $dir', (
      tester,
    ) async {
      Future<List<Post>> none(
        Ref ref,
        ({String profileId, int page}) p,
      ) async => <Post>[];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            userPostsProvider.overrideWith(none),
            userCommentedPostsProvider.overrideWith(none),
            userLikedPostsProvider.overrideWith(none),
            userRepostedPostsProvider.overrideWith(none),
            userActivitiesProvider.overrideWith((ref, id) => _Acts()),
          ],
          child: MaterialApp(
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: DabblerDesignSystemTheme.withFonts(
              DabblerDesignSystemTheme.withTokens(renderThemeBase()),
              locale: locale,
            ),
            home: const Scaffold(
              body: SingleChildScrollView(
                child: OwnProfileFeed(profileId: 'someone-else'),
              ),
            ),
          ),
        ),
      );
      await _settle(tester);
      final l10n = AppLocalizations.of(
        tester.element(find.byType(OwnProfileFeed)),
      );
      await tester.ensureVisible(find.text(l10n.profile_tab_activity));
      await tester.tap(find.text(l10n.profile_tab_activity));
      await _settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.text(l10n.profile_empty_no_activity), findsOneWidget);
    });
  }
}
