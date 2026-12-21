import 'package:flutter/foundation.dart';
import 'package:dabbler/core/cache/cache_providers.dart';
import 'package:dabbler/core/config/supabase_config.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/core/fp/result.dart';
import 'package:dabbler/core/utils/language_detector.dart';
import 'package:dabbler/data/models/social/comment.dart';
import 'package:dabbler/data/models/social/post.dart';
import 'package:dabbler/data/models/social/post_enums.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/data/models/social/vibe.dart';
import 'package:dabbler/data/repositories/post_repository.dart';
import 'package:dabbler/data/repositories/post_repository_impl.dart';
import 'package:dabbler/data/repositories/sports_repository.dart';
import 'package:dabbler/features/auth_onboarding/presentation/providers/selected_country_provider.dart';
import 'package:dabbler/data/repositories/vibes_repository.dart';
import 'package:dabbler/core/data/supabase_remote_data_source.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/core/services/analytics/analytics_service.dart';
import 'package:dabbler/features/social/providers/feed_notifier.dart';
import 'package:dabbler/services/post_service.dart';

// =============================================================================
// REPOSITORY PROVIDER
// =============================================================================

final postRepositoryProvider = Provider<PostRepository>((ref) {
  final svc = ref.watch(supabaseServiceProvider);
  // KAN-593: Following is per persona. Watching the active persona rebuilds
  // the repository on a switch, which rebuilds every feed built on it
  // (For you, Nearby, home) so they reload filtered by the new persona.
  final persona = ref.watch(activePersonaProvider)?.name;
  return PostRepositoryImpl(svc, activePersonaType: persona);
});

/// Service layer with validation (rate limit, duplicate check, enum mapping).
final postServiceProvider = Provider<PostService>((ref) {
  final repo = ref.watch(postRepositoryProvider);
  final svc = ref.watch(supabaseServiceProvider);
  return PostService(repo, svc.client);
});

// =============================================================================
// FEED PROVIDERS
// =============================================================================

/// Home feed — public + followed users, RLS filtered.
final homeFeedProvider = FutureProvider.autoDispose.family<List<Post>, int>((
  ref,
  page,
) async {
  const pageSize = 20;
  final repo = ref.watch(postRepositoryProvider);
  final result = await repo.getHomeFeed(
    limit: pageSize,
    offset: page * pageSize,
  );
  return result.fold((err) => throw Exception(err.message), (posts) => posts);
});

/// Circle feed — posts shared to a specific circle.
final circlePostsFeedProvider = FutureProvider.autoDispose
    .family<List<Post>, ({String circleId, int page})>((ref, params) async {
      const pageSize = 20;
      final repo = ref.watch(postRepositoryProvider);
      final result = await repo.getCircleFeed(
        circleId: params.circleId,
        limit: pageSize,
        offset: params.page * pageSize,
      );
      return result.fold(
        (err) => throw Exception(err.message),
        (posts) => posts,
      );
    });

/// Squad feed — posts scoped to a squad.
final squadFeedProvider = FutureProvider.autoDispose
    .family<List<Post>, ({String squadId, int page})>((ref, params) async {
      const pageSize = 20;
      final repo = ref.watch(postRepositoryProvider);
      final result = await repo.getSquadFeed(
        squadId: params.squadId,
        limit: pageSize,
        offset: params.page * pageSize,
      );
      return result.fold(
        (err) => throw Exception(err.message),
        (posts) => posts,
      );
    });

/// Posts by a specific user profile.
final userPostsProvider = FutureProvider.autoDispose
    .family<List<Post>, ({String profileId, int page})>((ref, params) async {
      const pageSize = 20;
      final repo = ref.watch(postRepositoryProvider);
      final result = await repo.getUserPosts(
        profileId: params.profileId,
        limit: pageSize,
        offset: params.page * pageSize,
      );
      return result.fold(
        (err) => throw Exception(err.message),
        (posts) => posts,
      );
    });

