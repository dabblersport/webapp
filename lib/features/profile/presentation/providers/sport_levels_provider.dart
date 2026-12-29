import 'package:dabbler/core/utils/sport_keys.dart';
import 'package:dabbler/data/models/sport_profiles/sport_profile.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart'
    show sportProfileServiceProvider;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A sport profile's overall level (0 is not worked out yet) and tier key.
typedef SportLevel = ({double level, String? tier});

/// Each of a profile's sport profiles by canonical sport key, for the Sport
/// profiles sheet (KAN-1119). A tier that cannot be read is left out.
final sportLevelsProvider = FutureProvider.autoDispose
    .family<Map<String, SportLevel>, ({String userId, String profileId})>((
      ref,
      args,
    ) async {
      final service = ref.watch(sportProfileServiceProvider);
      final List<SportProfile> rows = await service.getSportProfilesForUser(
        args.userId,
        profileId: args.profileId,
      );
      final Map<String, String> tiers = <String, String>{};
      await Future.wait(<Future<void>>[
        for (final String id in rows.map((r) => r.tierId).nonNulls.toSet())
          () async {
            try {
              final tier = await service.getTierById(id);
              if (tier != null) tiers[id] = tier.key;
            } catch (_) {
              // The row keeps its level.
            }
          }(),
      ]);
      return <String, SportLevel>{
        for (final SportProfile r in rows)
          canonicalSportKey(r.sportKey) ?? r.sportKey: (
            level: r.overallLevel,
            tier: tiers[r.tierId],
          ),
      };
    });
