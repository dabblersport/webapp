import 'package:dabbler/core/sync/settings_sync.dart';
import 'package:dabbler/core/sync/settings_sync_handlers.dart' show SettingKeys;
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/widgets.dart';
import 'package:dabbler/core/config/supabase_config.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:dabbler/data/models/profile/user_profile.dart';

const _kLangKey = 'mock_language';

/// KAN-1077 D7: the language the user picked on this device and when, kept
/// until the account (server row or cached profile) agrees with it. A stale
/// copy saying otherwise never overrides it. Older than [_kPendingTtlMs] (a day) it is
/// dropped, so a change made on another device still applies.
const _kLangPickedKey = 'language_picked';
const _kLangPickedAtKey = 'language_picked_at';
const _kPendingTtlMs = 24 * 60 * 60 * 1000;
const _kSupported = ['en', 'ar'];

/// Synchronously picks the best supported locale from the device's preferred
/// locale list. Used as the initial state so the very first frame already has
/// the correct language and text direction — no flicker from 'en' → 'ar'.
Locale _deviceLocale() {
  // KAN-1075 D7: the language stored on this device wins over the device
  // language, so a restored session renders it from the first frame.
  final stored = LocaleNotifier._preloaded;
  if (stored != null && _kSupported.contains(stored)) return Locale(stored);
  final locales = WidgetsBinding.instance.platformDispatcher.locales;
  for (final l in locales) {
    if (_kSupported.contains(l.languageCode)) return Locale(l.languageCode);
  }
  return const Locale('en');
}

class LocaleNotifier extends StateNotifier<Locale> {
  LocaleNotifier() : super(_deviceLocale()) {
    _load();
  }

  String? _activeProfileId;

  static String? _preloaded;

  /// KAN-1075 D7: reads the stored language before the first frame (called
  /// from app bootstrap), so the initial state is already the saved choice.
  static Future<void> preload() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _preloaded = prefs.getString(_kLangKey);
    } catch (_) {
      _preloaded = null;
    }
  }

  @visibleForTesting
  static void debugSetPreloaded(String? lang) => _preloaded = lang;

  /// KAN-1058: set once the account's saved language (or a user choice) has
  /// been applied, so the slower start-up read of local storage never
  /// overwrites it with the device language.
  bool _accountApplied = false;

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (_accountApplied) return;
    final saved = prefs.getString(_kLangKey);
    if (saved != null && _kSupported.contains(saved)) {
      state = Locale(saved);
      return;
    }
    final system =
        WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    final resolved = _kSupported.contains(system) ? system : 'en';
    state = Locale(resolved);
    await prefs.setString(_kLangKey, resolved);
  }

  /// Hydrate locale from a loaded profile. Tracks the active profile id so
  /// future setLocale calls write back to the right row.
  ///
  /// KAN-1078: the profile here can be the device's cached copy, older than
  /// the language stored on this device. Until the account's own row has been
  /// read ([hydrateFromLanguage] from `localeAccountSyncProvider`), a profile
  /// that disagrees with the stored choice does not switch the language, so a
  /// reload in Arabic never flashes English first.
  Future<void> hydrateFromProfile(UserProfile? profile) async {
    final lang = profile?.language;
    if (!_serverApplied && lang != null) {
      String? stored;
      try {
        stored = (await SharedPreferences.getInstance()).getString(_kLangKey);
      } catch (_) {}
      if (stored != null && _kSupported.contains(stored) && stored != lang) {
        _activeProfileId = profile?.id;
        return;
      }
    }
    return hydrateFromLanguage(lang, profileId: profile?.id);
  }

  /// Set once the account's own row (not a cached copy) has been applied.
  bool _serverApplied = false;

  /// The account's saved language, read from the server row.
  Future<void> hydrateFromAccount(String? lang, {String? profileId}) {
    _serverApplied = true;
    return hydrateFromLanguage(lang, profileId: profileId);
  }

  /// Apply the language saved on the account (`profiles.language`). This is
  /// the account's source of truth; local storage only seeds the first frame.
  Future<void> hydrateFromLanguage(String? lang, {String? profileId}) async {
    _activeProfileId = profileId;
    if (lang == null || !_kSupported.contains(lang)) return;
    // KAN-1077 D7: a recent pick on this device that the account copy does
    // not reflect yet (a stale cached profile, a write still in flight) wins.
    final picked = await _recentPick();
    if (picked != null) {
      _accountApplied = true;
      if (picked == lang) {
        await _clearPick();
      } else if (state.languageCode != picked) {
        state = Locale(picked);
      }
      return;
    }
    // KAN-608: a language change still waiting for the server is newer.
    // KAN-1075 D7: apply that pending choice (stored on the device) instead
    // of leaving the device-language start state in place.
    if (await SettingsSyncBridge.hasPendingEdit(SettingKeys.language)) {
      _accountApplied = true;
      final prefs = await SharedPreferences.getInstance();
      final local = prefs.getString(_kLangKey);
      if (local != null &&
          _kSupported.contains(local) &&
          state.languageCode != local) {
        state = Locale(local);
      }
      return;
    }
    _accountApplied = true;
    if (state.languageCode == lang) return;
    state = Locale(lang);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLangKey, lang);
  }

  /// User-initiated locale change. Persists to SharedPreferences and, when
  /// logged in, writes to the active profile.
  Future<void> setLocale(Locale locale) async {
    _accountApplied = true;
    if (state.languageCode == locale.languageCode) return;
    // KAN-1077 D7: stored before the switch shows, so a reload right after
    // it comes back in the new language.
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLangKey, locale.languageCode);
    await prefs.setString(_kLangPickedKey, locale.languageCode);
    await prefs.setInt(
      _kLangPickedAtKey,
      DateTime.now().millisecondsSinceEpoch,
    );
    _preloaded = locale.languageCode;
    state = locale;

    final profileId = _activeProfileId;
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null && profileId != null && profileId.isNotEmpty) {
      // KAN-608: applied on the device already; the offline queue sends it.
      if (await SettingsSyncBridge.submit(SettingKeys.language, {
        'profile_id': profileId,
        'language': locale.languageCode,
      })) {
        return;
      }
      try {
        await Supabase.instance.client
            .from(SupabaseConfig.usersTable)
            .update({'language': locale.languageCode})
            .eq('id', profileId);
      } catch (_) {
        // Best-effort — locale state is already updated locally
      }
    }
  }
}

Future<String?> _recentPick() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final picked = prefs.getString(_kLangPickedKey);
    final at = prefs.getInt(_kLangPickedAtKey);
    if (picked == null || at == null || !_kSupported.contains(picked)) {
      return null;
    }
    final age = DateTime.now().millisecondsSinceEpoch - at;
    return age < _kPendingTtlMs ? picked : null;
  } catch (_) {
    return null;
  }
}

Future<void> _clearPick() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kLangPickedKey);
    await prefs.remove(_kLangPickedAtKey);
  } catch (_) {}
}

final localeProvider = StateNotifierProvider<LocaleNotifier, Locale>(
  (ref) => LocaleNotifier(),
);