/// Posts that a specific user profile has liked.
final userLikedPostsProvider = FutureProvider.autoDispose
    .family<List<Post>, ({String profileId, int page})>((ref, params) async {
      const pageSize = 20;
      final repo = ref.watch(postRepositoryProvider);
      final result = await repo.getUserLikedPosts(
        profileId: params.profileId,
        limit: pageSize,
        offset: params.page * pageSize,
      );
      return result.fold(
        (err) => throw Exception(err.message),
        (posts) => posts,
      );
    });

/// Posts that a specific user profile has commented on (replies).
final userCommentedPostsProvider = FutureProvider.autoDispose
    .family<List<Post>, ({String profileId, int page})>((ref, params) async {
      const pageSize = 20;
      final repo = ref.watch(postRepositoryProvider);
      final result = await repo.getUserCommentedPosts(
        profileId: params.profileId,
        limit: pageSize,
        offset: params.page * pageSize,
      );
      return result.fold(
        (err) => throw Exception(err.message),
        (posts) => posts,
      );
    });

/// Posts that a specific user profile has reposted.
final userRepostedPostsProvider = FutureProvider.autoDispose
    .family<List<Post>, ({String profileId, int page})>((ref, params) async {
      const pageSize = 20;
      final repo = ref.watch(postRepositoryProvider);
      final result = await repo.getUserReposts(
        profileId: params.profileId,
        limit: pageSize,
        offset: params.page * pageSize,
      );
      return result.fold(
        (err) => throw Exception(err.message),
        (posts) => posts,
      );
    });

/// Single post by ID.
final postDetailProvider = FutureProvider.autoDispose.family<Post, String>((
  ref,
  postId,
) async {
  final repo = ref.watch(postRepositoryProvider);
  // KAN-605: an opened post is cached per account; reopening shows it at once
  // and refreshes in the background (offline, the cached copy opens).
  return swrFetch<Post>(
    ref,
    key: 'post_detail.$postId',
    fetch: () async {
      final result = await repo.getPost(postId);
      return result.fold((err) => throw Exception(err.message), (post) => post);
    },
    encode: (post) => post.toJson(),
    decode: (json) => Post.fromJson(Map<String, dynamic>.from(json! as Map)),
  );
});

// =============================================================================
// INTERACTION PROVIDERS
// =============================================================================

/// Whether the current user has liked a post.
final hasLikedProvider = FutureProvider.autoDispose.family<bool, String>((
  ref,
  postId,
) async {
  final repo = ref.watch(postRepositoryProvider);
  final result = await repo.hasLiked(postId);
  return result.fold((err) => false, (liked) => liked);
});

/// Comments for a post.
final postCommentsProvider = FutureProvider.autoDispose
    .family<List<PostComment>, String>((ref, postId) async {
      final repo = ref.watch(postRepositoryProvider);
      final result = await repo.getComments(postId: postId);
      return result.fold(
        (err) => throw Exception(err.message),
        (comments) => comments,
      );
    });

