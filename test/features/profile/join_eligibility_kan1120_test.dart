// KAN-1120: the one rule for who is offered Join, Book or RSVP, and the
// class, course, game and meetup pages that follow it.

import 'dart:async';

import 'package:dabbler/features/games/data/models/nearby_game_model.dart';
import 'package:dabbler/features/attendance/domain/check_in_models.dart';
import 'package:dabbler/features/classes/presentation/screens/class_detail_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/course_detail_screen.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_bottom_bar.dart';
import 'package:dabbler/features/games/presentation/controllers/game_view_controller.dart';
import 'package:dabbler/features/games/presentation/screens/join_game/game_detail_screen.dart';
import 'package:dabbler/features/games/presentation/widgets/games_listing_card.dart';
import 'package:dabbler/features/invites/data/invites_repository.dart';
import 'package:dabbler/features/invites/presentation/pending_invite_card.dart';
import 'package:dabbler/features/meetups/domain/models/meetup_enums.dart';
import 'package:dabbler/features/meetups/domain/models/meetup_models.dart';
import 'package:dabbler/features/meetups/presentation/screens/meetup_detail_screen.dart';
import 'package:dabbler/features/meetups/presentation/widgets/meetup_listing_card.dart';
import 'package:dabbler/features/profile/domain/models/persona_rules.dart';
import 'package:dabbler/features/profile/presentation/providers/join_eligibility_providers.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/profile/presentation/widgets/partner_cant_join_bar.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../attendance/attendance_fakes.dart';
import '../classes/classes_harness.dart' hide settle;
import '../home/home_test_harness.dart' show initHomeTestSupabase;
import '../meetups/meetup_screens_harness.dart';

/// KAN-1154: the page says why, where the action would be, and offers nothing.
void _note(WidgetTester t, {required bool shown}) {
  expect(_bar(t), shown ? isA<PartnerCantJoinBar>() : isNull);
  expect(
    find.text("Partner profiles can't book or join yet. This is coming soon."),
    shown ? findsOneWidget : findsNothing,
  );
  if (!shown) return;
  expect(
    find.descendant(
      of: find.byType(PartnerCantJoinBar),
      matching: find.byWidgetPredicate(
        (w) => w is DabblerButton || w is DabblerRoundIconButton,
      ),
    ),
    findsNothing,
  );
}

final AppLocalizations l = lookupAppLocalizations(const Locale('en'));

/// Who is looking: a Partner, a Contributor, or nobody known yet. A
/// signed-out viewer and a failed load read as `unknown`.
enum Viewer { partner, contributor, unknown, loading }

final _persona = StateProvider<PersonaType?>((ref) => null);

/// The real rule, over a persona and a load the test drives.
ProviderContainer _container(Future<bool> load) {
  final c = ProviderContainer(
    overrides: [
      activePersonaProvider.overrideWith((ref) => ref.watch(_persona)),
      initializeProfileDataProvider.overrideWith((ref) => load),
    ],
  );
  addTearDown(c.dispose);
  c.listen(canOfferJoinProvider, (_, __) {});
  return c;
}

List<Override> _as(Viewer v) => [
  isPartnerProvider.overrideWithValue(v == Viewer.partner),
  classesPersonaPendingProvider.overrideWithValue(v == Viewer.loading),
];

class _Game extends StateNotifier<GameViewState> implements GameViewController {
  _Game(super.state, this.host, this.onRoster, this.waitlisted);
  final bool host;
  final bool onRoster;
  final bool waitlisted;

