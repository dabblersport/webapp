import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';

import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/core/services/connectivity_service.dart';
import 'package:dabbler/core/services/gps_service.dart';
import 'package:dabbler/data/repositories/area_repository_v2.dart';
import 'package:dabbler/core/fp/result.dart';
import 'package:dabbler/core/utils/create_request_id.dart';
import 'package:dabbler/core/utils/language_detector.dart';
import 'package:dabbler/data/models/social/post.dart';
import 'package:dabbler/data/models/social/post_create_request.dart';
import 'package:dabbler/data/models/social/post_enums.dart';
import 'package:dabbler/data/repositories/post_repository.dart';
import 'package:dabbler/features/games/providers/games_providers.dart'
    show userUpcomingGamesProvider;
import 'package:dabbler/features/social/providers/feed_notifier.dart';
import 'package:dabbler/features/social/providers/post_providers.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/location/providers/active_location_provider.dart';
import 'package:dabbler/features/social/domain/posted_from.dart';
import 'package:dabbler/core/utils/instant.dart';

// =============================================================================
// COMPOSER STATE
// =============================================================================

/// Holds all composer field values. Managed by [PostComposerNotifier].
/// KAN-639: the composer error for a post the server refused. The screen
/// shows its own localized words for it, never the database's text.
const String kPostFailed = 'post-failed';

/// The composer errors for a dropped connection, a rate limit and a failed
/// media upload. Codes, not text: the screen picks the words.
const String kPostNoConnection = 'post-no-connection';
const String kPostRateLimited = 'post-rate-limited';
const String kPostUploadFailed = 'post-upload-failed';

/// KAN-639: the error the composer keeps for a failed post. It is always a
/// code: a failure's own message may be raw exception or database text.
String composerFailureText(Failure f) {
  switch (f.category) {
    case FailureCode.network:
    case FailureCode.noInternet:
    case FailureCode.timeout:
      return kPostNoConnection;
    case FailureCode.rateLimited:
      return kPostRateLimited;
    default:
      return kPostFailed;
  }
}

/// KAN-639: origin of a post made in the composer. `posts_content_model_check`
/// allows `venue` and `game` origins only for allocated (system) posts, so a
/// post a person writes stays `manual` even with a venue or game attached;
/// the link lives in `venue_id` and `game_id`.
({OriginType type, String? id}) resolveComposerOrigin({
  required OriginType originType,
  String? originId,
}) => (type: originType, id: originId);

class PostComposerState {
  const PostComposerState({
    this.visibility = PostVisibility.public,
    this.postType = PostType.dab,
    this.body = '',
    this.vibeId,
    this.vibeName,
    this.vibeEmoji,
    this.sportId,
    this.sportName,
    this.sportEmoji,
    this.venueId,
    this.venueName,
    this.locationName,
    this.locationTagId,
    this.areaId,
    this.geoLat,
    this.geoLng,
    this.media = const [],
    this.allowReposts = true,
    this.expiresAt,
    this.circleId,
    this.squadId,
    this.gameId,
    this.gameName,
    this.tags = const [],
    this.contentClass = 'social',
    this.originType = OriginType.manual,
    this.originId,
    this.personaTypeSnapshot,
    this.isPinned = false,
    this.isSubmitting = false,
    this.error,
  });

  final PostVisibility visibility;
  final PostType postType;
  final String body;

  // Vibe selection
  final String? vibeId;
  final String? vibeName;
  final String? vibeEmoji;

  // Sport selection
  final String? sportId;
  final String? sportName;
  final String? sportEmoji;

  // Location
  final String? venueId;
  final String? venueName;
  final String? locationName;
  final String? locationTagId;

  /// KAN-492: the area the chosen place belongs to (the venue's area, or the
  /// area resolved for "Use current location"). Null when no place is
  /// chosen or the place's area is unknown; never a default area.
  final String? areaId;
  final double? geoLat;
  final double? geoLng;

  // Media
  final List<dynamic> media;

  // Toggles
  final bool allowReposts;
  final DateTime? expiresAt;
  final bool isPinned;

  // Scope (for circle/squad visibility)
  final String? circleId;
  final String? squadId;

  // Game linkage
  final String? gameId;
  final String? gameName;