/// Thread comment preview for a post (Twitter/X style).
/// Priority: 1) current user's own reply, 2) reply from someone we follow.
/// Returns null if neither exists — no random comments shown.
final latestCommentProvider = FutureProvider.autoDispose
    .family<PostComment?, String>((ref, postId) async {
      final db = Supabase.instance.client;
      final currentUserId = db.auth.currentUser?.id;
      if (currentUserId == null) return null;

      // Helper: enrich a raw DB row with joined profile data → PostComment
      PostComment enrich(Map<String, dynamic> raw) {
        final row = Map<String, dynamic>.from(raw);
        final profile = row.remove('profiles');
        if (profile is Map) {
          if (profile['display_name'] != null) {
            row['author_display_name'] = profile['display_name'];
          }
          if (profile['avatar_url'] != null) {
            row['author_avatar_url'] = profile['avatar_url'];
          }
        }
        return PostComment.fromJson(row);
      }

      const selectWithProfile =
          '*, profiles!post_comments_author_profile_id_fkey(display_name, avatar_url)';

      // ── 1. Own reply ──────────────────────────────────────────────────
      final ownRows = await db
          .from(SupabaseConfig.commentsTable)
          .select(selectWithProfile)
          .eq('parent_activity_id', postId)
          .eq('author_user_id', currentUserId)
          .eq('is_deleted', false)
          .eq('is_hidden_admin', false)
          .order('created_at', ascending: false)
          .limit(1);

      if (ownRows.isNotEmpty) return enrich(ownRows.first);

      // ── 2. Reply from someone we follow ───────────────────────────────
      // Get profile IDs the current user follows.
      final myProfileId = await ref.watch(myProfileIdProvider.future);
      if (myProfileId == null) return null;

      final followRows = await db
          .from(SupabaseConfig.profileFollowsTable)
          .select('following_profile_id')
          .eq('follower_profile_id', myProfileId);

      final followedProfileIds = (followRows as List)
          .map((r) => r['following_profile_id'] as String)
          .toList();

      if (followedProfileIds.isEmpty) return null;

      final followedCommentRows = await db
          .from(SupabaseConfig.commentsTable)
          .select(selectWithProfile)
          .eq('parent_activity_id', postId)
          .eq('is_deleted', false)
          .eq('is_hidden_admin', false)
          .inFilter('author_profile_id', followedProfileIds)
          .order('created_at', ascending: false)
          .limit(1);

      if (followedCommentRows.isNotEmpty) {
        return enrich(followedCommentRows.first);
      }

      return null;
    });

/// Whether the current user has reposted a post.
final hasRepostedProvider = FutureProvider.autoDispose.family<bool, String>((
  ref,
  postId,
) async {
  final repo = ref.watch(postRepositoryProvider);
  final result = await repo.hasReposted(postId);
  return result.fold((err) => false, (v) => v);
});

/// Set of vibe IDs the current user has reacted with on a post.
final myReactionsProvider = FutureProvider.autoDispose
    .family<Set<String>, String>((ref, postId) async {
      final repo = ref.watch(postRepositoryProvider);
      final result = await repo.getMyReactions(postId);
      return result.fold((err) => <String>{}, (vibes) => vibes);
    });

// =============================================================================
// VIBES — typed provider backed by VibesRepository
// =============================================================================

final vibesRepositoryProvider = Provider<VibesRepository>((ref) {
  final svc = ref.watch(supabaseServiceProvider);
  return VibesRepository(svc);
});

/// All active vibes from DB, typed as [List<Vibe>].
final vibesProvider = FutureProvider.autoDispose<List<Vibe>>((ref) async {
  final repo = ref.watch(vibesRepositoryProvider);
  final result = await repo.getActiveVibes();
  return result.fold((err) => throw Exception(err.message), (vibes) => vibes);
});

/// Legacy: raw map list for backward compatibility with old pickers.
final vibesListProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
      final repo = ref.watch(postRepositoryProvider);
      final result = await repo.listVibes();
      return result.fold(
        (err) => throw Exception(err.message),
        (vibes) => vibes,
      );
    });

// =============================================================================
// SPORTS — typed provider backed by SportsRepository
// =============================================================================

final sportsRepositoryProvider = Provider<SportsRepository>((ref) {
  final svc = ref.watch(supabaseServiceProvider);
  return SportsRepository(svc);
});

/// All active sports from DB, typed as [List<Sport>].
final sportsProvider = FutureProvider.autoDispose<List<Sport>>((ref) async {
  final repo = ref.watch(sportsRepositoryProvider);
  final result = await repo.getActiveSports();
  return result.fold((err) => throw Exception(err.message), (sports) => sports);
});

