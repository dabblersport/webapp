import 'package:dabbler/widgets/load_error.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/profile/presentation/models/contributor_profile_data.dart';
import 'package:dabbler/features/profile/presentation/providers/contributor_profile_provider.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/contributor_bento.dart';
import 'package:dabbler/features/showup_rate/domain/showup_rate.dart';
import 'package:dabbler/features/showup_rate/presentation/widgets/showup_rate_explained.dart';
import 'package:dabbler/features/showup_rate/providers/showup_rate_providers.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// The Contributor's own [ContributorBento] (`Profiles.dc.html` `contributor`
/// and `contributorNew`), read from [contributorProfileProvider].
///
/// Every figure opens what it counts (KAN-1119), with or without a chosen
/// sport: Games history whole, filtered to played or to organised, "How it's
/// counted", and the list of sport profiles.
class OwnContributorBento extends ConsumerWidget {
  const OwnContributorBento({
    super.key,
    required this.userId,
    required this.profileId,
    required this.sportsCount,
    this.selected,
    this.onSports,
    this.now,
  });

  final String userId;
  final String profileId;

  /// The owner's sport profiles; null while they load (a dash, never `0`).
  final int? sportsCount;

  /// The chosen sport, or null for All sports.
  final Sport? selected;

  /// Lists the sport profiles; null leaves that box inert.
  final VoidCallback? onSports;

  /// The clock the figures are cut at; tests pin it.
  final DateTime? now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ContributorProfileArgs args = (userId: userId, profileId: profileId);
    final AsyncValue<ContributorProfileData> async = ref.watch(
      contributorProfileProvider(args),
    );
    final ContributorProfileData? data = async.valueOrNull;
    final Sport? sport = selected;
    final ContributorScope? scope = data?.scope(sportId: sport?.id, now: now);
    // Either events source missing makes the hero's sum wrong, so a partial
    // read is a retry, not a smaller number.
    final bool failed =
        (async.hasError && !async.isLoading) ||
        (data != null && (data.games.isFailed || data.meetups.isFailed));
    final bool isNew =
        !failed && sport == null && scope != null && scope.hasNoHistory;
    final ShowUpRate? rate = ref.watch(showUpRateProvider(userId)).valueOrNull;
    return ReloadWhenBack(
      error: async.isLoading ? null : async.error ?? data?.readError,
      onReload: () => ref.invalidate(contributorProfileProvider(args)),
      child: ContributorBento(
        scope: scope,
        failed: failed,
        selected: sport,
        sportsCount: sportsCount,
        showUpRate: rate?.rate,
        isNew: isNew,
        onRetry: () => ref.invalidate(contributorProfileProvider(args)),
        onOpenHero: () => context.push(RoutePaths.gamesHistory),
        onPlayed: () => _history(context, 'played'),
        onOrganised: () => _history(context, 'organised'),
        onMinutes: () => _history(context, 'played'),
        onSports: onSports,
        onShowUpRate: () => showShowUpRateExplained(context, rate: rate),
      ),
    );
  }

  static void _history(BuildContext context, String filter) =>
      context.push('${RoutePaths.gamesHistory}?filter=$filter');
}
