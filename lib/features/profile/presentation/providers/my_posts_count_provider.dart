import 'package:dabbler/core/config/supabase_config.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Provider to get current user's posts count. A failed fetch surfaces as an
/// error (the profile shows a retry); 0 means a successful fetch found none.
final myPostsCountProvider = FutureProvider.autoDispose<int>((ref) async {
  final supabase = Supabase.instance.client;
  final userId = supabase.auth.currentUser?.id;
  if (userId == null) return 0;

  final response = await supabase
      .from(SupabaseConfig.postsTable)
      .select('id')
      .eq('author_user_id', userId)
      .eq('is_deleted', false)
      .eq('is_hidden_admin', false);

  return (response as List).length;
});