  // Tags (manual + auto-extracted are merged on submit)
  final List<String> tags;

  // Content classification
  final String contentClass;
  final OriginType originType;
  final String? originId;

  // Persona snapshot
  final String? personaTypeSnapshot;

  // UI state
  final bool isSubmitting;
  final String? error;

  bool get hasBody => body.trim().isNotEmpty;
  bool get hasVibe => vibeId != null;
  bool get hasSport => sportId != null;

  /// True when a Mapbox place (no DB venue) is attached.
  bool get hasLocation =>
      venueId == null && (locationName != null || geoLat != null);

  /// True when a DB venue is linked.
  bool get hasVenue => venueId != null;
  bool get hasMedia => media.isNotEmpty;
  bool get hasGame => gameId != null;
  bool get hasTags => tags.isNotEmpty;

  /// True when the post has enough content to submit.
  bool get canSubmit => hasBody || hasVibe || hasSport || hasMedia;

  /// True when [other] has the same form content. [isSubmitting] and [error]
  /// are not form content. Lists compare by identity: every edit that changes
  /// one builds a new list.
  bool sameFormAs(PostComposerState other) =>
      visibility == other.visibility &&
      postType == other.postType &&
      body == other.body &&
      vibeId == other.vibeId &&
      vibeName == other.vibeName &&
      vibeEmoji == other.vibeEmoji &&
      sportId == other.sportId &&
      sportName == other.sportName &&
      sportEmoji == other.sportEmoji &&
      venueId == other.venueId &&
      venueName == other.venueName &&
      locationName == other.locationName &&
      locationTagId == other.locationTagId &&
      areaId == other.areaId &&
      geoLat == other.geoLat &&
      geoLng == other.geoLng &&
      identical(media, other.media) &&
      allowReposts == other.allowReposts &&
      expiresAt == other.expiresAt &&
      circleId == other.circleId &&
      squadId == other.squadId &&
      gameId == other.gameId &&
      gameName == other.gameName &&
      identical(tags, other.tags) &&
      contentClass == other.contentClass &&
      originType == other.originType &&
      originId == other.originId &&
      personaTypeSnapshot == other.personaTypeSnapshot &&
      isPinned == other.isPinned;

  PostComposerState copyWith({
    PostVisibility? visibility,
    PostType? postType,
    String? body,
    String? vibeId,
    String? vibeName,
    String? vibeEmoji,
    String? sportId,
    String? sportName,
    String? sportEmoji,
    String? venueId,
    String? venueName,
    String? locationName,
    String? locationTagId,
    String? areaId,
    double? geoLat,
    double? geoLng,
    List<dynamic>? media,
    bool? allowReposts,
    DateTime? expiresAt,
    String? circleId,
    String? squadId,
    String? gameId,
    String? gameName,
    List<String>? tags,
    String? contentClass,
    OriginType? originType,
    String? originId,
    String? personaTypeSnapshot,
    bool? isPinned,
    bool? isSubmitting,
    String? error,
  }) {
    return PostComposerState(
      visibility: visibility ?? this.visibility,
      postType: postType ?? this.postType,
      body: body ?? this.body,
      vibeId: vibeId ?? this.vibeId,
      vibeName: vibeName ?? this.vibeName,
      vibeEmoji: vibeEmoji ?? this.vibeEmoji,
      sportId: sportId ?? this.sportId,
      sportName: sportName ?? this.sportName,
      sportEmoji: sportEmoji ?? this.sportEmoji,
      venueId: venueId ?? this.venueId,
      venueName: venueName ?? this.venueName,
      locationName: locationName ?? this.locationName,
      locationTagId: locationTagId ?? this.locationTagId,
      areaId: areaId ?? this.areaId,
      geoLat: geoLat ?? this.geoLat,
      geoLng: geoLng ?? this.geoLng,
      media: media ?? this.media,
      allowReposts: allowReposts ?? this.allowReposts,
      expiresAt: expiresAt ?? this.expiresAt,
      circleId: circleId ?? this.circleId,
      squadId: squadId ?? this.squadId,
      gameId: gameId ?? this.gameId,
      gameName: gameName ?? this.gameName,
      tags: tags ?? this.tags,
      contentClass: contentClass ?? this.contentClass,
      originType: originType ?? this.originType,
      originId: originId ?? this.originId,
      personaTypeSnapshot: personaTypeSnapshot ?? this.personaTypeSnapshot,
      isPinned: isPinned ?? this.isPinned,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      error: error,
    );
  }
}

