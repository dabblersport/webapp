/// Persona types supported by the application
/// Maps directly to database `persona_type` values
enum PersonaType {
  player,
  organiser,
  host,
  socialiser,
  // Unified single-profile personas (KAN-647). Player/organiser/host are
  // extension records of these; the four legacy values stay supported.
  contributor,
  partner;

  String get displayName {
    switch (this) {
      case PersonaType.player:
        return 'Player';
      case PersonaType.organiser:
        return 'Organiser';
      case PersonaType.host:
        return 'Host';
      case PersonaType.socialiser:
        return 'Socialiser';
      case PersonaType.contributor:
        return 'Contributor';
      case PersonaType.partner:
        return 'Partner';
    }
  }

  /// A unified single-profile persona: no second profile, conversion or
  /// persona switch exists for it.
  bool get isUnified =>
      this == PersonaType.contributor || this == PersonaType.partner;

  /// Union of the Player and Organiser product capabilities (a Contributor
  /// is one identity holding both extensions).
  bool get hasPlayerCapabilities =>
      this == PersonaType.player || this == PersonaType.contributor;
  bool get hasOrganiserCapabilities =>
      this == PersonaType.organiser || this == PersonaType.contributor;

  /// Host-equivalent: the legacy host and the unified Partner.
  bool get hasHostCapabilities =>
      this == PersonaType.host || this == PersonaType.partner;

  String get description {
    switch (this) {
      case PersonaType.player:
        return 'Find and join games in your area';
      case PersonaType.organiser:
        return 'Create and manage sports events';
      case PersonaType.host:
        return 'List your venue for sports activities';
      case PersonaType.socialiser:
        return 'Connect with other sports enthusiasts';
      case PersonaType.contributor:
        return 'Find, join and organise games';
      case PersonaType.partner:
        return 'List your venue for sports activities';
    }
  }

  /// Convert from database string value. Unknown values are `null` (an
  /// explicit unknown state), never a silent Player.
  static PersonaType? fromString(String? value) => personaTypeOrNull(value);
}

/// Parses a persona name exactly: `null` for anything that is not one of the
/// six `persona_type` values (unlike [PersonaType.fromString], which falls
/// back to player). A persona that is not known must not be guessed.
PersonaType? personaTypeOrNull(String? value) {
  if (value == null) return null;
  final name = value.toLowerCase();
  for (final persona in PersonaType.values) {
    if (persona.name == name) return persona;
  }
  return null;
}

/// The single source of truth for who may create a game or a meet-up
/// (CEO product ruling, 2026-10-06): the player and the organiser may; the
/// socialiser and the host may not. Create post is not governed by this.
///
/// CEO decision, 2026-12-24 (KAN-1093 B3): the partner may create games and
/// meet-ups too; its "+" menu follows the Creation design ("+ menu · New ·
/// partner": Create post, Create game or meetup, Create class). This replaces
/// the 2026-10-06 ruling for the partner only; the host and the socialiser
/// still may not.
///
/// An unknown persona (`null`: the active profile has not loaded, or its
/// persona is not one we know) is **not allowed**. The Create menu hides the
/// two tiles until the persona is known, so a socialiser or host never sees a
/// flash of them. The server stays the authority and refuses a disallowed
/// persona itself (`persona_not_allowed`).
bool canCreateGameOrMeetup(PersonaType? persona) =>
    persona != null &&
    (persona.hasPlayerCapabilities ||
        persona.hasOrganiserCapabilities ||
        persona == PersonaType.partner);
