// KAN-1065: fakes and a pump helper for the Squads screen tests.

import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/core/fp/result.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/data/models/squad.dart';
import 'package:dabbler/data/models/squad_invite.dart';
import 'package:dabbler/data/models/squad_join_request.dart';
import 'package:dabbler/data/models/squad_member.dart';
import 'package:dabbler/data/repositories/squads_repository.dart';
import 'package:dabbler/features/social/providers.dart';
import 'package:dabbler/features/social/providers/post_providers.dart'
    show sportsProvider;
import 'package:dabbler/features/squads/presentation/squads_providers.dart';
import 'package:dabbler/features/squads/data/squad_people_source.dart';
import 'package:dabbler/features/squads/domain/squad_view.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

const me = 'u-me';
const myProfile = 'p-me';

const football = Sport(
  id: 's1',
  nameEn: 'Football',
  nameAr: 'كرة القدم',
  sportKey: 'football',
);
const padel = Sport(
  id: 's2',
  nameEn: 'Padel',
  nameAr: 'بادل',
  sportKey: 'padel',
);

Squad squad({String id = 'sq1', String owner = me, String name = 'Night FC'}) =>
    Squad(
      id: id,
      sport: 'football',
      ownerUserId: owner,
      name: name,
      isActive: true,
      createdAt: DateTime(2026, 12),
      updatedAt: DateTime(2026, 12),
      createdByUserId: owner,
      city: 'Dubai',
    );

SquadMember member(String user, String profile, {String role = 'member'}) =>
    SquadMember(
      squadId: 'sq1',
      profileId: profile,
      userId: user,
      role: role,
      joinedAt: DateTime(2026, 12, user.length),
      status: 'active',
    );

class FakeSquadsRepo implements SquadsRepository {
  List<Squad> squads = [];
  Map<String, List<SquadMember>> members = {};
  List<SquadInvite> invites = [];
  List<SquadJoinRequest> requests = [];
  List<SquadJoinRequest> myRequests = [];
  Failure? fail;
  Result<String, Failure> createResult = Ok('new-id');
  final List<String> calls = [];

  Result<String, Failure> _write(String call) {
    calls.add(call);
    return fail == null ? Ok('ok') : Err(fail!);
  }

  @override
  Future<Result<List<Squad>, Failure>> mySquads() async => Ok(squads);

  @override
  Future<Result<Squad, Failure>> getSquadById(String id) async {
    final s = squads.where((s) => s.id == id).firstOrNull;
    return s == null ? Err(const NotFoundFailure(message: 'nf')) : Ok(s);
  }

  @override
  Future<Result<List<SquadMember>, Failure>> listMembers(String id) async =>
      Ok(members[id] ?? const []);

  @override
  Future<Result<List<SquadInvite>, Failure>> mySquadInvites() async =>
      Ok(invites);

  @override
  Future<Result<List<SquadJoinRequest>, Failure>> squadJoinRequests(
    String squadId,
  ) async => Ok(requests);

  @override
  Future<Result<List<SquadJoinRequest>, Failure>> listMyJoinRequests() async =>
      Ok(myRequests);

  @override
  Future<Result<String, Failure>> createSquad({
    required String sport,
    required String name,
    String? bio,
    String? logoUrl,
    String listingVisibility = 'public',
    String joinPolicy = 'request',
    int? maxMembers,
    String? city,
  }) async {
    calls.add('create:$sport:$name:$city:$maxMembers');
    return createResult;
  }

  @override
  Future<Result<String, Failure>> inviteToSquad({
    required String squadId,
    required String toProfileId,
    DateTime? expiresAt,
  }) async => _write('invite:$toProfileId');

  @override
  Future<Result<String, Failure>> respondToInvite({
    required String inviteId,
    required String action,
    required String profileId,
  }) async => _write('respond:$inviteId:$action:$profileId');