/// What [PostComposerNotifier.useCurrentLocation] did: tagged a resolved
/// [area], tagged bare [coordinates], or changed nothing because the location
/// was [unavailable] (denied, services off, timed out or failed).
enum ComposerLocateOutcome { area, coordinates, unavailable }

// =============================================================================
// COMPOSER NOTIFIER
// =============================================================================

class PostComposerNotifier extends StateNotifier<PostComposerState> {
  PostComposerNotifier(this._ref) : super(const PostComposerState());
  final Ref _ref;

  final CreateRequestId _requestId = CreateRequestId();

  /// KAN-618: the client request id of the current create attempt; null until
  /// the first Create tap. Sent to the create call (KAN-612).
  String? get requestId => _requestId.current;

  /// Editing the form ends the attempt, so the next Create gets a new id.
  /// Changes to [PostComposerState.isSubmitting] and [PostComposerState.error]
  /// alone are not edits.
  @override
  set state(PostComposerState value) {
    if (!state.sameFormAs(value)) _requestId.clear();
    super.state = value;
  }

  /// The composer was discarded: the attempt ends with it.
  void discard() => _requestId.clear();

  @override
  void dispose() {
    _requestId.clear();
    super.dispose();
  }

  PostRepository get _repo => _ref.read(postRepositoryProvider);

  /// KAN-592: the city this post is posted from. The user's explicit choice
  /// wins; otherwise the device location's city. Null when neither exists
  /// (location denied, nothing chosen), which is when Post asks for a city.
  /// Independent of the place tag: tagging or removing a place never moves it.
  PostedFrom? resolvePostedFrom() =>
      _ref.read(composerPostedFromProvider) ??
      postedFromOfActive(_ref.read(activeLocationProvider).valueOrNull);

  void setPostedFrom(PostedFrom? value) =>
      _ref.read(composerPostedFromProvider.notifier).state = value;

  // ── Field Setters ───────────────────────────────────────────────────

  void setVisibility(PostVisibility v) => state = state.copyWith(visibility: v);

  void setBody(String body) => state = state.copyWith(body: body);

  void setVibe({required String id, String? label, String? emoji}) {
    state = state.copyWith(vibeId: id, vibeName: label, vibeEmoji: emoji);
  }

  void clearVibe() {
    // Rebuild without vibe fields — use copyWith-like manual construction
    // to null out the three vibe fields while preserving everything else.
    state = PostComposerState(
      visibility: state.visibility,
      postType: state.postType,
      body: state.body,
      sportId: state.sportId,
      sportName: state.sportName,
      sportEmoji: state.sportEmoji,
      venueId: state.venueId,
      venueName: state.venueName,
      locationName: state.locationName,
      locationTagId: state.locationTagId,
      areaId: state.areaId,
      geoLat: state.geoLat,
      geoLng: state.geoLng,
      media: state.media,
      allowReposts: state.allowReposts,
      expiresAt: state.expiresAt,
      circleId: state.circleId,
      squadId: state.squadId,
      gameId: state.gameId,
      gameName: state.gameName,
      tags: state.tags,
      contentClass: state.contentClass,
      originType: state.originType,
      originId: state.originId,
      personaTypeSnapshot: state.personaTypeSnapshot,
      isPinned: state.isPinned,
    );
  }

  void setSport({required String id, String? name, String? emoji}) {
    state = state.copyWith(sportId: id, sportName: name, sportEmoji: emoji);
  }

  void clearSport() {
    state = PostComposerState(
      visibility: state.visibility,
      postType: state.postType,
      body: state.body,
      vibeId: state.vibeId,
      vibeName: state.vibeName,
      vibeEmoji: state.vibeEmoji,
      venueId: state.venueId,
      venueName: state.venueName,
      locationName: state.locationName,
      locationTagId: state.locationTagId,
      areaId: state.areaId,
      geoLat: state.geoLat,
      geoLng: state.geoLng,
      media: state.media,
      allowReposts: state.allowReposts,
      expiresAt: state.expiresAt,
      circleId: state.circleId,
      squadId: state.squadId,
      gameId: state.gameId,
      gameName: state.gameName,
      tags: state.tags,
      contentClass: state.contentClass,
      originType: state.originType,
      originId: state.originId,
      personaTypeSnapshot: state.personaTypeSnapshot,
      isPinned: state.isPinned,
    );
  }

