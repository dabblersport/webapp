import 'package:dabbler/features/profile/domain/models/persona_rules.dart';

/// KAN-1150: the venue spaces offered for a format, out of all the sport's
/// active [spaces]: the ones that carry [variantKey].
List<Map<String, dynamic>> spacesForFormat(
  List<Map<String, dynamic>> spaces,
  String variantKey,
) {
  final tagged = <Map<String, dynamic>>[
    for (final s in spaces)
      if ((s['sport_variant_keys'] as List?)?.contains(variantKey) ?? false) s,
  ];
  // Temporary until venues have formats recorded (KAN-1151): then drop this line.
  if (tagged.isEmpty) return spaces;
  return tagged;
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

/// KAN-934: the actor Create game sends as `p_actor_type`: 'player' for a
/// persona that can play, else 'organiser'. There is no "Create as" choice.
String gameComposerActorFor(PersonaType? persona) {
  final canPlay = persona?.hasPlayerCapabilities ?? false;
  final canOrganise = persona?.hasOrganiserCapabilities ?? false;
  if (canPlay) return 'player';
  return canOrganise ? 'organiser' : 'player';
}
