import 'package:dabbler/l10n/app_localizations.dart';

/// KAN-1081: the one place a sport key is normalised.
///
/// The database names sports by `sports.sport_key` (`road_cycling`,
/// `gym_training`), the design system by its own kebab-case key (`cycling`,
/// `gym`), and older code by display names (`Soccer`, `Gym`). Every map keyed
/// on a sport resolves through [canonicalSportKey] so all spellings land on the
/// same entry, and no active sport falls to a generic default.

/// The eleven active physical sports, by `sports.sport_key`.
const List<String> kActiveSportKeys = <String>[
  'football',
  'padel',
  'cricket',
  'gym_training',
  'badminton',
  'basketball',
  'road_cycling',
  'running',
  'swimming',
  'tennis',
  'volleyball',
];

/// Spellings that are not the database key -> the database key.
const Map<String, String> _aliases = <String, String>{
  'soccer': 'football',
  'gym': 'gym_training',
  'fitness': 'gym_training',
  // KAN-1147: the sport's names on the server, old and new, in both languages.
  'gym_&_fitness': 'gym_training',
  'gym_and_fitness': 'gym_training',
  'gym_fitness': 'gym_training',
  'جيم': 'gym_training',
  'الجيم': 'gym_training',
  'جيم_ولياقة': 'gym_training',
  'لياقة': 'gym_training',
  'cycling': 'road_cycling',
  'cycling_road': 'road_cycling',
  'road_cycle': 'road_cycling',
  'bike': 'road_cycling',
  'biking': 'road_cycling',
  'run': 'running',
  'swim': 'swimming',
  'tabletennis': 'table_tennis',
  'ping_pong': 'table_tennis',
};

/// The `sports.sport_key` for any spelling of a sport (key, design-system key
/// or English name, any case, spaces/hyphens/brackets allowed); null for an
/// empty input. An unknown sport is returned normalised, unchanged otherwise.
String? canonicalSportKey(String? raw) {
  if (raw == null) return null;
  final norm = raw
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'[()]'), '')
      .replaceAll(RegExp(r'[\s\-]+'), '_')
      .replaceAll(RegExp(r'_+$'), '');
  if (norm.isEmpty) return null;
  return _aliases[norm] ?? norm;
}

/// KAN-1147: the sports of [names] the app knows as live, once each, spelled as
/// given. A retired key (`hiit`, `yoga`) has no name to show, so it is left out.
List<String> liveSports(Iterable<String> names) {
  final seen = <String>{};
  return <String>[
    for (final name in names)
      if (canonicalSportKey(name) case final String key
          when kActiveSportKeys.contains(key) && seen.add(key))
        name,
  ];
}

/// The design-system sport key (`DabblerSport.key`) for any spelling.
String? designSportKey(String? raw) {
  final key = canonicalSportKey(raw);
  return switch (key) {
    null => null,
    'gym_training' => 'gym',
    'road_cycling' => 'cycling',
    _ => key.replaceAll('_', '-'),
  };
}

/// The per-sport emoji used by badges, achievements and chips. Each active
/// sport has its own, except padel, which shares tennis's ball (CEO call).
const Map<String, String> kSportEmoji = <String, String>{
  'football': '⚽️',
  'padel': '🎾',
  'cricket': '🏏',
  'gym_training': '🏋️',
  'badminton': '🏸',
  'basketball': '🏀',
  'road_cycling': '🚴',
  'running': '🏃',
  'swimming': '🏊',
  'tennis': '🎾',
  'volleyball': '🏐',
};

/// The emoji for any spelling of a sport, or null for a sport without one.
String? sportEmoji(String? raw) => kSportEmoji[canonicalSportKey(raw)];

/// Sports that can be done alone (`sports.can_solo = true`), so the only ones
/// a meetup may use. The composer reads the flag from the database; this is
/// the client-side guard for rows that lack it.
const Set<String> kSoloSportKeys = <String>{
  'gym_training',
  'running',
  'road_cycling',
  'swimming',
};

/// Whether a meetup may be created for [raw]. Games are allowed for every
/// active sport.
bool isMeetupSport(String? raw) =>
    kSoloSportKeys.contains(canonicalSportKey(raw));

/// The localized display name of any spelling of a sport; the generic "Sport"
/// only for a sport outside the active set (and yoga).
String sportLabel(AppLocalizations l10n, String? raw) =>
    switch (canonicalSportKey(raw)) {
      'football' => l10n.venue_sport_football,
      'padel' => l10n.venue_sport_padel,
      'cricket' => l10n.venue_sport_cricket,
      'gym_training' => l10n.venue_sport_gym,
      'badminton' => l10n.venue_sport_badminton,
      'basketball' => l10n.venue_sport_basketball,
      'road_cycling' => l10n.venue_sport_cycling,
      'running' => l10n.venue_sport_running,
      'swimming' => l10n.venue_sport_swimming,
      'tennis' => l10n.venue_sport_tennis,
      'volleyball' => l10n.venue_sport_volleyball,
      'yoga' => l10n.venue_sport_yoga,
      _ => l10n.venue_sport_other,
    };

/// KAN-1147: a sport's name on a chip, pill, tab or card tag. A sport with a
/// short name ("Gym & Fitness" is "Fitness") shows it there; every other sport
/// keeps [name]. Sentences, titles, rows and pickers use the full name.
String sportChipLabel(AppLocalizations l10n, String name, {String? key}) =>
    canonicalSportKey(key) == 'gym_training' ||
        canonicalSportKey(name) == 'gym_training'
    ? l10n.sport_short_gym
    : name;

/// A sport row's display name in the viewer's language (KAN-1081 QA): in
/// Arabic the row's `name_ar`, else the ARB name of its key or English name;
/// in any other language `name_en`, else the ARB name. Never English text in
/// an Arabic screen for an active sport.
String localizedSportName(
  AppLocalizations l10n, {
  required String languageCode,
  String? key,
  String? nameEn,
  String? nameAr,
}) {
  final ar = nameAr?.trim();
  final en = nameEn?.trim();
  if (languageCode == 'ar') {
    if (ar != null && ar.isNotEmpty) return ar;
    final label = sportLabel(l10n, key ?? en);
    // A sport outside the ARB set keeps its own name, not the generic one.
    if (label == l10n.venue_sport_other && en != null && en.isNotEmpty) {
      return en;
    }
    return label;
  }
  if (en != null && en.isNotEmpty) return en;
  return sportLabel(l10n, key);
}
