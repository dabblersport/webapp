// KAN-1138: a wait for a provider that starts over while it loads, with nobody
// listening to it, never ended.
import 'dart:async';
import 'dart:io';

import 'package:dabbler/core/utils/read_held.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

final _persona = StateProvider<String>((ref) => 'none');
final _profileId = FutureProvider<String>((ref) async {
  final persona = ref.watch(_persona);
  await Future<void>.delayed(const Duration(milliseconds: 10));
  return persona;
});
final _plain = Provider(
  (ref) =>
      () => ref.read(_profileId.future),
);
final _held = Provider(
  (ref) =>
      () => ref.readHeld(_profileId.future),
);

/// The providers kept for the app's life whose load can start over.
const _waited = [
  'myProfileIdProvider',
  'classesProfileIdResolverProvider',
  'profileLocationNotifierProvider',
  'blockedUsersWithProfilesProvider',
  'blockedUserIdsProvider',
  'ownSignInsProvider',
  'checkInStatusDetailProvider',
  'initializeProfileDataProvider',
  'organiserProfileIdProvider',
];

void main() {
  Future<String> wait(Provider<Future<String> Function()> how) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final answer = container.read(how)();
    container.read(_persona.notifier).state = 'player';
    return answer.timeout(
      const Duration(milliseconds: 200),
      onTimeout: () => 'still waiting',
    );
  }

  test('the persona arrives while the profile id loads', () async {
    expect(await wait(_held), 'player');
    // Why readHeld exists. If this ends, plain reads are safe again.
    expect(await wait(_plain), 'still waiting');
  });

  test('no code waits for one of these with a plain read', () {
    final plain = RegExp(
      r'\bread(<[^>]*>)?\(\s*(' + _waited.join('|') + r')(\([^)]*\))?\.future',
    );
    final found = [
      for (final f in Directory('lib').listSync(recursive: true))
        if (f is File && f.path.endsWith('.dart'))
          if (plain.hasMatch(f.readAsStringSync())) f.path,
    ];
    expect(found, isEmpty, reason: 'use ref.readHeld(provider.future)');
  });
}
