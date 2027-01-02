import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:dabbler/core/utils/sport_keys.dart';

/// KAN-1154: the short sport names of the database (`sports.short_name_en`,
/// `short_name_ar`), for chips, tabs and card tags.
///
/// They come with the sports lists the app loads anyway ([learn]); nothing is
/// requested for them. The last known ones are kept on the device and read
/// before the first frame ([preload]), so a chip has its short name at once
/// and offline. A sport without a short name shows its full name.
class SportShortNames extends ChangeNotifier {
  SportShortNames();

  static final SportShortNames instance = SportShortNames();

  static const String prefsKey = 'sport_short_names.v1';

  /// Keyed by `sports.sport_key` (or the English name's key for a row that
  /// does not carry it).
  final Map<String, _ShortName> _names = <String, _ShortName>{};

  /// Reads the names kept on the device. Names already learned win.
  Future<void> preload() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(prefsKey);
      if (raw == null) return;
      for (final e in (jsonDecode(raw) as Map<String, dynamic>).entries) {
        final v = Map<String, dynamic>.from(e.value as Map);
        _names.putIfAbsent(
          e.key,
          () => _ShortName(_text(v['en']), _text(v['ar']), <String>{
            for (final a in v['names'] as List<dynamic>) a as String,
          }),
        );
      }
      notifyListeners();
    } catch (_) {
      // Nothing readable: the names come with the next sports list.
    }
  }

  /// Takes the short names of `sports` rows. Rows read without the two
  /// columns are skipped.
  void learn(Iterable<Map<String, dynamic>> rows) {
    final before = jsonEncode(_names);
    for (final r in rows) {
      if (!r.containsKey('short_name_en') && !r.containsKey('short_name_ar')) {
        continue;
      }
      final nameEn = canonicalSportKey(r['name_en'] as String?);
      final key = canonicalSportKey(r['sport_key'] as String?) ?? nameEn;
      if (key == null) continue;
      final en = _text(r['short_name_en']);
      final ar = _text(r['short_name_ar']);
      if (en == null && ar == null) {
        _names.remove(key);
      } else {
        _names[key] = _ShortName(en, ar, <String>{
          ?nameEn,
          ?canonicalSportKey(r['name_ar'] as String?),
        });
      }
    }
    final after = jsonEncode(_names);
    if (after == before) return;
    notifyListeners();
    _save(after);
  }

  /// The short name of the sport spelled [raw] (key or name in either
  /// language), or null when it has none in [languageCode].
  String? of(String? raw, String languageCode) {
    final key = canonicalSportKey(raw);
    if (key == null) return null;
    final n =
        _names[key] ??
        _names.values.where((n) => n.names.contains(key)).firstOrNull;
    return languageCode == 'ar' ? n?.ar : n?.en;
  }

  @visibleForTesting
  void clear() => _names.clear();

  static String? _text(Object? v) =>
      v is String && v.trim().isNotEmpty ? v.trim() : null;

  static Future<void> _save(String json) async {
    try {
      await (await SharedPreferences.getInstance()).setString(prefsKey, json);
    } catch (_) {
      // Not kept: the names come again with the next sports list.
    }
  }
}

class _ShortName {
  const _ShortName(this.en, this.ar, this.names);
  final String? en;
  final String? ar;

  /// The sport's full names, normalised, for a chip that only has a name.
  final Set<String> names;

  Map<String, dynamic> toJson() => <String, dynamic>{
    'en': en,
    'ar': ar,
    'names': names.toList(),
  };
}

/// Rebuilds the chips under it when the short names change.
class SportShortNamesScope extends InheritedNotifier<SportShortNames> {
  SportShortNamesScope({super.key, required super.child})
    : super(notifier: SportShortNames.instance);

  static SportShortNames of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<SportShortNamesScope>()
          ?.notifier ??
      SportShortNames.instance;
}

/// A sport's name on a chip, pill, tab or card tag: the short name of its own
/// row ([shortEn], [shortAr]) when that carries one, else the last known one,
/// else [name]. Sentences, titles, rows and pickers use the full name.
String sportChipLabel(
  BuildContext context,
  String name, {
  String? key,
  String? shortEn,
  String? shortAr,
}) {
  final lang = Localizations.localeOf(context).languageCode;
  final own = SportShortNames._text(lang == 'ar' ? shortAr : shortEn);
  if (own != null) return own;
  final names = SportShortNamesScope.of(context);
  return names.of(key, lang) ?? names.of(name, lang) ?? name;
}
