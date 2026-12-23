// The 7E "class cancelled" sheet is shown once per class (KAN-1093). The ids
// already shown are kept in SharedPreferences, so the sheet stays dismissed
// across navigation and app restarts; later opens show only the 2F banner.

import 'package:shared_preferences/shared_preferences.dart';

class ClassCancelSeen {
  ClassCancelSeen(this._prefs);

  static const String prefsKey = 'classes_cancel_sheet_seen_ids';
  static const int _keep = 100;

  final Future<SharedPreferences> Function() _prefs;

  /// Ids claimed in this run, so the sheet stays shown once even when the
  /// store cannot be read.
  final Set<String> _session = <String>{};

  /// True the first time [classId] is claimed; false on every later call,
  /// in this run or after a restart.
  Future<bool> claim(String classId) async {
    if (!_session.add(classId)) return false;
    try {
      final prefs = await _prefs();
      final seen = prefs.getStringList(prefsKey) ?? const <String>[];
      if (seen.contains(classId)) return false;
      final next = <String>[...seen, classId];
      await prefs.setStringList(
        prefsKey,
        next.length > _keep ? next.sublist(next.length - _keep) : next,
      );
    } catch (_) {
      // Unreadable store: fall back to once per run.
    }
    return true;
  }
}
