// KAN-1078 item 1: on landing on Home the client sent ~10 identical
// `profiles?select=id&user_id=eq.<uid>&is_active=eq.true…&limit=1` requests
// in a second (plus persona/profile-type variants), from ~24 call sites that
// each looked the id up themselves. Every one of them now asks this resolver:
// one request per (auth user, filter) for the session, concurrent callers
// share the in-flight Future, and the cache is dropped on sign-out, user
// change, profile create/switch/delete.

import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';

/// Reads the oldest active profile id for [userId], optionally narrowed by
/// `persona_type` or `profile_type`. Returns null when there is none.
typedef ProfileIdFetcher =
    Future<String?> Function(
      String userId, {
      String? personaType,
      String? profileType,
      SupabaseClient? client,
    });

class ActiveProfileIdResolver {
  ActiveProfileIdResolver({ProfileIdFetcher? fetcher, String? Function()? uid})
    : _fetcher = fetcher ?? _supabaseFetch,
      _uid = uid ?? _supabaseUid;

  /// The app's one resolver.
  static final ActiveProfileIdResolver instance = ActiveProfileIdResolver();

  final ProfileIdFetcher _fetcher;
  final String? Function() _uid;

  String? _userId;
  SupabaseClient? _client;
  final Map<String, String> _ids = {};
  final Map<String, Future<String?>> _inFlight = {};
  int _generation = 0;

  static String? _supabaseUid() {
    try {
      return Supabase.instance.client.auth.currentUser?.id;
    } catch (_) {
      return null;
    }
  }

  static Future<String?> _supabaseFetch(
    String userId, {
    String? personaType,
    String? profileType,
    SupabaseClient? client,
  }) async {
    var query = (client ?? Supabase.instance.client)
        .from(SupabaseConfig.usersTable)
        .select('id')
        .eq('user_id', userId)
        .eq('is_active', true);
    if (personaType != null) query = query.eq('persona_type', personaType);
    if (profileType != null) query = query.eq('profile_type', profileType);
    final rows = await query.order('created_at', ascending: true).limit(1);
    if ((rows as List).isEmpty) return null;
    return rows.first['id'] as String?;
  }

  /// The signed-in user's profile id: the oldest active profile, or the one
  /// for [personaType] / [profileType] when given. [userId] defaults to the
  /// signed-in user; another user's id is looked up the same way (cached
  /// under that id only while it is also the signed-in user). [client] is
  /// the caller's own Supabase client (repositories inject one); a different
  /// client than the last one starts a fresh cache.
  Future<String?> resolve({
    String? personaType,
    String? profileType,
    String? userId,
    SupabaseClient? client,
  }) {
    if (client != null && !identical(client, _client)) {
      clear(newUserId: _uid());
      _client = client;
    }
    final uid = userId ?? _uid();
    if (uid == null) return Future.value(null);
    final current = _uid();
    if (current != null && current != _userId) clear(newUserId: current);
    // Without a signed-in id to compare (a caller with its own client), the
    // asked id is the session's.
    if (current == null && _userId == null) _userId = uid;
    if (uid != _userId) {
      return _fetcher(
        uid,
        personaType: personaType,
        profileType: profileType,
        client: _client,
      );
    }
    final key = '${personaType ?? ''}|${profileType ?? ''}';
    final cached = _ids[key];
    if (cached != null) return Future.value(cached);
    final pending = _inFlight[key];
    if (pending != null) return pending;
    final gen = _generation;
    final future = _fetcher(
      uid,
      personaType: personaType,
      profileType: profileType,
      client: _client,
    );
    _inFlight[key] = future;
    future.then(
      (id) {
        if (gen != _generation) return;
        _inFlight.remove(key);
        if (id != null) _ids[key] = id;
      },
      onError: (Object _) {
        if (gen == _generation) _inFlight.remove(key);
      },
    );
    return future;
  }

  /// Seeds the cache with an id already known (e.g. the loaded profile).
  void prime(String userId, String profileId, {String? personaType}) {
    if (userId != _userId) clear(newUserId: userId);
    _ids['${personaType ?? ''}|'] = profileId;
  }

  /// Sign-out, user change, profile create, switch or delete.
  void clear({String? newUserId}) {
    _generation++;
    _userId = newUserId ?? _uid();
    _ids.clear();
    _inFlight.clear();
  }
}