  void setVenue({
    required String id,
    required String name,
    double? lat,
    double? lng,
    String? areaId,
  }) {
    // KAN-492: rebuild the location fields so a previous place's area or tag
    // never survives a new venue pick.
    setRawLocation(name: name, lat: lat, lng: lng, areaId: areaId);
    state = state.copyWith(venueId: id, venueName: name);
  }

  /// Sets a place that is not a DB venue (typed, recent, current location).
  /// [areaId] and [locationTagId] are taken here, not by later setters,
  /// because this rebuilds the state and would drop them (KAN-492).
  void setRawLocation({
    required String name,
    double? lat,
    double? lng,
    String? areaId,
    String? locationTagId,
  }) {
    // Clear venue-specific fields but set location_name/geo.
    state = PostComposerState(
      visibility: state.visibility,
      postType: state.postType,
      body: state.body,
      vibeId: state.vibeId,
      vibeName: state.vibeName,
      vibeEmoji: state.vibeEmoji,
      sportId: state.sportId,
      sportName: state.sportName,
      sportEmoji: state.sportEmoji,
      locationName: name,
      locationTagId: locationTagId,
      areaId: areaId,
      geoLat: lat,
      geoLng: lng,
      media: state.media,
      allowReposts: state.allowReposts,
      expiresAt: state.expiresAt,
      circleId: state.circleId,
      squadId: state.squadId,
      gameId: state.gameId,
      gameName: state.gameName,
      tags: state.tags,
      contentClass: state.contentClass,
      originType: state.originType,
      originId: state.originId,
      personaTypeSnapshot: state.personaTypeSnapshot,
      isPinned: state.isPinned,
    );
  }

  void clearLocation() {
    state = PostComposerState(
      visibility: state.visibility,
      postType: state.postType,
      body: state.body,
      vibeId: state.vibeId,
      vibeName: state.vibeName,
      vibeEmoji: state.vibeEmoji,
      sportId: state.sportId,
      sportName: state.sportName,
      sportEmoji: state.sportEmoji,
      media: state.media,
      allowReposts: state.allowReposts,
      expiresAt: state.expiresAt,
      circleId: state.circleId,
      squadId: state.squadId,
      gameId: state.gameId,
      gameName: state.gameName,
      tags: state.tags,
      contentClass: state.contentClass,
      originType: state.originType,
      originId: state.originId,
      personaTypeSnapshot: state.personaTypeSnapshot,
      isPinned: state.isPinned,
    );
  }

  /// Clears only the DB venue link, preserving any Mapbox location.
  void clearVenue() {
    state = PostComposerState(
      visibility: state.visibility,
      postType: state.postType,
      body: state.body,
      vibeId: state.vibeId,
      vibeName: state.vibeName,
      vibeEmoji: state.vibeEmoji,
      sportId: state.sportId,
      sportName: state.sportName,
      sportEmoji: state.sportEmoji,
      media: state.media,
      allowReposts: state.allowReposts,
      expiresAt: state.expiresAt,
      circleId: state.circleId,
      squadId: state.squadId,
      gameId: state.gameId,
      gameName: state.gameName,
      tags: state.tags,
      contentClass: state.contentClass,
      originType: state.originType,
      originId: state.originId,
      personaTypeSnapshot: state.personaTypeSnapshot,
      isPinned: state.isPinned,
    );
  }

  void setMedia(List<dynamic> media) => state = state.copyWith(media: media);

  void toggleAllowReposts() =>
      state = state.copyWith(allowReposts: !state.allowReposts);

  void setExpiresAt(DateTime? dt) => state = state.copyWith(expiresAt: dt);

  void setCircleId(String? id) => state = state.copyWith(circleId: id);

  void setSquadId(String? id) => state = state.copyWith(squadId: id);

  // ── NEW Setters ─────────────────────────────────────────────────────

