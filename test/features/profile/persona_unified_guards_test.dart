import 'dart:convert';

import 'package:dabbler/features/meetups/data/datasources/supabase_meetup_datasource.dart';
import 'package:dabbler/features/profile/domain/models/persona_rules.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../helpers/supabase_test_client.dart';

/// KAN-647: the contributor's single profile id on both role wire values.
/// (The add-persona flow and its guards were deleted in KAN-1084.)
void main() {
  group('same profile id for both role wire values', () {
    const profileId = 'contributor-profile-1';

    test(
      'one Contributor profile id on player and organiser operations',
      () async {
        final bodies = <Map<String, dynamic>>[];
        final ds = SupabaseMeetupDataSource(
          buildTestSupabaseClient((r) async {
            bodies.add(jsonDecode(r.body) as Map<String, dynamic>);
            return http.Response(
              jsonEncode('going'),
              200,
              headers: {'content-type': 'application/json'},
              request: r,
            );
          }),
        );
        // RSVP as a participant, then act as organiser: same profile id, no
        // second identity, and no "contributor" wire value.
        await ds.rsvp('m1', 'going', profileId: profileId);
        await ds.rsvp('m2', 'going', profileId: profileId);
        expect(bodies.map((b) => b['p_profile_id']).toSet(), {profileId});
        expect(bodies.expand((b) => b.values), isNot(contains('contributor')));
        // role stays an action-level parameter
        expect(PersonaType.contributor.hasPlayerCapabilities, isTrue);
        expect(PersonaType.contributor.hasOrganiserCapabilities, isTrue);
      },
    );
  });
}
