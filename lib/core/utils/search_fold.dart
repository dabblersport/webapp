/// [text] as a search compares it: trimmed, lower case, and for Arabic
/// without diacritics or tatweel, with أ إ آ ٱ as ا, ة as ه and ى as ي, so a
/// name is found however it is typed.
String searchFold(String text) => text
    .trim()
    .toLowerCase()
    .replaceAll(RegExp('[\u0640\u064B-\u065F\u0670]'), '')
    .replaceAll(RegExp('[أإآٱ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي');

/// Whether [query] is found in any of [fields]. An empty query is found in
/// everything.
bool searchMatches(String query, Iterable<String?> fields) {
  final q = searchFold(query);
  return q.isEmpty || fields.any((f) => f != null && searchFold(f).contains(q));
}