  void setGame({required String id, required String name}) {
    state = state.copyWith(gameId: id, gameName: name);
  }

  void clearGame() {
    state = PostComposerState(
      visibility: state.visibility,
      postType: state.postType,
      body: state.body,
      vibeId: state.vibeId,
      vibeName: state.vibeName,
      vibeEmoji: state.vibeEmoji,
      sportId: state.sportId,
      sportName: state.sportName,
      sportEmoji: state.sportEmoji,
      venueId: state.venueId,
      venueName: state.venueName,
      locationName: state.locationName,
      locationTagId: state.locationTagId,
      areaId: state.areaId,
      geoLat: state.geoLat,
      geoLng: state.geoLng,
      media: state.media,
      allowReposts: state.allowReposts,
      expiresAt: state.expiresAt,
      circleId: state.circleId,
      squadId: state.squadId,
      tags: state.tags,
      contentClass: state.contentClass,
      originType: state.originType,
      originId: state.originId,
      personaTypeSnapshot: state.personaTypeSnapshot,
      isPinned: state.isPinned,
    );
  }

  void addTag(String tag) {
    final cleaned = tag.trim().replaceAll('#', '').trim();
    if (cleaned.isEmpty) return;
    if (state.tags.contains(cleaned)) return;
    state = state.copyWith(tags: [...state.tags, cleaned]);
  }

  void removeTag(String tag) {
    state = state.copyWith(tags: state.tags.where((t) => t != tag).toList());
  }

  void setTags(List<String> tags) => state = state.copyWith(tags: tags);

  void setContentClass(String cc) => state = state.copyWith(contentClass: cc);

  void setOriginId(String? id) => state = state.copyWith(originId: id);

  void setPersonaTypeSnapshot(String? persona) =>
      state = state.copyWith(personaTypeSnapshot: persona);

  void setPostType(PostType t) => state = state.copyWith(postType: t);

  void togglePinned() => state = state.copyWith(isPinned: !state.isPinned);

  void setLocationTagId(String? id) =>
      state = state.copyWith(locationTagId: id);

  void addMediaUrl(String url) {
    if (url.trim().isEmpty) return;
    state = state.copyWith(media: [...state.media, url.trim()]);
  }

  void removeMediaAt(int index) {
    if (index < 0 || index >= state.media.length) return;
    final updated = List<dynamic>.from(state.media)..removeAt(index);
    state = state.copyWith(media: updated);
  }

  /// Upload a media file to the `post-media` storage bucket and add
  /// the resulting public URL to the media list.
  ///
  /// Sets [isSubmitting] while uploading and populates [error] on failure.
  Future<void> uploadMedia(XFile file) async {
    state = state.copyWith(isSubmitting: true, error: null);
    final result = await _repo.uploadPostMedia(file);
    result.fold(
      (f) {
        state = state.copyWith(
          isSubmitting: false,
          error: composerFailureText(f) == kPostNoConnection
              ? kPostNoConnection
              : kPostUploadFailed,
        );
      },
      (url) {
        state = state.copyWith(
          isSubmitting: false,
          media: [...state.media, url],
        );
      },
    );
  }
  // ── Submit ──────────────────────────────────────────────────────────

