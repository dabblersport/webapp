import 'package:dabbler/data/models/games/venue.dart';

/// KAN-1143: the parts of a venue's place line for [languageCode]: its address
/// in that language, then each of the area, city and country the address does
/// not already name. [localize] gives a part's name in the app's language.
/// An area written "A / B" is read name by name, and only the names the address
/// lacks are added. An Arabic address takes no name that has no Arabic.
List<String> venuePlaceParts(
  Venue venue, {
  required String languageCode,
  required String Function(String part) localize,
  List<String> Function(Venue venue) after = _areaOnly,
}) {
  final address = localize(venue.localizedAddress(languageCode)).trim();
  final parts = <String>[if (address.isNotEmpty) address];
  for (final raw in after(venue)) {
    final missing = <String>[
      for (final (name, shown) in _namesOf(raw, localize))
        // The two addresses are one place, but the Arabic one often spells the
        // area its own way, so the English pair is asked too.
        if (shown.isNotEmpty &&
            !parts.any((p) => addressNames(p, shown)) &&
            !addressNames(venue.addressLine1, name) &&
            !(_arabic.hasMatch(address) && !_arabic.hasMatch(shown)))
          shown,
    ];
    if (missing.isNotEmpty) parts.add(missing.join(' / '));
  }
  return parts;
}

final RegExp _arabic = RegExp(r'\p{Script=Arabic}', unicode: true);

/// The names in [raw] ("A / B" holds two), each with its [localize]d form: from
/// the translation of the whole when it has as many names, else its own.
List<(String, String)> _namesOf(String raw, String Function(String) localize) {
  List<String> split(String s) => <String>[
    for (final n in s.split('/'))
      if (n.trim().isNotEmpty) n.trim(),
  ];
  final whole = localize(raw).trim();
  final names = split(raw);
  if (whole == raw.trim()) {
    return <(String, String)>[for (final n in names) (n, localize(n).trim())];
  }
  final shown = split(whole);
  return shown.length == names.length
      ? <(String, String)>[
          for (var i = 0; i < names.length; i++) (names[i], shown[i]),
        ]
      : <(String, String)>[(raw, whole)];
}

List<String> _areaOnly(Venue venue) => <String>[venue.city];

/// Whether one comma-separated piece of [address] holds every word of [name],
/// in any order, whatever the case, the Arabic article or the hamza.
bool addressNames(String address, String name) {
  final words = _words(name);
  if (words.isEmpty) return false;
  return address.split(RegExp('[,،·]')).any((piece) {
    final held = _words(piece);
    return words.every(held.contains);
  });
}

Set<String> _words(String text) => <String>{
  for (final word
      in text
          .toLowerCase()
          .replaceAll(RegExp('[\u064B-\u0652\u0640]'), '')
          .replaceAll(RegExp('[أإآ]'), 'ا')
          .replaceAll('ى', 'ي')
          .replaceAll('ة', 'ه')
          .replaceAll('ء', '')
          .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true)))
    if (word.isNotEmpty)
      word.startsWith('ال') && word.length > 3 ? word.substring(2) : word,
};
