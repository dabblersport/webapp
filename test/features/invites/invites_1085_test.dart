// KAN-1085: the invite sheet, the invitee's accept / decline card and the
// organiser's waitlist, in EN (LTR) and AR (RTL), from a fake repository.

import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/core/fp/result.dart';
import 'package:dabbler/features/invites/data/invites_repository.dart';
import 'package:dabbler/features/invites/presentation/game_waitlist_section.dart';
import 'package:dabbler/features/invites/presentation/invite_player_sheet.dart';
import 'package:dabbler/features/invites/presentation/invite_text.dart';
import 'package:dabbler/features/invites/presentation/pending_invite_card.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart'
    show myProfileIdProvider, searchProfilesProvider;
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeRepo implements InvitesRepository {
  Result<String, Failure> inviteResult = const Ok('inv-1');
  Result<InviteAcceptResult, Failure> acceptResult = const Ok(
    InviteAcceptResult(status: 'joined'),
  );
  Result<String, Failure> declineResult = const Ok('declined');
  List<PendingInvite> pending = const [];
  Result<List<WaitlistEntry>, Failure> waitlist = const Ok([]);
  final List<String> invited = [];
  int accepts = 0;
  int declines = 0;

  @override
  Future<Result<String, Failure>> invite(
    InviteKind kind,
    String entityId,
    String toUserId,
  ) async {
    invited.add(toUserId);
    return inviteResult;
  }

  @override
  Future<Result<InviteAcceptResult, Failure>> accept(
    InviteKind kind,
    String inviteId,
  ) async {
    accepts++;
    pending = const [];
    return acceptResult;
  }

  @override
  Future<Result<String, Failure>> decline(
    InviteKind kind,
    String inviteId,
  ) async {
    declines++;
    pending = const [];
    return declineResult;
  }

  @override
  Future<Result<List<PendingInvite>, Failure>> myPending() async => Ok(pending);

  @override
  Future<Result<List<WaitlistEntry>, Failure>> gameWaitlist(
    String gameId,
  ) async => waitlist;
}

const _invite = PendingInvite(
  kind: InviteKind.game,
  inviteId: 'inv-9',
  entityId: 'g1',
  title: 'Padel',
  organiserName: 'Omar',
);

Future<void> _pump(
  WidgetTester tester,
  _FakeRepo repo,
  Widget child, {
  required Locale locale,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        invitesRepositoryProvider.overrideWithValue(repo),
        myProfileIdProvider.overrideWith((ref) async => 'me'),
        searchProfilesProvider.overrideWith(
          (ref, params) async => [
            {
              'id': 'p2',
              'user_id': 'u2',
              'display_name': 'Sara',
              'username': 'sara',
            },
            // A partner can't be invited (invitee_not_player): hidden here.
            {
              'id': 'p3',
              'user_id': 'u3',
              'display_name': 'Venue Co',
              'username': 'venueco',
              'persona_type': 'partner',
            },
          ],
        ),
      ],
      child: MaterialApp(
        builder: (context, c) => DabblerToastProvider(child: c!),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: DabblerDesignSystemTheme.withTokens(ThemeData.light()),
        home: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    ),
  );
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

AppLocalizations _l(WidgetTester t, Type type) =>
    AppLocalizations.of(t.element(find.byType(type).first));

