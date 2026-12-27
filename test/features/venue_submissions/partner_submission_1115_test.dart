import 'dart:convert';

import 'package:dabbler/core/data/supabase_error_mapper.dart';
import 'package:dabbler/core/data/supabase_remote_data_source.dart';
import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/core/fp/result.dart';
import 'package:dabbler/data/models/profile.dart';
import 'package:dabbler/data/models/venue_submission_model.dart';
import 'package:dabbler/features/auth_onboarding/presentation/providers/auth_profile_providers.dart'
    show myProfileProvider;
import 'package:dabbler/features/venue_submissions/presentation/screens/create_venue_submission_screen.dart';
import 'package:dabbler/features/venue_submissions/providers.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

import '../../helpers/supabase_test_client.dart';

/// KAN-1115: a Partner has no organiser record, so his venue submissions are
/// saved with a null `organiser_profile_id` and listed by the signed-in user.
void main() {
  late List<http.Request> sent;

  Map<String, dynamic> row(Object? organiserId) => <String, dynamic>{
    'id': 's1',
    'organiser_profile_id': organiserId,
    'submitted_by_user_id': 'u1',
    'status': 'draft',
    'name_en': 'Marina Padel Courts',
  };

  Future<List<Override>> overrides(
    String persona, {
    String type = 'personal',
  }) async {
    sent = <http.Request>[];
    final SupabaseClient client = buildTestSupabaseClient((req) async {
      sent.add(req);
      final String path = req.url.path;
      if (path.endsWith('/venue_submissions')) {
        if (req.method == 'GET') {
          return jsonListResponse(<Map<String, dynamic>>[
            row(null),
          ], request: req);
        }
        final Object? body = jsonDecode(req.body);
        return jsonObjectResponse(
          row((body! as Map<String, dynamic>)['organiser_profile_id']),
          request: req,
        );
      }
      if (path.endsWith('/organiser')) {
        return jsonListResponse(<Map<String, dynamic>>[
          <String, dynamic>{'id': 'o1'},
        ], request: req);
      }
      return jsonListResponse(<Map<String, dynamic>>[
        <String, dynamic>{'persona_type': persona, 'primary_sport': null},
      ], request: req);
    });
    await client.auth.setInitialSession(fakeSessionJson(userId: 'u1'));
    addTearDown(client.dispose);
    return <Override>[
      supabaseServiceProvider.overrideWithValue(
        SupabaseService(client, const SupabaseErrorMapper()),
      ),
      myProfileProvider.overrideWith(
        (ref) async => Ok<Profile, Failure>(
          Profile(
            id: 'p1',
            userId: 'u1',
            profileType: type,
            username: 'moataz',
            displayName: 'Moataz',
          ),
        ),
      ),
    ];
  }

  test('a Partner resolves to no organiser id, not to a refusal', () async {
    final c = ProviderContainer(overrides: await overrides('partner'));
    addTearDown(c.dispose);
    final r = await c.read(organiserProfileIdProvider.future);
    expect(r.isSuccess, isTrue);
    expect(r.requireValue, isNull);
  });

  test(
    'a Contributor submits too, with an organiser id when he has one',
    () async {
      ProviderContainer c = ProviderContainer(
        overrides: await overrides('contributor'),
      );
      addTearDown(c.dispose);
      // `profile_type` is `personal` on every current profile.
      final r = await c.read(organiserProfileIdProvider.future);
      expect(r.isSuccess, isTrue);
      expect(r.requireValue, isNull);
      c = ProviderContainer(
        overrides: await overrides('contributor', type: 'organiser'),
      );
      addTearDown(c.dispose);
      expect(
        (await c.read(organiserProfileIdProvider.future)).requireValue,
        'o1',
      );
    },
  );

  test('My submissions of a Partner reads by the submitting user', () async {
    final c = ProviderContainer(overrides: await overrides('partner'));
    addTearDown(c.dispose);
    final List<VenueSubmissionModel> mine = (await c.read(
      myVenueSubmissionsProvider.future,
    )).requireValue;
    expect(mine.single.organiserProfileId, isNull);
    final Uri url = sent
        .lastWhere((r) => r.url.path.endsWith('/venue_submissions'))
        .url;
    expect(url.queryParameters['submitted_by_user_id'], 'eq.u1');
    expect(url.queryParameters.containsKey('organiser_profile_id'), isFalse);
  });

  testWidgets('a Partner saves a draft and submits it', (tester) async {
    tester.view.physicalSize = const Size(393, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final List<Override> o = (await tester.runAsync(
      () => overrides('partner'),
    ))!;
    final List<String> opened = <String>[];
    final GoRouter router = GoRouter(
      routes: <RouteBase>[
        GoRoute(
          path: '/',
          builder: (_, _) => const CreateVenueSubmissionScreen(),
        ),
        GoRoute(
          path: '/:rest(.*)',
          builder: (_, s) {
            opened.add(s.uri.toString());
            return const CreateVenueSubmissionScreen(
              initial: VenueSubmissionModel(
                id: 's1',
                organiserProfileId: null,
                submittedByUserId: 'u1',
                status: VenueSubmissionStatus.draft,
              ),
            );
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: o,
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: DabblerDesignSystemTheme.withTokens(ThemeData.light()),
          builder: (_, child) => DabblerToastProvider(child: child!),
        ),
      ),
    );
    Future<void> press(String label) async {
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text(label));
      for (int i = 0; i < 10; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await press('Save as draft');
    final http.Request insert = sent.singleWhere((r) => r.method == 'POST');
    final Map<String, dynamic> body =
        jsonDecode(insert.body) as Map<String, dynamic>;
    expect(body.containsKey('organiser_profile_id'), isTrue);
    expect(body['organiser_profile_id'], isNull);
    expect(body['submitted_by_user_id'], 'u1');
    expect(opened, contains('/venue-submissions/s1'));

    await press('Submit for review');
    final http.Request update = sent.singleWhere((r) => r.method == 'PATCH');
    expect(jsonDecode(update.body), <String, dynamic>{'status': 'pending'});
    await tester.pump(const Duration(seconds: 10));
  });
}
