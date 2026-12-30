// What the browser QA of KAN-1131 and KAN-1135 found: pages with no connection,
// the addresses of Messages, and the English legal texts in the Arabic app.
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dabbler/app/app_router.dart' show rootNavigatorKey;
import 'package:dabbler/app/routes/platform_routes.dart';
import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/core/fp/result.dart';
import 'package:dabbler/core/services/connectivity_service.dart';
import 'package:dabbler/features/activities/presentation/controllers/activity_log_controller.dart';
import 'package:dabbler/features/explore/presentation/screens/venues_screen.dart';
import 'package:dabbler/features/lifecycle/data/lifecycle_repository.dart';
import 'package:dabbler/features/lifecycle/domain/lifecycle_models.dart';
import 'package:dabbler/features/lifecycle/presentation/event_lifecycle_card.dart';
import 'package:dabbler/features/notifications/presentation/widgets/activity_summary_card.dart';
import 'package:dabbler/features/profile/presentation/screens/about/legal_content.dart';
import 'package:dabbler/features/profile/presentation/screens/about/privacy_policy_screen.dart';
import 'package:dabbler/features/profile/presentation/screens/about/terms_of_service_screen.dart';
import 'package:dabbler/features/social/providers/post_providers.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' show ClientException;

import '../features/profile/profile_render_support.dart';

final _offline = ClientException('Failed to fetch');
Failure _dropped() => Failure.from(_offline);

ConnectivityNotifier _link() => ConnectivityNotifier(
  changes: const Stream<List<ConnectivityResult>>.empty(),
  check: () async => const [ConnectivityResult.mobile],
);

class _Lifecycle extends Fake implements LifecycleRepository {
  Failure failure = _dropped();
  int reads = 0;

  @override
  Future<Result<LifecycleView, Failure>> read(String eventId) async {
    reads++;
    return Err(failure);
  }
}

void main() {
  setUpAll(loadProfileFonts);

  for (final code in ['en', 'ar']) {
    final locale = Locale(code);
    final l = lookupAppLocalizations(locale);

    testWidgets('the game status card says it is the connection ($code)', (
      tester,
    ) async {
      final link = _link();
      final repo = _Lifecycle();
      await pumpProfileScreen(
        tester,
        const EventLifecycleCard(eventId: 'e1'),
        locale,
        overrides: [
          connectivityProvider.overrideWith((ref) => link),
          lifecycleRepositoryProvider.overrideWithValue(repo),
        ],
      );
      expect(find.text(l.lc_load_failed), findsOneWidget);
      expect(find.text(l.error_connection), findsOneWidget);
      expect(repo.reads, 1);

      link.reportFailure(_offline);
      await tester.pump();
      link.reportSuccess();
      await tester.pump();
      await tester.pump();
      expect(repo.reads, 2);
    });

    testWidgets('Venues with no connection talks about venues ($code)', (
      tester,
    ) async {
      await pumpProfileScreen(
        tester,
        const VenuesScreen(),
        locale,
        overrides: [
          connectivityProvider.overrideWith((ref) => _link()),
          activeSportsByProfileCountryProvider.overrideWith(
            (ref) async => throw _offline,
          ),
        ],
      );
      expect(find.text(l.listing_load_venues_failed), findsOneWidget);
      expect(find.text(l.error_connection), findsOneWidget);
      expect(find.text(l.listing_load_sports_failed), findsNothing);
    });
  }

  testWidgets('any other failure of the status card names no connection', (
    tester,
  ) async {
    final l = lookupAppLocalizations(const Locale('en'));
    await pumpProfileScreen(
      tester,
      const EventLifecycleCard(eventId: 'e1'),
      const Locale('en'),
      overrides: [
        connectivityProvider.overrideWith((ref) => _link()),
        lifecycleRepositoryProvider.overrideWithValue(
          _Lifecycle()
            ..failure = const Failure(
              category: FailureCode.unknown,
              message: 'refused',
            ),
        ),
      ],
    );
    expect(find.text(l.lc_load_failed), findsOneWidget);
    expect(find.text(l.error_connection), findsNothing);
  });

  testWidgets('Activity log counts are dashes until they are known', (
    tester,
  ) async {
    Future<List<String>> counts(ActivityLogState state) async {
      await pumpProfileScreen(
        tester,
        ActivitySummaryCard(state: state),
        const Locale('ar'),
      );
      return [
        for (final t in tester.widgetList<DabblerStatTile>(
          find.byType(DabblerStatTile),
        ))
          t.value,
      ];
    }

    const dashes = ['—', '—'];
    const zeros = ['0', '0'];
    final f = _dropped();
    expect(await counts(const ActivityLogState(isLoading: true)), dashes);
    expect(
      await counts(
        ActivityLogState(loaded: true, feedError: f, socialError: f),
      ),
      dashes,
    );
    // One of the two sources is missing: the sum would be too low.
    expect(
      await counts(ActivityLogState(loaded: true, socialError: f)),
      dashes,
    );
    // A later page failed, or nothing happened: the counts are real.
    expect(
      await counts(
        ActivityLogState(
          loaded: true,
          feedError: f,
          feedCursor: DateTime(2026),
        ),
      ),
      zeros,
    );
    expect(await counts(const ActivityLogState(loaded: true)), zeros);
  });

  for (final address in ['/social-messages', '/messages']) {
    testWidgets('$address opens Messages', (tester) async {
      final router = GoRouter(
        navigatorKey: rootNavigatorKey,
        initialLocation: address,
        routes: [
          socialMessagesRoute,
          messagesAliasRoute,
          GoRoute(path: '/messaging', builder: (_, __) => const SizedBox()),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        WidgetsApp.router(color: const Color(0xFF000000), routerConfig: router),
      );
      await tester.pump();
      expect(router.routerDelegate.currentConfiguration.uri.path, '/messaging');
    });
  }

  for (final (name, screen, sections) in <(String, Widget, List<LegalSection>)>[
    ('terms', const TermsOfServiceScreen(), kTermsOfServiceSections),
    ('privacy', const PrivacyPolicyScreen(), kPrivacyPolicySections),
  ]) {
    testWidgets('the English $name read left to right in Arabic', (
      tester,
    ) async {
      await pumpProfileScreen(tester, screen, const Locale('ar'));
      final edges = <double>{};
      for (final s in sections) {
        for (final text in [s.title, s.content]) {
          final found = find.text(text, skipOffstage: false).first;
          expect(Directionality.of(tester.element(found)), TextDirection.ltr);
          edges.add(tester.getTopLeft(found).dx);
        }
      }
      expect(edges, hasLength(1), reason: 'all start at the left edge');
      expect(edges.single, lessThan(DabblerSpacing.space8));
    });
  }
}
