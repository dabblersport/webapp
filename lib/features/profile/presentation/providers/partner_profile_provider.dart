import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/core/fp/result.dart';
import 'package:dabbler/features/profile/presentation/models/partner_profile_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// KAN-1115: the Partner profile of a `profiles.id`, the same read for its
/// owner and a visitor. A failed read is an error, never zeros.
final partnerProfileProvider = FutureProvider.autoDispose
    .family<PartnerProfileData, String>((ref, profileId) async {
      final Result<PartnerProfileData, Failure> read = await loadPartnerProfile(
        Supabase.instance.client,
        profileId,
      );
      return read.fold((Failure f) => throw f, (PartnerProfileData d) => d);
    });

Future<Result<PartnerProfileData, Failure>> loadPartnerProfile(
  SupabaseClient supabase,
  String profileId,
) => Result.guard(() async {
  final Object? json = await supabase.rpc<Object?>(
    SupabaseConfig.rpcPartnerProfileFn,
    params: <String, dynamic>{'p_profile_id': profileId},
  );
  return PartnerProfileData.fromJson(Map<String, dynamic>.from(json! as Map));
}, (Object e) => Failure.from(e));