  /// Execute the full pre-insert pipeline and submit to Supabase.
  ///
  /// Steps:
  /// 1. Validate content
  /// 2. Detect language
  /// 3. Merge manual tags + auto-extracted hashtags
  /// 4. Generate link_token if needed
  /// 5. Auto-resolve origin_type + origin_id from linked entities
  /// 6. Capture persona_type_snapshot from active profile
  /// 7. Construct request
  /// 8. Insert via repository
  Future<Result<Post, Failure>> submit() async {
    final s = state;

    // KAN-618: a second tap while one is in flight is dropped, and the whole
    // attempt, retries included, shares one request id.
    if (s.isSubmitting) {
      return const Err(
        Failure(category: FailureCode.cancelled, message: 'Already posting.'),
      );
    }
    // KAN-612: creating offline is refused up front. Nothing is sent, no id
    // is made and the form stays exactly as typed.
    if (_ref.read(connectivityProvider) == ConnectionStatus.offline) {
      return const Err(
        Failure(
          category: FailureCode.noInternet,
          message: kCreateOfflineRefused,
        ),
      );
    }
    final requestId = _requestId.begin();

    // 1. Validate
    if (!s.canSubmit) {
      final err = const Failure(
        category: FailureCode.validation,
        message: 'Add some text, a vibe, a sport, or media to post.',
      );
      state = s.copyWith(error: err.message);
      return Err(err);
    }

    // Circle visibility requires a circle
    if (s.visibility == PostVisibility.circle && s.circleId == null) {
      final err = const Failure(
        category: FailureCode.validation,
        message: 'Select a circle to post to.',
      );
      state = s.copyWith(error: err.message);
      return Err(err);
    }

    // Squad visibility requires a squad
    if (s.visibility == PostVisibility.squad && s.squadId == null) {
      final err = const Failure(
        category: FailureCode.validation,
        message: 'Select a squad to post to.',
      );
      state = s.copyWith(error: err.message);
      return Err(err);
    }

    // KAN-592: every new post has a posting city. With none known the post
    // is NOT sent and the draft stays exactly as typed; the screen opens the
    // city sheet from this failure.
    final postedFrom = resolvePostedFrom();
    if (postedFrom == null) {
      return const Err(
        Failure(category: FailureCode.validation, message: kPostedFromRequired),
      );
    }

    state = s.copyWith(isSubmitting: true, error: null);

    // 2. Detect language
    final body = s.body.trim().isEmpty ? null : s.body.trim();
    if (body != null && !hasNonHashtagWord(body)) {
      final err = const Failure(
        category: FailureCode.validation,
        message: 'Add at least one non-hashtag word to your post body.',
      );
      state = s.copyWith(isSubmitting: false, error: err.message);
      return Err(err);
    }
    final lang = body != null ? detectLanguage(body) : null;

    // 3. Merge manual tags + auto-extracted hashtags (deduplicated)
    final autoTags = body != null ? extractHashtags(body) : <String>[];
    final mergedTags = {...s.tags, ...autoTags}.toList();

    // 4. Generate link_token if visibility == link
    String? linkToken;
    if (s.visibility == PostVisibility.link) {
      linkToken = const Uuid().v4();
    }

    // 5. origin_type + origin_id (KAN-639: see [resolveComposerOrigin])
    final origin = resolveComposerOrigin(
      originType: s.originType,
      originId: s.originId,
    );
    final resolvedOriginType = origin.type;
    final resolvedOriginId = origin.id;

    // 6. Capture persona_type_snapshot from active profile
    String? persona = s.personaTypeSnapshot;
    if (persona == null || persona.isEmpty) {
      try {
        persona = _ref.read(activeProfileTypeProvider);
      } catch (_) {}
    }

    // 6b. KAN-492: a venue whose area is not known client-side gets the area
    // its own coordinates resolve to. Without coordinates it stays unknown
    // (null), never a default or the viewer's active area.
    var areaId = s.areaId;
    if (areaId == null &&
        s.venueId != null &&
        s.geoLat != null &&
        s.geoLng != null) {
      try {
        final area = await _ref
            .read(areaRepositoryV2Provider)
            .resolveNearest(s.geoLat!, s.geoLng!);
        areaId = area?.id;
      } catch (_) {
        areaId = null;
      }
    }

    // 7. Construct request
    final request = PostCreateRequest(
      visibility: s.visibility,
      postType: s.postType,
      body: body,
      lang: lang,
      media: s.media.isNotEmpty ? s.media : null,
      tags: mergedTags.isNotEmpty ? mergedTags : null,
      vibeId: s.vibeId,
      sportId: s.sportId,
      venueId: s.venueId,
      locationTagId: s.locationTagId,
      areaId: areaId,
      locationName: s.locationName,
      postedFromCity: postedFrom.city,
      postedFromArea: postedFrom.area,
      geoLat: s.geoLat,
      geoLng: s.geoLng,
      linkToken: linkToken,
      allowReposts: s.allowReposts,
      expiresAt: s.expiresAt,
      originType: resolvedOriginType,
      contentClass: s.contentClass,
      circleId: s.circleId,
      squadId: s.squadId,
      gameId: s.gameId,
      originId: resolvedOriginId,
      personaTypeSnapshot: persona,
      isPinned: s.isPinned,
      requestId: requestId,
    );

    // 8. Insert
    final result = await _repo.createFullPost(request);

    result.fold(
      (err) {
        debugPrint('[PostComposer] submit FAILED: ${err.message}');
        // KAN-639: the database's own text is never shown; see
        // [composerFailureText].
        state = state.copyWith(
          isSubmitting: false,
          error: composerFailureText(err),
        );
      },
      (_) {
        _requestId.clear();
        state = state.copyWith(isSubmitting: false);
        // Invalidate feeds.
        _ref.invalidate(homeFeedProvider);
        try {
          _ref.read(feedNotifierProvider.notifier).load();
        } catch (_) {}
      },
    );

    return result;
  }

