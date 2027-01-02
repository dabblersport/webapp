import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/features/classes/domain/class_zone.dart';

/// Raw access to the class RPCs (KAN-1082). Returns the JSON as sent; the
/// repository parses it and maps errors.
abstract class ClassesDataSource {
  Future<List<Map<String, dynamic>>> sports();
  Future<List<Map<String, dynamic>>> list({
    List<String>? sportIds,
    required DateTime from,
    DateTime? to,
  });
  Future<Map<String, dynamic>> getClass(String classId);
  Future<Map<String, dynamic>> getCourse(String courseId);
  Future<String> create(String fn, Map<String, dynamic> params);
  Future<Map<String, dynamic>> call(String fn, Map<String, dynamic> params);

  /// `rpc_my_classes`: [limit] rows; [before] (a class-zone wall time) pages
  /// the past, newest first, from the classes that started before it.
  Future<List<Map<String, dynamic>>> myClasses(
    String role,
    String when, {
    int limit = 50,
    DateTime? before,
  });

  /// The host profile's own `avatar_url` (KAN-1093 D5): the list and course
  /// RPCs send only `partner_profile_id`.
  Future<String?> hostAvatar(String profileId);

  /// The active venue spaces of a sport, with their venue (the creation
  /// flow's "Venue · Pick from the list", KAN-1093).
  Future<List<Map<String, dynamic>>> venueSpaces(String sportId);
}

class SupabaseClassesDataSource implements ClassesDataSource {
  SupabaseClassesDataSource(this._client);
  final SupabaseClient _client;

  static List<Map<String, dynamic>> _rows(dynamic data) =>
      <Map<String, dynamic>>[
        for (final r in (data as List<dynamic>))
          Map<String, dynamic>.from(r as Map),
      ];

  @override
  Future<List<Map<String, dynamic>>> sports() async => _rows(
    await _client
        .from(SupabaseConfig.sportsTable)
        .select('id,name_en,name_ar,short_name_en,short_name_ar,emoji')
        .eq('is_active', true)
        // KAN-1093 D2: the most played sports first (`sports.player_count`,
        // KAN-1059), then by name. No sort column exists on `sports`.
        .order('player_count', ascending: false)
        .order('name_en'),
  );

  @override
  Future<List<Map<String, dynamic>>> list({
    List<String>? sportIds,
    required DateTime from,
    DateTime? to,
  }) async => _rows(
    await _client.rpc(
      SupabaseConfig.rpcListClassesFn,
      params: {
        'p_sport_ids': (sportIds == null || sportIds.isEmpty) ? null : sportIds,
        'p_from': ClassZone.current.toUtc(from).toIso8601String(),
        'p_to': to == null
            ? null
            : ClassZone.current.toUtc(to).toIso8601String(),
        'p_kind': null,
      },
    ),
  );

  @override
  Future<Map<String, dynamic>> getClass(String classId) async =>
      Map<String, dynamic>.from(
        await _client.rpc(
              SupabaseConfig.rpcGetClassFn,
              params: {'p_class_id': classId},
            )
            as Map,
      );

  @override
  Future<Map<String, dynamic>> getCourse(String courseId) async =>
      Map<String, dynamic>.from(
        await _client.rpc(
              SupabaseConfig.rpcGetCourseFn,
              params: {'p_course_id': courseId},
            )
            as Map,
      );

  @override
  Future<String> create(String fn, Map<String, dynamic> params) async =>
      (await _client.rpc(fn, params: params)) as String;

  @override
  Future<Map<String, dynamic>> call(
    String fn,
    Map<String, dynamic> params,
  ) async {
    final data = await _client.rpc(fn, params: params);
    return data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
  }

  @override
  Future<String?> hostAvatar(String profileId) async {
    final row = await _client
        .from(SupabaseConfig.usersTable)
        .select('avatar_url')
        .eq('id', profileId)
        .maybeSingle();
    final v = row?['avatar_url'];
    return v is String && v.trim().isNotEmpty ? v : null;
  }

  @override
  Future<List<Map<String, dynamic>>> venueSpaces(String sportId) async => _rows(
    await _client
        .from(SupabaseConfig.venueSpacesTable)
        .select(
          'id, name_en, name_ar, '
          'venue:venues(*)',
        )
        .eq('sport_id', sportId)
        .eq('is_active', true),
  );

  @override
  Future<List<Map<String, dynamic>>> myClasses(
    String role,
    String when, {
    int limit = 50,
    DateTime? before,
  }) async => _rows(
    await _client.rpc(
      SupabaseConfig.rpcMyClassesFn,
      params: {
        'p_role': role,
        'p_when': when,
        'p_limit': limit,
        if (before != null)
          'p_before': ClassZone.current.toUtc(before).toIso8601String(),
      },
    ),
  );
}