void main() {
  for (final locale in const [Locale('en'), Locale('ar')]) {
    final rtl = locale.languageCode == 'ar';
    group('KAN-1085 (${locale.languageCode})', () {
      testWidgets('invite sheet searches and sends an invite', (t) async {
        final repo = _FakeRepo();
        await _pump(
          t,
          repo,
          const InvitePlayerSheet(kind: InviteKind.game, entityId: 'g1'),
          locale: locale,
        );
        final l = _l(t, InvitePlayerSheet);
        expect(find.text(l.inv_search_min), findsOneWidget);
        expect(
          Directionality.of(t.element(find.byType(InvitePlayerSheet))),
          rtl ? TextDirection.rtl : TextDirection.ltr,
        );
        await t.enterText(
          find.descendant(
            of: find.byKey(const ValueKey('invite-search')),
            matching: find.byType(EditableText),
          ),
          'sa',
        );
        await t.testTextInput.receiveAction(TextInputAction.done);
        await t.pump(const Duration(milliseconds: 900));
        for (var i = 0; i < 4; i++) {
          await t.pump(const Duration(milliseconds: 50));
        }
        expect(find.text('Sara'), findsOneWidget);
        expect(find.text('Venue Co'), findsNothing);
        await t.tap(find.byKey(const ValueKey('invite-send-u2')));
        await t.pump(const Duration(milliseconds: 50));
        expect(repo.invited, ['u2']);
        expect(find.text(l.inv_sent('Sara')), findsOneWidget);
        await t.pump(const Duration(seconds: 5));
      });

      testWidgets('invite refusal shows its own message', (t) async {
        final repo = _FakeRepo()
          ..inviteResult = const Err(Failure(code: 'already_on_roster'));
        await _pump(
          t,
          repo,
          const InvitePlayerSheet(kind: InviteKind.meetup, entityId: 'm1'),
          locale: locale,
        );
        final l = _l(t, InvitePlayerSheet);
        await t.enterText(find.byType(EditableText), 'sara');
        await t.pump(const Duration(milliseconds: 900));
        for (var i = 0; i < 4; i++) {
          await t.pump(const Duration(milliseconds: 50));
        }
        await t.tap(find.byKey(const ValueKey('invite-send-u2')));
        await t.pump(const Duration(milliseconds: 50));
        expect(find.text(l.inv_err_on_roster), findsOneWidget);
        await t.pump(const Duration(seconds: 5));
      });

      testWidgets('no card without a pending invite', (t) async {
        await _pump(
          t,
          _FakeRepo(),
          const PendingInviteCard(kind: InviteKind.game, entityId: 'g1'),
          locale: locale,
        );
        expect(find.byKey(const ValueKey('pending-invite-card')), findsNothing);
      });

      testWidgets('accept shows the waitlist position', (t) async {
        final repo = _FakeRepo()
          ..pending = const [_invite]
          ..acceptResult = const Ok(
            InviteAcceptResult(status: 'waitlisted', waitlistPosition: 3),
          );
        var answered = 0;
        await _pump(
          t,
          repo,
          PendingInviteCard(
            kind: InviteKind.game,
            entityId: 'g1',
            onAnswered: () => answered++,
          ),
          locale: locale,
        );
        final l = _l(t, PendingInviteCard);
        expect(
          find.byKey(const ValueKey('pending-invite-card')),
          findsOneWidget,
        );
        expect(find.text(l.inv_pending_title), findsOneWidget);
        await t.tap(find.byKey(const ValueKey('invite-accept')));
        await t.pump(const Duration(milliseconds: 50));
        await t.pump(const Duration(milliseconds: 50));
        expect(repo.accepts, 1);
        expect(answered, 1);
        expect(find.text(l.inv_waitlisted(3)), findsOneWidget);
        expect(find.byKey(const ValueKey('pending-invite-card')), findsNothing);
        await t.pump(const Duration(seconds: 5));
      });

      testWidgets('decline and an expired accept', (t) async {
        final repo = _FakeRepo()..pending = const [_invite];
        await _pump(
          t,
          repo,
          const PendingInviteCard(kind: InviteKind.game, entityId: 'g1'),
          locale: locale,
        );
        final l = _l(t, PendingInviteCard);
        await t.tap(find.byKey(const ValueKey('invite-decline')));
        await t.pump(const Duration(milliseconds: 50));
        expect(repo.declines, 1);
        expect(find.text(l.inv_declined), findsOneWidget);
        expect(
          inviteAnswerErrorText(l, const Failure(code: 'invite_expired')),
          l.inv_err_expired,
        );
        await t.pump(const Duration(seconds: 5));
      });

      testWidgets('waitlist lists position and name, host only', (t) async {
        final repo = _FakeRepo()
          ..waitlist = const Ok([
            WaitlistEntry(profileId: 'a', position: 1, displayName: 'Ali'),
            WaitlistEntry(profileId: 'b', position: 2, displayName: 'منى'),
          ]);
        await _pump(
          t,
          repo,
          const Column(
            children: [
              GameWaitlistSection(gameId: 'g1', show: true),
              GameWaitlistSection(
                key: ValueKey('guest'),
                gameId: 'g1',
                show: false,
              ),
            ],
          ),
          locale: locale,
        );
        final l = _l(t, GameWaitlistSection);
        expect(find.byKey(const ValueKey('game-waitlist')), findsOneWidget);
        expect(find.text(l.inv_waitlist_title), findsOneWidget);
        expect(find.text('Ali'), findsOneWidget);
        expect(find.text('منى'), findsOneWidget);
        expect(find.text(l.inv_waitlist_position(2)), findsOneWidget);
      });

      // QA D3: the organiser sees the section on a waitlist game even while
      // the list is empty; a game without a waitlist shows nothing.
      testWidgets('empty waitlist shows its empty line', (t) async {
        final repo = _FakeRepo()..waitlist = const Ok(<WaitlistEntry>[]);
        await _pump(
          t,
          repo,
          const Column(
            children: [
              GameWaitlistSection(gameId: 'g1', show: true, enabled: true),
              GameWaitlistSection(
                key: ValueKey('off'),
                gameId: 'g1',
                show: true,
              ),
            ],
          ),
          locale: locale,
        );
        final l = _l(t, GameWaitlistSection);
        expect(find.byKey(const ValueKey('game-waitlist')), findsOneWidget);
        expect(find.text(l.inv_waitlist_empty), findsOneWidget);
      });
    });
  }
}