  @override
  String? get currentUserId => 'me';
  @override
  bool get isHost => host;
  @override
  bool get isOnRoster => onRoster;
  @override
  bool get isOnWaitlist => waitlisted;
  @override
  Future<void> refresh() async {}
  @override
  Future<void> resync() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

GameView _game({bool cancelled = false, bool ended = false, int roster = 2}) {
  final start = DateTime.now().add(Duration(days: ended ? -1 : 1));
  return GameView(
    id: 'g1',
    title: 'Tuesday 5-a-side',
    gameType: 'casual',
    startAt: start,
    endAt: start.add(const Duration(minutes: 90)),
    capacity: 10,
    benchSlots: 0,
    totalSlots: 10,
    rosterCount: roster,
    listingVisibility: 'public',
    joinPolicy: 'open',
    allowSpectators: true,
    allowsWaitlist: true,
    isCancelled: cancelled,
    joiningRule: 'free',
    costCover: 'free',
    sportKey: 'football',
    sportNameEn: 'Football',
    creatorProfileId: 'p1',
    creatorDisplayName: 'Ahmed Farouk',
  );
}

Widget _app(Widget home, List<Override> overrides) => ProviderScope(
  overrides: overrides,
  child: MaterialApp(
    builder: (context, child) => DabblerToastProvider(child: child!),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    theme: DabblerDesignSystemTheme.withTokens(ThemeData.light()),
    home: home,
  ),
);

Future<void> _pumpGame(
  WidgetTester t,
  Viewer v, {
  GameView? game,
  bool host = false,
  bool onRoster = false,
  bool waitlisted = false,
  bool requested = false,
}) async {
  t.view.physicalSize = const Size(1200, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    _app(const GameDetailScreen(gameId: 'g1'), [
      checkInPhaseOverride(CheckInPhase.beforeWindow),
      gameViewControllerProvider.overrideWith(
        (ref, id) => _Game(
          GameViewState(game: game ?? _game(), hasPendingRequest: requested),
          host,
          onRoster,
          waitlisted,
        ),
      ),
      pendingInviteForProvider.overrideWith(
        (ref, k) => const PendingInvite(
          inviteId: 'i1',
          kind: InviteKind.game,
          entityId: 'g1',
        ),
      ),
      ..._as(v),
    ]),
  );
  await settle(t);
}

Future<void> _pumpMeetup(
  WidgetTester t,
  Viewer v, {
  MeetupCard card = const MeetupCard(id: 'm1', title: 'Run'),
  RsvpCta cta = RsvpCta.rsvpGoing,
}) => pumpMeetups(
  t,
  MeetupDetailScreen(meetupId: 'm1', onBack: () {}),
  FakeMeetupRepository()
    ..card = card
    ..eligibility = RsvpEligibility(allowed: true, cta: cta),
  overrides: [
    ..._as(v),
    pendingInviteForProvider.overrideWith(
      (ref, k) => const PendingInvite(
        inviteId: 'i1',
        kind: InviteKind.meetup,
        entityId: 'm1',
      ),
    ),
  ],
  size: const Size(1200, 900),
);

Future<void> _pumpClass(
  WidgetTester t,
  Viewer v, [
  Map<String, dynamic>? row,
]) => pumpClasses(
  t,
  const ClassDetailScreen(classId: 'c1'),
  FakeClassesDataSource()..classes = {'c1': row ?? classRow()},
  partner: v == Viewer.partner,
  personaPending: v == Viewer.loading,
  persona: null,
  size: const Size(600, 1400),
);

Future<void> _pumpCourse(
  WidgetTester t,
  Viewer v, [
  Map<String, dynamic>? row,
]) => pumpClasses(
  t,
  const CourseDetailScreen(courseId: 'co1'),
  FakeClassesDataSource()..courses = {'co1': row ?? courseRow()},
  partner: v == Viewer.partner,
  personaPending: v == Viewer.loading,
  persona: null,
  size: const Size(600, 1400),
);

Widget? _bar(WidgetTester t) =>
    t.widget<DabblerDetailPage>(find.byType(DabblerDetailPage)).bottomBar;

const _nearby = NearbyGameModel(
  id: 'g1',
  title: 'Tuesday 5-a-side',
  distanceMeters: 0,
  playerCount: 2,
  spotsRemaining: 8,
  isPublic: true,
);

void main() {
  setUpAll(initHomeTestSupabase);

  group('the rule', () {
    test('loading then Partner: never offered', () async {
      final load = Completer<bool>();
      final c = _container(load.future);
      expect(c.read(canOfferJoinProvider), isFalse);
      c.read(_persona.notifier).state = PersonaType.partner;
      expect(c.read(canOfferJoinProvider), isFalse);
      load.complete(true);
      await pumpEventQueue();
      expect(c.read(canOfferJoinProvider), isFalse);
    });

    test('loading then Contributor: offered once known', () {
      final c = _container(Completer<bool>().future);
      expect(c.read(canOfferJoinProvider), isFalse);
      c.read(_persona.notifier).state = PersonaType.contributor;
      expect(c.read(canOfferJoinProvider), isTrue);
    });

    test('signed out, or a failed load: offered', () async {
      final out = _container(Future.value(false));
      await pumpEventQueue();
      expect(out.read(canOfferJoinProvider), isTrue);
      final failed = _container(Future<bool>.error('boom'));
      await pumpEventQueue();
      expect(failed.read(canOfferJoinProvider), isTrue);
    });
  });

  group('class', () {
    final rows = <String, Map<String, dynamic>>{
      'open': classRow(),
      'full': classRow(spotsLeft: 0),
      'cancelled': classRow(cancelled: true),
      'started': classRow(start: DateTime(2030, 1, 5, 9)),
    };
    for (final e in rows.entries) {
      testWidgets('Partner, ${e.key}: the reason or nothing, no chat', (
        t,
      ) async {
        await _pumpClass(t, Viewer.partner, e.value);
        _note(t, shown: e.key == 'open' || e.key == 'full');
        expect(find.byType(ClassBottomBar), findsNothing);
      });
    }

    testWidgets('Partner owner and Partner with a place keep it', (t) async {
      await _pumpClass(t, Viewer.partner, classRow(owner: true));
      expect(find.text(l.classes_manage_class), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await _pumpClass(
        t,
        Viewer.partner,
        classRow(myStatus: 'waitlisted', position: 2),
      );
      expect(find.text(l.classes_leave_waitlist), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await _pumpClass(
        t,
        Viewer.partner,
        classRow(myStatus: 'booked', start: DateTime(2030, 1, 9, 10)),
      );
      expect(find.text(l.classes_leave_class), findsOneWidget);
    });

    for (final v in [Viewer.contributor, Viewer.unknown]) {
      testWidgets('${v.name}: Book, as today', (t) async {
        await _pumpClass(t, v);
        expect(find.text(l.classes_book), findsOneWidget);
      });
    }

    testWidgets('loading: no Book until known', (t) async {
      await _pumpClass(t, Viewer.loading);
      expect(_bar(t), isNull);
      _note(t, shown: false);
      await _pumpClass(t, Viewer.partner);
      _note(t, shown: true);
      await _pumpClass(t, Viewer.contributor);
      expect(find.text(l.classes_book), findsOneWidget);
    });
  });

  group('course', () {
    final rows = <String, Map<String, dynamic>>{
      'open': courseRow(),
      'drop-in only': courseRow(mode: 'drop_in_only'),
      'cancelled': {...courseRow(), 'is_cancelled': true},
      'over': {...courseRow(), 'sessions': <Map<String, dynamic>>[]},
    };
    for (final e in rows.entries) {
      testWidgets('Partner, ${e.key}: the reason or nothing', (t) async {
        await _pumpCourse(t, Viewer.partner, e.value);
        _note(t, shown: e.key != 'cancelled' && e.key != 'over');
      });
    }

    testWidgets('Partner owner and Partner with a place keep it', (t) async {
      await _pumpCourse(t, Viewer.partner, courseRow(owner: true));
      expect(find.text(l.classes_manage_course), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await _pumpCourse(t, Viewer.partner, courseRow(booked: true));
      expect(find.text(l.classes_leave_course), findsOneWidget);
    });

    testWidgets('loading, then Contributor, unknown: Book', (t) async {
      await _pumpCourse(t, Viewer.loading);
      expect(_bar(t), isNull);
      for (final v in [Viewer.contributor, Viewer.unknown]) {
        await _pumpCourse(t, v);
        expect(find.byKey(CourseDetailScreen.bookCourseKey), findsOneWidget);
      }
    });
  });

  group('game', () {
    final games = <String, GameView>{
      'open': _game(),
      'full': _game(roster: 10),
      'cancelled': _game(cancelled: true),
      'ended': _game(ended: true),
    };
    for (final e in games.entries) {
      testWidgets('Partner, ${e.key}: the reason or nothing, no invite', (
        t,
      ) async {
        await _pumpGame(t, Viewer.partner, game: e.value);
        expect(find.text('Tuesday 5-a-side'), findsWidgets);
        _note(t, shown: e.key == 'open' || e.key == 'full');
        expect(find.byType(PendingInviteCard), findsNothing);
      });
    }

    testWidgets('Partner host and Partner with a place keep it', (t) async {
      Future<void> has(String text, Future<void> pumped) async {
        await pumped;
        expect(find.text(text), findsOneWidget);
        await t.pumpWidget(const SizedBox());
      }

      const p = Viewer.partner;
      await has(l.game_edit, _pumpGame(t, p, host: true));
      await has(l.game_leave, _pumpGame(t, p, onRoster: true));
      await has(l.listing_on_waitlist, _pumpGame(t, p, waitlisted: true));
      await has(l.gd_cancel_request, _pumpGame(t, p, requested: true));
    });

    testWidgets('loading, then Contributor, unknown: Join', (t) async {
      await _pumpGame(t, Viewer.loading);
      expect(_bar(t), isNull);
      for (final v in [Viewer.contributor, Viewer.unknown]) {
        await _pumpGame(t, v);
        expect(find.byType(DabblerActionBar), findsOneWidget);
        expect(find.byType(PendingInviteCard), findsOneWidget);
      }
      await t.pumpWidget(const SizedBox());
    });
  });

  group('meetup', () {
    final cases = <String, (MeetupCard, RsvpCta)>{
      'open': (const MeetupCard(id: 'm1', title: 'Run'), RsvpCta.notAllowed),
      'full': (
        const MeetupCard(id: 'm1', capacity: 5, counts: MeetupCounts(going: 5)),
        RsvpCta.rsvpGoing,
      ),
      'cancelled': (
        const MeetupCard(id: 'm1', isCancelled: true),
        RsvpCta.cancelled,
      ),
      'started': (const MeetupCard(id: 'm1'), RsvpCta.started),
    };
    for (final e in cases.entries) {
      testWidgets('Partner, ${e.key}: the reason or nothing, no invite', (
        t,
      ) async {
        await _pumpMeetup(t, Viewer.partner, card: e.value.$1, cta: e.value.$2);
        _note(t, shown: e.key == 'open' || e.key == 'full');
        expect(find.byType(PendingInviteCard), findsNothing);
      });
    }

    testWidgets('Partner host and Partner with a place keep it', (t) async {
      for (final card in const [
        MeetupCard(id: 'm1', isHost: true),
        MeetupCard(id: 'm1', myStatus: 'going'),
        MeetupCard(id: 'm1', myStatus: 'interested'),
        MeetupCard(id: 'm1', myStatus: 'pending'),
      ]) {
        await _pumpMeetup(t, Viewer.partner, card: card, cta: RsvpCta.already);
        expect(find.byType(DabblerActionBar), findsOneWidget);
        await t.pumpWidget(const SizedBox());
      }
    });

    testWidgets('loading, then Contributor, unknown: RSVP', (t) async {
      await _pumpMeetup(t, Viewer.loading);
      expect(_bar(t), isNull);
      for (final v in [Viewer.contributor, Viewer.unknown]) {
        await _pumpMeetup(t, v);
        expect(find.text(l.meetups_join), findsOneWidget);
        expect(find.byType(PendingInviteCard), findsOneWidget);
      }
      await t.pumpWidget(const SizedBox());
    });
  });

  for (final (lang, text) in [
    ('en', "Partner profiles can't book or join yet. This is coming soon."),
    ('ar', 'بروفايل الشريك لسه ميقدرش يحجز أو ينضم. ده جاي قريب.'),
  ]) {
    testWidgets('$lang: the reason fits a phone', (t) async {
      await pumpClasses(
        t,
        const ClassDetailScreen(classId: 'c1'),
        FakeClassesDataSource()..classes = {'c1': classRow()},
        locale: Locale(lang),
        partner: true,
        persona: null,
        size: const Size(360, 800),
      );
      final box = t.getRect(find.text(text));
      expect(box.left, greaterThanOrEqualTo(DabblerSpacing.space6));
      expect(box.right, lessThanOrEqualTo(360 - DabblerSpacing.space6));
      expect(box.bottom, lessThan(800));
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('listing cards: no Join or RSVP for a Partner', (t) async {
    Future<void> pump(Viewer v) => pumpMeetups(
      t,
      SingleChildScrollView(
        child: Column(
          children: [
            MeetupListingCard(meetup: meetupRow('m1'), onOpen: () {}),
            GamesListingCard(game: _nearby),
          ],
        ),
      ),
      FakeMeetupRepository(),
      overrides: _as(v),
      size: const Size(1200, 900),
    );
    await pump(Viewer.contributor);
    expect(find.byType(DabblerRsvpCta), findsOneWidget);
    expect(find.text(l.listing_join_game), findsOneWidget);
    await pump(Viewer.partner);
    expect(find.byType(DabblerRsvpCta), findsNothing);
    expect(find.text(l.listing_join_game), findsNothing);
    await t.pumpWidget(const SizedBox());
  });
}
