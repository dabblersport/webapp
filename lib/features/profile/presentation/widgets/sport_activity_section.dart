import 'package:dabbler/widgets/load_error.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dabbler/features/profile/presentation/models/sport_profile_route_args.dart';
import 'package:dabbler/features/profile/presentation/providers/sport_profile_view_provider.dart';
import 'package:dabbler/features/profile/presentation/widgets/sport_profile_section_widgets.dart';
import 'package:dabbler/core/feed/post_layout_resolver.dart';
import 'package:dabbler/l10n/app_localizations.dart';

/// "Sport Activity" card: posts the user authored/commented/reacted for this
/// sport, loaded independently of the rest of the sport profile screen.
class SportActivitySection extends ConsumerWidget {
  const SportActivitySection({super.key, required this.args});

  final SportProfileRouteArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activityAsync = ref.watch(sportActivityProvider(args));

    return SportSectionCard(
      title: AppLocalizations.of(context).sport_trk_activity,
      child: activityAsync.when(
        loading: () => const SportSectionLoading(),
        error: (e, _) => LoadError(
          error: e,
          icon: 'danger',
          title: AppLocalizations.of(context).profile_error_failed_load_posts,
          size: DabblerEmptyStateSize.inline,
          onRetry: () => ref.invalidate(sportActivityProvider(args)),
        ),
        data: (activity) => activity.isEmpty
            ? SportEmptySection(
                icon: 'document-text',
                message: AppLocalizations.of(context).sport_trk_no_posts,
              )
            : Column(
                children: activity.map((item) {
                  return Padding(
                    padding: const EdgeInsets.only(
                      bottom: DabblerSpacing.space4,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: DabblerSpacing.space2,
                          runSpacing: DabblerSpacing.space2,
                          children: item.sources
                              .map(
                                (source) => DabblerBadge(
                                  label: _sourceLabel(context, source),
                                  tone: DabblerBadgeTone.withIcon,
                                ),
                              )
                              .toList(),
                        ),
                        const DabblerGap.v(DabblerSpacing.space2),
                        resolvePostLayout(item.post),
                      ],
                    ),
                  );
                }).toList(),
              ),
      ),
    );
  }

  static String _sourceLabel(BuildContext context, SportActivitySource source) {
    switch (source) {
      case SportActivitySource.authored:
        return AppLocalizations.of(context).sport_trk_authored;
      case SportActivitySource.commented:
        return AppLocalizations.of(context).sport_trk_commented;
      case SportActivitySource.reacted:
        return AppLocalizations.of(context).sport_trk_reacted;
    }
  }
}
