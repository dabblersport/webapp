import 'package:dabbler/features/profile/domain/models/persona_rules.dart';

// TEMPORARY (KAN-1151): set to true once venues have their formats recorded.
const bool venueFormatsRecorded = false;

/// KAN-1150: the venue spaces offered for a format, out of all the sport's
/// active [spaces]. With [formatsRecorded], only the ones that carry
/// [variantKey]; until then all of them, those that carry it first.
List<Map<String, dynamic>> spacesForFormat(
  List<Map<String, dynamic>> spaces,
  String variantKey, {
  bool formatsRecorded = venueFormatsRecorded,
}) {
  bool carries(Map<String, dynamic> s) =>
      (s['sport_variant_keys'] as List?)?.contains(variantKey) ?? false;
  return <Map<String, dynamic>>[
    ...spaces.where(carries),
    if (!formatsRecorded) ...spaces.where((s) => !carries(s)),
  ];
}

/// KAN-1149: the formats by players per side, then name; a format with no
/// number goes last.
List<Map<String, dynamic>> formatsBySize(List<Map<String, dynamic>> variants) {
  int size(Map<String, dynamic> v) =>
      (v['players_per_side'] as num?)?.toInt() ?? 1 << 30;
  String name(Map<String, dynamic> v) => '${v['name_en'] ?? ''}';
  return <Map<String, dynamic>>[...variants]..sort((a, b) {
    final bySize = size(a).compareTo(size(b));
    return bySize != 0 ? bySize : name(a).compareTo(name(b));
  });
}

/// The player steppers' bound when the format sets no limit.
const int kNoFormatPlayerLimit = 99;

/// KAN-1152: the most players a game of a format may take: the format's own
/// [requiredPlayers] and half as many extra. A one-person format, or none
/// chosen, has no limit of its own ([kNoFormatPlayerLimit]).
int maxPlayersForFormat(int? requiredPlayers) {
  if (requiredPlayers == null || requiredPlayers <= 1) {
    return kNoFormatPlayerLimit;
  }
  return requiredPlayers + requiredPlayers ~/ 2;
}

/// KAN-934: the actor Create game sends as `p_actor_type`: 'player' for a
/// persona that can play, else 'organiser'. There is no "Create as" choice.
String gameComposerActorFor(PersonaType? persona) {
  final canPlay = persona?.hasPlayerCapabilities ?? false;
  final canOrganise = persona?.hasOrganiserCapabilities ?? false;
  if (canPlay) return 'player';
  return canOrganise ? 'organiser' : 'player';
}
