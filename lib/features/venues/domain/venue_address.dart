import 'package:dabbler/data/models/games/venue.dart';

/// KAN-1143: the parts of a venue's place line for [languageCode]: its address
/// in that language, then each of the area, city and country the address does
/// not already name. [localize] gives a part's name in the app's language.
List<String> venuePlaceParts(
  Venue venue, {
  required String languageCode,
  required String Function(String part) localize,
  List<String> Function(Venue venue) after = _areaOnly,
}) {
  final address = localize(venue.localizedAddress(languageCode)).trim();
  final parts = <String>[if (address.isNotEmpty) address];
  for (final raw in after(venue)) {
    final shown = localize(raw).trim();
    if (shown.isEmpty) continue;
    // The two addresses are one place, but the Arabic one often spells the
    // area its own way, so the English pair is asked too.
    if (parts.any((p) => addressNames(p, shown)) ||
        addressNames(venue.addressLine1, raw)) {
      continue;
    }
    parts.add(shown);
  }
  return parts;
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