  @override
  Future<Result<String, Failure>> requestJoin({
    required String squadId,
    required String profileId,
    String? message,
    String? linkToken,
  }) async {
    calls.add('join:$squadId:$profileId');
    if (fail != null) return Err(fail!);
    myRequests = [
      ...myRequests,
      SquadJoinRequest(
        id: 'r-$squadId',
        squadId: squadId,
        userId: me,
        profileId: profileId,
        status: 'pending',
        createdAt: DateTime(2026, 12),
      ),
    ];
    return Ok('pending');
  }

  @override
  Future<Result<String, Failure>> addMember({
    required String squadId,
    required String profileId,
    bool asCaptain = false,
  }) async => _write('add:$profileId');

  @override
  Future<Result<String, Failure>> removeMember({
    required String squadId,
    required String profileId,
  }) async => _write('remove:$profileId');

  @override
  Future<Result<String, Failure>> deleteSquad({
    required String squadId,
    required String actorProfileId,
  }) async => _write('delete:$actorProfileId');

  @override
  Future<Result<String, Failure>> setCaptain({
    required String squadId,
    required String profileId,
    required bool isCaptain,
  }) async => _write('captain:$profileId:$isCaptain');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakePeople implements SquadPeopleSource {
  Map<String, SquadPerson> names = {
    myProfile: const SquadPerson(profileId: myProfile, displayName: 'Mona'),
    'p-b': const SquadPerson(
      profileId: 'p-b',
      displayName: 'Basel',
      username: 'basel',
    ),
    'p-c': const SquadPerson(profileId: 'p-c', displayName: 'Carim'),
  };

  /// What `actor_is_player` answers for a contributor profile.
  bool contributorIsPlayer = true;
  final List<String> actorChecks = [];
  final List<String> calls = [];
  Failure? fail;

  @override
  Future<Result<String, Failure>> acceptJoinRequest(
    String requestId,
    String actorProfileId,
  ) async {
    calls.add('accept:$requestId:$actorProfileId');
    return fail == null ? Ok('accepted') : Err(fail!);
  }

  @override
  Future<Result<String, Failure>> declineJoinRequest(
    String requestId,
    String actorProfileId,
  ) async {
    calls.add('decline:$requestId:$actorProfileId');
    return fail == null ? Ok('declined') : Err(fail!);
  }

  @override
  String? currentUserId() => me;

  @override
  Future<Result<bool, Failure>> actorIsPlayer(String profileId) async {
    actorChecks.add(profileId);
    return Ok(contributorIsPlayer);
  }

  @override
  Future<Result<Map<String, SquadPerson>, Failure>> people(
    Iterable<String> ids,
  ) async => Ok({
    for (final id in ids)
      if (names[id] != null) id: names[id]!,
  });
}

Future<void> pumpSquads(
  WidgetTester tester,
  Widget home, {
  required FakeSquadsRepo repo,
  FakePeople? people,
  Locale locale = const Locale('en'),
  List<Sport> mySports = const [football, padel],
  String persona = 'player',
  String profileId = myProfile,
  List<Override> extra = const [],
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        squadsRepositoryProvider.overrideWithValue(repo),
        squadPeopleSourceProvider.overrideWithValue(people ?? FakePeople()),
        sportsProvider.overrideWith((ref) async => const [football, padel]),
        squadActiveProfileProvider.overrideWithValue((
          id: profileId,
          userId: me,
          persona: persona,
        )),
        squadSportCardsProvider.overrideWithValue((
          loading: false,
          keys: [for (final s in mySports) s.sportKey!],
        )),
        squadLoadSportCardsProvider.overrideWithValue(() {}),
        ...extra,
      ],
      child: MaterialApp.router(
        routerConfig: GoRouter(
          routes: [
            GoRoute(path: '/', builder: (_, __) => home),
            GoRoute(
              path: '/squads',
              builder: (_, __) => const Text('squads-list'),
            ),
            GoRoute(
              path: '/squads/:id',
              builder: (_, s) => Text('pushed:${s.pathParameters['id']}'),
            ),
            GoRoute(
              path: '/squads/:id/invite',
              builder: (_, s) => Text('invite:${s.pathParameters['id']}'),
            ),
          ],
        ),
        builder: (context, child) => DabblerToastProvider(child: child!),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: DabblerDesignSystemTheme.withTokens(ThemeData.light()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
