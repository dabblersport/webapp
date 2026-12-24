import 'package:dabbler/features/profile/domain/models/persona_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// KAN-647: contributor/partner are first-class, the four legacy personas keep
/// their exact behaviour and unknown is explicit.
void main() {
  const six = {
    'player': PersonaType.player,
    'organiser': PersonaType.organiser,
    'host': PersonaType.host,
    'socialiser': PersonaType.socialiser,
    'contributor': PersonaType.contributor,
    'partner': PersonaType.partner,
  };

  group('parsing', () {
    six.forEach((name, type) {
      test('$name parses in both parsers', () {
        expect(personaTypeOrNull(name), type);
        expect(PersonaType.fromString(name.toUpperCase()), type);
      });
    });

    test('unknown is null, never Player', () {
      expect(personaTypeOrNull('coach'), isNull);
      expect(PersonaType.fromString('coach'), isNull);
      expect(PersonaType.fromString(null), isNull);
    });
  });

  group('capabilities', () {
    test('contributor is the union of player and organiser', () {
      const c = PersonaType.contributor;
      expect(c.hasPlayerCapabilities, isTrue);
      expect(c.hasOrganiserCapabilities, isTrue);
      expect(c.hasHostCapabilities, isFalse);
      expect(canCreateGameOrMeetup(c), isTrue);
    });

    // CEO 2026-12-24 (KAN-1093 B3): partners create games and meet-ups.
    test('partner is host-equivalent and may create games', () {
      const p = PersonaType.partner;
      expect(p.hasHostCapabilities, isTrue);
      expect(p.hasPlayerCapabilities, isFalse);
      expect(p.hasOrganiserCapabilities, isFalse);
      expect(canCreateGameOrMeetup(p), isTrue);
    });

    test('legacy capabilities are unchanged', () {
      expect(canCreateGameOrMeetup(PersonaType.player), isTrue);
      expect(canCreateGameOrMeetup(PersonaType.organiser), isTrue);
      expect(canCreateGameOrMeetup(PersonaType.host), isFalse);
      expect(canCreateGameOrMeetup(PersonaType.socialiser), isFalse);
      expect(canCreateGameOrMeetup(null), isFalse);
      expect(PersonaType.host.hasHostCapabilities, isTrue);
    });
  });
}
