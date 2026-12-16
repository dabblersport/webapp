// KAN-1078: profile-id request storm, Arabic first frame, app version.

import 'dart:async';

import 'package:dabbler/core/providers/locale_provider.dart';
import 'package:dabbler/core/services/active_profile_id_resolver.dart';
import 'package:dabbler/core/services/app_version_provider.dart';
import 'package:dabbler/data/models/profile/user_profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('ActiveProfileIdResolver', () {
    late String? uid;
    late List<String> calls;
    late Completer<String?> pending;
    late ActiveProfileIdResolver r;

    setUp(() {
      uid = 'u1';
      calls = [];
      pending = Completer<String?>();
      r = ActiveProfileIdResolver(
        uid: () => uid,
        fetcher: (u, {personaType, profileType, client}) {
          calls.add('$u|${personaType ?? ''}|${profileType ?? ''}');
          return pending.future;
        },
      );
    });

    test('N concurrent calls → one request; then cached', () async {
      final all = Future.wait([for (var i = 0; i < 10; i++) r.resolve()]);
      pending.complete('p1');
      expect(await all, List.filled(10, 'p1'));
      expect(await r.resolve(), 'p1');
      expect(calls, ['u1||']);
    });

    test('each persona / profile type is its own one request', () async {
      pending.complete('p1');
      await Future.wait([
        r.resolve(personaType: 'player'),
        r.resolve(personaType: 'player'),
        r.resolve(profileType: 'organiser'),
        r.resolve(profileType: 'organiser'),
      ]);
      expect(calls, ['u1|player|', 'u1||organiser']);
    });

    test('sign-out (clear) and user change ask again', () async {
      pending.complete('p1');
      await r.resolve();
      r.clear();
      await r.resolve();
      uid = 'u2';
      await r.resolve();
      expect(calls, ['u1||', 'u1||', 'u2||']);
    });

    test('a missing profile is not remembered', () async {
      pending.complete(null);
      expect(await r.resolve(), isNull);
      await r.resolve();
      expect(calls.length, 2);
    });

    test('signed out → null, no request', () async {
      uid = null;
      expect(await r.resolve(), isNull);
      expect(calls, isEmpty);
    });
  });

  group('Arabic from the first frame', () {
    UserProfile cached(String lang) => UserProfile(
      id: 'p1',
      userId: 'u1',
      displayName: 'x',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
      language: lang,
    );

    testWidgets('first pumped frame is Arabic RTL when ar is stored', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({'mock_language': 'ar'});
      await LocaleNotifier.preload();
      late TextDirection dir;
      await tester.pumpWidget(
        ProviderScope(
          child: Consumer(
            builder: (_, ref, __) => MaterialApp(
              locale: ref.watch(localeProvider),
              supportedLocales: const [Locale('en'), Locale('ar')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              home: Builder(
                builder: (c) {
                  dir = Directionality.of(c);
                  return const SizedBox();
                },
              ),
            ),
          ),
        ),
      );
      expect(dir, TextDirection.rtl);
      LocaleNotifier.debugSetPreloaded(null);
    });

    test('a stale cached profile in English does not flip it', () async {
      SharedPreferences.setMockInitialValues({'mock_language': 'ar'});
      await LocaleNotifier.preload();
      final n = LocaleNotifier();
      await n.hydrateFromProfile(cached('en'));
      expect(n.state.languageCode, 'ar');
      // The account's own row still decides (a change on another device).
      await n.hydrateFromAccount('en', profileId: 'p1');
      expect(n.state.languageCode, 'en');
      n.dispose();
      LocaleNotifier.debugSetPreloaded(null);
    });
  });

  test('app version comes from the build, not a constant', () async {
    PackageInfo.setMockInitialValues(
      appName: 'Dabbler',
      packageName: 'app.dabbler',
      version: '1.7.18',
      buildNumber: '189',
      buildSignature: '',
    );
    final c = ProviderContainer();
    addTearDown(c.dispose);
    expect(await c.read(appVersionProvider.future), '1.7.18');
  });
}
