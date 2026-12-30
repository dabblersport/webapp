import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dabbler/data/models/area.dart';
import 'package:dabbler/features/location/providers/location_providers.dart';

/// KAN-1110: the Arabic names of the areas (`areas.name_ar`), found by the
/// area's id or its English name. An area without one reads in English.
class AreaNames {
  AreaNames(Iterable<Area> areas)
    : _byId = <String, String>{
        for (final Area a in areas)
          if (_text(a.nameAr) case final String ar) a.id: ar,
      },
      _byName = <String, String>{
        for (final Area a in areas)
          if (_text(a.nameAr) case final String ar) _key(a.name): ar,
      };

  static final AreaNames none = AreaNames(const <Area>[]);

  final Map<String, String> _byId;
  final Map<String, String> _byName;

  /// The Arabic name, or null when there is none. [name], as the row shows
  /// it, goes first: a venue's own text can name another place than its area.
  String? arabic(String? name, {String? id}) =>
      _byName[_key(name ?? '')] ?? _byId[id];

  static String _key(String s) => s.trim().toLowerCase();
  static String? _text(String? s) =>
      s == null || s.trim().isEmpty ? null : s.trim();
}

/// The area names, read once. Empty while loading, when the read fails, and
/// for an app that is ahead of the `name_ar` column.
final areaNamesProvider = FutureProvider<AreaNames>((ref) async {
  final result = await ref.watch(areaRepositoryProvider).getActiveAreas();
  return result.fold((_) => AreaNames.none, AreaNames.new);
});

/// The names an Arabic screen shows and searches; an English one reads none.
AreaNames watchAreaNames(BuildContext context, WidgetRef ref) =>
    Localizations.localeOf(context).languageCode == 'ar'
    ? ref.watch(areaNamesProvider).valueOrNull ?? AreaNames.none
    : AreaNames.none;
