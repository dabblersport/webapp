import 'package:dabbler/services/moderation_service.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provider that checks if a profile is under takedown
/// Uses autoDispose.family to cache per profileId and clean up when not needed
final profileTakedownProvider = FutureProvider.autoDispose.family<bool, String>(
  (ref, profileId) async {
    try {
      final moderationService = ref.read(moderationServiceProvider);
      return await moderationService
          .isContentTakedown(ModTarget.profile, profileId)
          .timeout(DabblerMotion.timeoutNetwork);
    } catch (e) {
      // If check fails, assume not takedown to avoid blocking content
      return false;
    }
  },
);