/// Active sports filtered by the user's selected country code.
/// Resolves country name → ISO code via ref_countries, then filters sports
/// by popularity_countries. All active sports are returned when the country
/// is unknown, is GLOBAL, or matches no active sport.
final sportsForSelectedCountryProvider =
    FutureProvider.autoDispose<List<Sport>>((ref) async {
      final repo = ref.watch(sportsRepositoryProvider);

      // Resolve country name to ISO code
      String? countryCode;
      try {
        final countryName = ref.watch(selectedCountryProvider).valueOrNull;
        if (countryName != null && countryName.isNotEmpty) {
          final rows = await Supabase.instance.client
              .from(SupabaseConfig.refCountriesTable)
              .select('code')
              .eq('name_en', countryName)
              .eq('coverage', true)
              .limit(1);
          if (rows.isNotEmpty) {
            countryCode = rows.first['code'] as String?;
          }
        }
      } catch (_) {
        // If lookup fails, fall through with null countryCode → all sports
      }

      final result = await repo.getActiveSportsForCountry(countryCode);
      return result.fold(
        (err) => throw Exception(err.message),
        (sports) => sports,
      );
    });

/// Active sports filtered by the authenticated user's stored country (ISO code).
/// Falls back to all active sports when country is unset or unmatched.
/// Active sports filtered by the authenticated user's stored country (ISO code),
/// sorted so the user's primary sport appears first.
/// Falls back to all active sports when country is unset or unmatched.
final activeSportsByProfileCountryProvider =
    FutureProvider.autoDispose<List<Sport>>((ref) async {
      final repo = ref.watch(sportsRepositoryProvider);
      final profile = ref.watch(profileControllerProvider).profile;
      final countryCode = profile?.country; // already an ISO code (e.g. "AE")
      final primarySportId = profile?.primarySport;

      final result = await repo.getActiveSportsForCountry(countryCode);
      final sports = result.fold(
        (err) => throw Exception(err.message),
        (s) => s,
      );

      if (primarySportId == null) return sports;

      final primary = sports.where((s) => s.id == primarySportId).toList();
      final rest = sports.where((s) => s.id != primarySportId).toList();
      return [...primary, ...rest];
    });

/// Challenge-eligible sports filtered by the user's country, primary sport first.
/// Used by the game composer sport picker.
final activeChallengeSportsByProfileCountryProvider =
    FutureProvider.autoDispose<List<Sport>>((ref) async {
      final repo = ref.watch(sportsRepositoryProvider);
      final profile = ref.watch(profileControllerProvider).profile;
      final countryCode = profile?.country;
      final primarySportId = profile?.primarySport;

      final result = await repo.getActiveChallengeSportsForCountry(countryCode);
      final sports = result.fold(
        (err) => throw Exception(err.message),
        (s) => s,
      );

      if (primarySportId == null) return sports;
      final primary = sports.where((s) => s.id == primarySportId).toList();
      final rest = sports.where((s) => s.id != primarySportId).toList();
      return [...primary, ...rest];
    });

/// Legacy: raw map list for backward compatibility with old pickers.
final sportsListProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
      final svc = ref.watch(supabaseServiceProvider);
      final rows = await svc.client
          .from(SupabaseConfig.sportsTable)
          .select('id, name_en, sport_key, emoji, category')
          .eq('is_active', true)
          .order('name_en');
      return rows.cast<Map<String, dynamic>>();
    });

// =============================================================================
// POST CREATION — selection state + controller
// =============================================================================

/// Currently selected vibe ID for post creation.
final selectedVibeProvider = StateProvider.autoDispose<String?>((ref) => null);

/// Currently selected sport ID for post creation.
final selectedSportProvider = StateProvider.autoDispose<String?>((ref) => null);

/// Controller for post creation.
///
/// Validates that at least one of body, vibe, or sport is provided,
/// then calls [PostRepository.insertPost] with `vibe_id` and `sport_id`.
final postControllerProvider =
    StateNotifierProvider.autoDispose<PostController, AsyncValue<void>>((ref) {
      return PostController(ref);
    });

class PostController extends StateNotifier<AsyncValue<void>> {
  PostController(this._ref) : super(const AsyncData(null));
  final Ref _ref;

