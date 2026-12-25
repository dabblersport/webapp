// KAN-1065: the "Squads" row on my Profile. Shown only to a player profile
// (squads are players only) and while FeatureFlags.enableSquads is on.

import 'package:dabbler/core/config/feature_flags.dart';
import 'package:dabbler/features/squads/presentation/squads_providers.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class ProfileSquadsEntry extends ConsumerWidget {
  const ProfileSquadsEntry({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!FeatureFlags.enableSquads) return const SizedBox.shrink();
    final playerId = ref.watch(squadPlayerProfileIdProvider).valueOrNull;
    if (playerId == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: DabblerSpacing.space6),
      child: DabblerInputRow(
        key: const ValueKey<String>('profile-squads-entry'),
        // KAN-1101: unboxed, so its content starts on the page gutter.
        flat: true,
        showDivider: false,
        leading: const DabblerIcon('people'),
        title: l.squads_title,
        subtitle: l.squads_profile_row_sub,
        trailing: const DabblerChevron(),
        onTap: () => context.push(RoutePaths.squads),
      ),
    );
  }
}
