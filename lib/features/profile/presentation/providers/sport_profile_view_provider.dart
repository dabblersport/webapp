import 'package:dabbler/core/errors/error_text.dart';
import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/core/data/supabase_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dabbler/data/models/profile/organiser_profile.dart';
import 'package:dabbler/data/models/social/post.dart';
import 'package:dabbler/data/models/sport_profiles/sport_profile.dart'
    as advanced_profile;
import 'package:dabbler/data/models/sport_profiles/sport_profile_badge.dart'
    as advanced_badge;
import 'package:dabbler/data/models/sport_profiles/sport_profile_event.dart';
import 'package:dabbler/data/models/sport_profiles/sport_profile_tier.dart'
    as advanced_tier;
import 'package:dabbler/features/post_activity/data/post_activity_repository.dart';
import 'package:dabbler/features/profile/data/repositories/sport_tracker_repository.dart';
import 'package:dabbler/features/profile/domain/models/sport_tracker.dart';
import 'package:dabbler/features/profile/presentation/models/sport_profile_route_args.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/social/providers/post_providers.dart';

enum SportActivitySource { authored, commented, reacted }

class SportActivityItem {
  const SportActivityItem({required this.post, required this.sources});

  final Post post;
  final Set<SportActivitySource> sources;
}

/// Fast-path data needed to paint the header and the points card.
class SportProfileCoreData {
  const SportProfileCoreData({
    this.playerProfile,
    this.playerTier,
    this.tierNumber,
    this.organiserProfile,
  });

  final advanced_profile.SportProfile? playerProfile;
  final advanced_tier.SportProfileTier? playerTier;

  /// Where [playerTier] stands among all tiers, 1 for the lowest.
  final int? tierNumber;
  final OrganiserProfile? organiserProfile;
}

/// Badges + recent events for the Achievements section.
class SportAchievementsData {
  const SportAchievementsData({
    required this.badges,
    required this.recentEvents,
  });

  final List<advanced_badge.SportProfileBadge> badges;
  final List<SportProfileEvent> recentEvents;
}

/// Core sport profile. Kept intentionally small so the top of the screen
/// paints without waiting for games, achievements or posts.
///
/// Every persona has a sport profile since the roles were unified (KAN-1083);
/// the organiser row is read as well for those who can organise.
final sportProfileCoreProvider = FutureProvider.autoDispose
    .family<SportProfileCoreData, SportProfileRouteArgs>((ref, args) async {
      final service = ref.watch(sportProfileServiceProvider);
      final supabase = ref.watch(supabaseProvider);

      Future<OrganiserProfile?> organiser() async {
        if (!args.isOrganiserPersona) return null;
        final row = await supabase
            .from(SupabaseConfig.organiserTable)
            .select()
            .eq('profile_id', args.profileId)
            .eq('sport', args.sportKey)
            .maybeSingle();
        return row == null
            ? null
            : OrganiserProfile.fromJson(Map<String, dynamic>.from(row as Map));
      }

      // Independent requests, started together. Each part that fails is left
      // out of the page rather than failing it.
      final organiserFuture = _orNull(organiser);
      final profile = await _orNull(
        () => service.getSportProfile(args.profileId, args.sportKey),
      );
      final (tier, number) = await (
        _orNull(() => service.getTierById(profile?.tierId)),
        _orNull(() => service.getTierNumber(profile?.tierId)),
      ).wait;

      return SportProfileCoreData(
        playerProfile: profile,
        playerTier: tier,
        tierNumber: number,
        organiserProfile: await organiserFuture,
      );
    });

Future<T?> _orNull<T>(Future<T?> Function() read) async {
  try {
    return await read();
  } catch (e) {
    // With no connection nothing is known; null would read as "none".
    if (isConnectionError(e)) rethrow;
    return null;
  }
}

bool _refused(Object e) => !isConnectionError(e);

final sportTrackerRepositoryProvider = Provider<SportTrackerRepository>(
  (ref) => SportTrackerRepository(
    ref.watch(supabaseClientProvider),
    ref.watch(postActivityRepositoryProvider),
  ),
);

/// The tracker's figures and recent matches.
final sportTrackerProvider = FutureProvider.autoDispose
    .family<SportTracker, SportProfileRouteArgs>((ref, args) async {
      final result = await ref
          .watch(sportTrackerRepositoryProvider)
          .load(userId: args.userId, sportId: args.sportId);
      return result.fold((failure) => throw failure, (tracker) => tracker);
    });

/// Badges + recent events, fetched in parallel after the core profile
/// resolves.
final sportAchievementsProvider = FutureProvider.autoDispose
    .family<SportAchievementsData, SportProfileRouteArgs>((ref, args) async {
      const empty = SportAchievementsData(
        badges: <advanced_badge.SportProfileBadge>[],
        recentEvents: <SportProfileEvent>[],
      );
      final core = await ref.watch(sportProfileCoreProvider(args).future);
      if (core.playerProfile == null) {
        return empty;
      }

      final sportProfileService = ref.watch(sportProfileServiceProvider);
      final results = await Future.wait([
        sportProfileService
            .getPlayerBadges(args.profileId, args.sportKey)
            .catchError(
              (Object _) => const <advanced_badge.SportProfileBadge>[],
              test: _refused,
            ),
        sportProfileService
            .getRecentSportProfileEvents(
              args.profileId,
              args.sportKey,
              limit: 5,
            )
            .catchError(
              (Object _) => const <SportProfileEvent>[],
              test: _refused,
            ),
      ]);

      return SportAchievementsData(
        badges: results[0] as List<advanced_badge.SportProfileBadge>,
        recentEvents: results[1] as List<SportProfileEvent>,
      );
    });

/// Sport-tagged social activity (authored/commented/reacted posts), fetched
/// in parallel and merged.
final sportActivityProvider = FutureProvider.autoDispose
    .family<List<SportActivityItem>, SportProfileRouteArgs>((ref, args) async {
      final postRepository = ref.watch(postRepositoryProvider);

      final results = await Future.wait([
        postRepository.getUserPostsBySport(
          profileId: args.profileId,
          sportId: args.sportId,
          limit: 20,
        ),
        postRepository.getCommentedPostsBySport(
          profileId: args.profileId,
          sportId: args.sportId,
          limit: 20,
        ),
        postRepository.getReactedPostsBySport(
          profileId: args.profileId,
          sportId: args.sportId,
          limit: 20,
        ),
      ]);

      List<Post> unwrap(int index) => results[index].fold(
        (f) => isConnectionError(f) ? throw f : const <Post>[],
        (posts) => posts,
      );

      final activityByPostId = <String, SportActivityItem>{};

      void addPosts(List<Post> posts, SportActivitySource source) {
        for (final post in posts) {
          final existing = activityByPostId[post.id];
          if (existing == null) {
            activityByPostId[post.id] = SportActivityItem(
              post: post,
              sources: {source},
            );
            continue;
          }
          activityByPostId[post.id] = SportActivityItem(
            post: existing.post,
            sources: {...existing.sources, source},
          );
        }
      }

      addPosts(unwrap(0), SportActivitySource.authored);
      addPosts(unwrap(1), SportActivitySource.commented);
      addPosts(unwrap(2), SportActivitySource.reacted);

      return activityByPostId.values.toList()..sort(
        (left, right) => right.post.createdAt.compareTo(left.post.createdAt),
      );
    });