  /// Create a post.
  ///
  /// At least one of [body], [vibeId], or [sportId] must be non-null.
  /// Defaults: kind=moment, post_type=moment, origin_type=manual.
  Future<Result<Post, Failure>> createPost({
    String? body,
    String? vibeId,
    String? sportId,
    String visibility = 'public',
    PostType postType = PostType.moment,
    String? circleId,
    String? locationTagId,
    String? locationName,
    double? geoLat,
    double? geoLng,
    String? venueId,
    String? gameId,
  }) async {
    final hasBody = body != null && body.trim().isNotEmpty;

    if (!hasBody && vibeId == null && sportId == null) {
      return const Err(
        Failure(
          category: FailureCode.validation,
          message: 'Add some text, a vibe, or a sport to post.',
        ),
      );
    }

    if (hasBody && !hasNonHashtagWord(body)) {
      return const Err(
        Failure(
          category: FailureCode.validation,
          message: 'Add at least one non-hashtag word to your post body.',
        ),
      );
    }

    state = const AsyncLoading();

    final repo = _ref.read(postRepositoryProvider);
    final activePersonaType = _ref.read(activeProfileTypeProvider);
    final result = await repo.insertPost(
      body: hasBody ? body.trim() : null,
      vibeId: vibeId,
      sportId: sportId,
      visibility: visibility,
      postType: postType.dbValue,
      personaType: activePersonaType,
      circleId: circleId,
      locationTagId: locationTagId,
      locationName: locationName,
      geoLat: geoLat,
      geoLng: geoLng,
      venueId: venueId,
      gameId: gameId,
    );

    state = const AsyncData(null);

    if (result.isSuccess) {
      _ref.invalidate(homeFeedProvider);
      AnalyticsService.trackEvent('post_created', {
        'post_type': postType.dbValue,
        'visibility': visibility,
        'has_body': hasBody,
        'sport_id': sportId,
        'game_id': gameId,
      });
    }

    return result;
  }
}

// =============================================================================
// ACTION NOTIFIER — imperative mutations (like, comment, create, delete)
// =============================================================================

/// Controller for post mutations. Callers can use
/// `ref.read(postActionsProvider.notifier).likePost(id)` etc.
final postActionsProvider =
    StateNotifierProvider<PostActionsNotifier, AsyncValue<void>>((ref) {
      return PostActionsNotifier(ref);
    });

class PostActionsNotifier extends StateNotifier<AsyncValue<void>> {
  PostActionsNotifier(this._ref) : super(const AsyncData(null));
  final Ref _ref;

  PostRepository get _repo => _ref.read(postRepositoryProvider);
  PostService get _service => _ref.read(postServiceProvider);

  /// Create a post through the service layer (validation + RPC).
  ///
  /// System decides [kind], [postType], [originType].
  /// User chooses [visibility], [body], vibes, scope, tags, mentions.
  Future<Result<Post, dynamic>> createPost({
    required PostKind kind,
    required PostVisibility visibility,
    PostType? postType,
    OriginType originType = OriginType.manual,
    String? body,
    String? sport,
    List<dynamic>? media,
    List<String>? tags,
    String? gameId,
    String? locationTagId,
    String? primaryVibeId,
    List<String>? vibeIds,
    List<String>? circleIds,
    List<String>? squadIds,
    List<String>? mentionProfileIds,
  }) async {
    state = const AsyncLoading();
    final result = await _service.createPost(
      kind: kind,
      visibility: visibility,
      postType: postType,
      originType: originType,
      body: body,
      sport: sport,
      media: media,
      tags: tags,
      gameId: gameId,
      locationTagId: locationTagId,
      primaryVibeId: primaryVibeId,
      vibeIds: vibeIds,
      circleIds: circleIds,
      squadIds: squadIds,
      mentionProfileIds: mentionProfileIds,
    );
    state = const AsyncData(null);
    // Invalidate feeds so they refetch.
    _ref.invalidate(homeFeedProvider);
    return result;
  }

  /// Returns true if the DB write succeeded, false on any error.
  Future<bool> likePost(String postId) async {
    final result = await _repo.likePost(postId);
    result.fold(
      (err) => debugPrint('[PostActions] likePost FAILED: ${err.message}'),
      (_) => null,
    );
    _ref.invalidate(hasLikedProvider(postId));
    _ref.invalidate(postDetailProvider(postId));
    if (result.isSuccess) {
      await _ref
          .read(feedNotifierProvider.notifier)
          .broadcastPostUpdate(postId);
    }
    return result.isSuccess;
  }

