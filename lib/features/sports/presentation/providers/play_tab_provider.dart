// KAN-1097: the Play tab is in the bottom bar from the first frame on every
// cold start. It is removed only once loaded data (`mySportsNavProvider`
// non-null) says the viewer has no games or meetups sports; a slow or failed
// load never hides it. The last loaded answer is kept on the device and used
// on the next start until fresh data arrives.

import 'package:dabbler/core/config/feature_flags.dart';
import 'package:dabbler/features/sports/presentation/providers/my_sports_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Whether loaded [mine] gives Play a place in the navigation.
bool playShownFor(MySports mine) =>
    mine.showsGames || (FeatureFlags.enableMeetups && mine.showsMeetups);

class PlayTabVisible extends Notifier<bool> {
  static const String preferenceKey = 'nav_play_tab_visible';

  bool _loaded = false;

  @override
  bool build() {
    ref.listen<MySports?>(mySportsNavProvider, (_, next) {
      if (next != null) _apply(playShownFor(next));
    });
    final now = ref.read(mySportsNavProvider);
    if (now != null) {
      final shown = playShownFor(now);
      _loaded = true;
      _save(shown);
      return shown;
    }
    _restore();
    return true;
  }

  void _apply(bool shown) {
    _loaded = true;
    state = shown;
    _save(shown);
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getBool(preferenceKey);
      if (!_loaded && saved != null) state = saved;
    } catch (_) {
      // No saved value (or no storage): the tab stays shown.
    }
  }

  Future<void> _save(bool shown) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(preferenceKey, shown);
    } catch (_) {}
  }
}

/// The Play tab's visibility in the bottom bar (KAN-1097): true until loaded
/// data or the saved last value says otherwise.
final playTabVisibleProvider = NotifierProvider<PlayTabVisible, bool>(
  PlayTabVisible.new,
);