  /// "Use current location" in the place sheet (KAN-463, CTO ruling
  /// dreq-d30fdcb3 option b). Reads the device position through
  /// [gpsServiceProvider] and names it through the existing read-only
  /// [AreaRepository.resolveNearest]; it never touches the app-wide active
  /// location. When no area resolves, the post is tagged with the
  /// coordinates under [fallbackName] (a localized label supplied by the
  /// caller). Denied, service-off, timeout and error leave the state
  /// untouched. Never throws.
  Future<ComposerLocateOutcome> useCurrentLocation({
    required String fallbackName,
  }) async {
    try {
      final result = await _ref
          .read(gpsServiceProvider)
          .getCurrentLocation(cap: GpsService.fixCap);
      switch (result) {
        case LocationSuccess(:final lat, :final lng):
          final area = await _ref
              .read(areaRepositoryV2Provider)
              .resolveNearest(lat, lng);
          if (!mounted) return ComposerLocateOutcome.unavailable;
          if (area != null) {
            setRawLocation(
              name: area.name,
              lat: lat,
              lng: lng,
              areaId: area.id,
              locationTagId: area.id,
            );
            return ComposerLocateOutcome.area;
          }
          setRawLocation(name: fallbackName, lat: lat, lng: lng);
          return ComposerLocateOutcome.coordinates;
        case LocationDenied():
        case LocationDeniedForever():
        case LocationServiceOff():
        case LocationTimeout():
        case LocationError():
          return ComposerLocateOutcome.unavailable;
      }
    } catch (_) {
      return ComposerLocateOutcome.unavailable;
    }
  }
}

// =============================================================================
// PROVIDER
// =============================================================================

/// Composer state provider — auto-disposed when the screen is closed.
/// KAN-592: the posting city the user chose in the composer. Auto-disposed
/// with the composer, so the next post starts from the device location again.
final composerPostedFromProvider = StateProvider.autoDispose<PostedFrom?>(
  (ref) => null,
);

final postComposerProvider =
    StateNotifierProvider.autoDispose<PostComposerNotifier, PostComposerState>((
      ref,
    ) {
      // Keep the chosen city alive exactly as long as the composer.
      ref.listen(composerPostedFromProvider, (_, _) {});
      return PostComposerNotifier(ref);
    });

/// Venue search results provider.
final venueSearchProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, query) async {
      if (query.trim().length < 2) return [];
      final repo = ref.watch(postRepositoryProvider);
      final result = await repo.searchVenues(query.trim());
      return result.fold((err) => <Map<String, dynamic>>[], (venues) => venues);
    });

/// Game search results provider.
final gameSearchProvider = FutureProvider.autoDispose
    .family<List<Map<String, dynamic>>, String>((ref, query) async {
      if (query.trim().length < 2) return [];
      final repo = ref.watch(postRepositoryProvider);
      final result = await repo.searchGames(query.trim());
      return result.fold((err) => <Map<String, dynamic>>[], (games) => games);
    });

/// The viewer's joined upcoming games (the "Link a game" sheet's default list
/// before anything is typed, `Home Feed.dc.html:888`), read through the
/// existing [userUpcomingGamesProvider] and shaped like [gameSearchProvider]
/// rows so the sheet draws both the same way.
final composerJoinedGamesProvider =
    FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
      final games = await ref.watch(userUpcomingGamesProvider.future);
      return [
        for (final g in games)
          {
            'id': g.id,
            'title': g.title,
            'sport': g.sport,
            'start_at': toWireInstant(g.getScheduledStartDateTime()),
          },
      ];
    });