  /// Returns true if the DB write succeeded, false on any error.
  Future<bool> unlikePost(String postId) async {
    final result = await _repo.unlikePost(postId);
    result.fold(
      (err) => debugPrint('[PostActions] unlikePost FAILED: ${err.message}'),
      (_) => null,
    );
    _ref.invalidate(hasLikedProvider(postId));
    _ref.invalidate(postDetailProvider(postId));
    if (result.isSuccess) {
      await _ref
          .read(feedNotifierProvider.notifier)
          .broadcastPostUpdate(postId);
    }
    return result.isSuccess;
  }

  Future<void> deletePost(String postId) async {
    final result = await _repo.deletePost(postId);
    if (result.isSuccess) {
      _ref.read(feedNotifierProvider.notifier).removePost(postId);
      _ref.invalidate(userPostsProvider);
    }
    _ref.invalidate(homeFeedProvider);
  }

  Future<Result<PostComment, dynamic>> addComment({
    required String postId,
    required String body,
    String? parentCommentId,
    String? imageUrl,
    String? gifUrl,
    String? locationName,
    double? locationLat,
    double? locationLng,
  }) async {
    final result = await _repo.addComment(
      postId: postId,
      body: body,
      parentCommentId: parentCommentId,
      imageUrl: imageUrl,
      gifUrl: gifUrl,
      locationName: locationName,
      locationLat: locationLat,
      locationLng: locationLng,
    );
    _ref.invalidate(postCommentsProvider(postId));
    _ref.invalidate(postDetailProvider(postId));
    await _ref.read(feedNotifierProvider.notifier).broadcastPostUpdate(postId);
    return result;
  }

  Future<void> deleteComment({
    required String commentId,
    required String postId,
  }) async {
    await _repo.deleteComment(commentId);
    _ref.invalidate(postCommentsProvider(postId));
    _ref.invalidate(postDetailProvider(postId));
    await _ref.read(feedNotifierProvider.notifier).broadcastPostUpdate(postId);
  }

  Future<void> repostPost(String postId, {String? commentary}) async {
    await _repo.repostPost(postId, commentary: commentary);
    _ref.invalidate(hasRepostedProvider(postId));
    _ref.invalidate(postDetailProvider(postId));
    _ref.invalidate(homeFeedProvider);
  }

  Future<void> undoRepost(String postId) async {
    await _repo.undoRepost(postId);
    _ref.invalidate(hasRepostedProvider(postId));
    _ref.invalidate(postDetailProvider(postId));
    _ref.invalidate(homeFeedProvider);
  }

  /// Record that the current user viewed a post. Fire-and-forget.
  Future<void> recordView(String postId) async {
    await _repo.recordView(postId);
  }

  /// Add a reaction (vibe) to a post.
  /// Returns whether the server accepted it (KAN-963: the card rolls its
  /// optimistic chip back on false).
  Future<bool> reactToPost(String postId, String vibeId) async {
    final result = await _repo.reactToPost(postId, vibeId);
    _ref.invalidate(myReactionsProvider(postId));
    _ref.invalidate(postDetailProvider(postId));
    _ref.invalidate(homeFeedProvider);
    await _ref.read(feedNotifierProvider.notifier).broadcastPostUpdate(postId);
    return result.isSuccess;
  }

  /// Remove a specific reaction (vibe) from a post.
  /// Returns whether the server accepted it (KAN-963: the card rolls its
  /// optimistic chip back on false).
  Future<bool> removeReaction(String postId, String vibeId) async {
    final result = await _repo.removeReaction(postId, vibeId);
    _ref.invalidate(myReactionsProvider(postId));
    _ref.invalidate(postDetailProvider(postId));
    _ref.invalidate(homeFeedProvider);
    await _ref.read(feedNotifierProvider.notifier).broadcastPostUpdate(postId);
    return result.isSuccess;
  }
}
