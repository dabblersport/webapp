import 'package:dabbler/core/utils/sport_short_names.dart';
import 'package:dabbler/core/utils/read_held.dart';
import 'package:dabbler/core/errors/error_text.dart';
import 'package:dabbler/features/profile/utils/persona_label.dart';
import 'package:dabbler/core/utils/avatar_url_resolver.dart';
import 'package:dabbler/utils/transitions/app_sheet_route.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:dabbler/data/models/social/post.dart';
import 'package:dabbler/data/models/social/post_enums.dart';
import 'package:dabbler/data/models/social/vibe.dart';
import 'package:dabbler/features/moderation/presentation/widgets/report_dialog.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/social/block_providers.dart';
import 'package:dabbler/features/social/presentation/widgets/post_media_carousel.dart';
import 'package:dabbler/features/social/presentation/widgets/post_sport_tap.dart';
import 'package:dabbler/features/social/presentation/widgets/post_delete_confirm.dart';
import 'package:dabbler/features/social/presentation/widgets/quote_repost_sheet.dart';
import 'package:dabbler/features/social/providers/feed_notifier.dart';
import 'package:dabbler/features/social/providers/post_providers.dart';
import 'package:dabbler/features/social/domain/posted_from.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';

import 'home_post_display.dart';
import 'home_post_vibes.dart';
import 'home_reaction_sheet.dart';

/// Home's post row — the design's feed row, built from design-system parts.
///
/// Same data and callbacks as the shared `FeedPostCard`: tapping the row opens
/// post detail, the avatar and name open the author, like is optimistic, the
/// "+" opens the vibe picker, repost / quote-repost / undo, and the report and
/// block controls (App Review guideline 1.2) are all kept.
///
/// Reposts and the allocated kinds render through [HomePostRow.resolve].
class HomePostRow extends ConsumerStatefulWidget {
  const HomePostRow({
    super.key,
    required this.post,
    this.isEmbedded = false,
    this.showNearbyChipInHeader = false,
    this.showActions = true,
    this.metrics = DabblerFeedMetrics.touch,
    this.currentSportId,
  });

  /// KAN-622: the sport whose page this row sits on (the Sport Overview posts
  /// tab), so its own sport tag is not a link to the page already open.
  final String? currentSportId;

  /// [DabblerFeedMetrics.drawn] draws the row exactly as the Home Feed frame
  /// measures it; the Home screen passes it. Every other screen that shows a
  /// post keeps the touch-first default.
  final DabblerFeedMetrics metrics;

  final Post post;
  final bool isEmbedded;
  final bool showNearbyChipInHeader;

  /// Off for result lists (`Results.dc.html`), which end on the sport chip.
  final bool showActions;

  /// The row for [post]: a repost shows its quote and the embedded original, an
  /// allocated kind shows its kind badge, everything else is the plain row.
  /// [detail] is the open post's timestamp line (post detail only).
  static Widget resolve(
    Post post, {
    bool showNearbyChipInHeader = false,
    bool showActions = true,
    DabblerPostDetail? detail,
    DabblerFeedMetrics metrics = DabblerFeedMetrics.touch,
    String? currentSportId,
  }) {
    if (post.originType == OriginType.repost) {
      return HomeRepostRow(post: post, detail: detail);
    }
    return HomePostRow(
      post: post,
      showNearbyChipInHeader: showNearbyChipInHeader,
      showActions: showActions,
      metrics: metrics,
      currentSportId: currentSportId,
    );
  }

  @override
  ConsumerState<HomePostRow> createState() => _HomePostRowState();
}

class _HomePostRowState extends ConsumerState<HomePostRow> {
  Post get post => widget.post;

  late int _localLikeCount;

  /// The like as tapped, until the server's answer to a refresh replaces it.
  bool? _optimisticLiked;
  bool _liking = false;

  /// KAN-963: the vibe tally and the viewer's vibe after a tap, until the
  /// server's copy of the post replaces them. Null reads the server's.
  Map<String, int>? _vibeCounts;
  Set<String>? _myVibeKeys;

  @override
  void initState() {
    super.initState();
    _localLikeCount = post.likeCount;
  }

  @override
  void didUpdateWidget(HomePostRow old) {
    super.didUpdateWidget(old);
    if (old.post.likeCount != widget.post.likeCount) {
      _localLikeCount = widget.post.likeCount;
    }
    if (!identical(old.post, widget.post)) {
      _vibeCounts = null;
      _myVibeKeys = null;
    }
  }

  // ── Vibes (KAN-963) ─────────────────────────────────────────────────

  /// Joins or leaves [vibe] at once, then asks the server; a refusal puts the
  /// chips back as they were. The refreshed post then replaces the tally.
  Future<void> _toggleVibe(
    Vibe vibe,
    Map<String, int> counts,
    Set<String> mine,
  ) async {
    final leaving = mine.contains(vibe.key);
    final next = homeVibeToggle(counts, mine, vibe.key);
    setState(() {
      _vibeCounts = next.counts;
      _myVibeKeys = next.mine;
    });
    final actions = ref.read(postActionsProvider.notifier);
    final ok = leaving
        ? await actions.removeReaction(post.id, vibe.id)
        : await actions.reactToPost(post.id, vibe.id);
    if (!ok && mounted) {
      setState(() {
        _vibeCounts = counts;
        _myVibeKeys = mine;
      });
    }
  }

  // ── Navigation ──────────────────────────────────────────────────────

  Future<void> _navigateToAuthorProfile(BuildContext ctx, Post p) async {
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    final myProfileId = await ref
        .readHeld(myProfileIdProvider.future)
        .catchError((Object _) => null);
    if (!ctx.mounted) return;
    if (p.authorUserId == currentUserId && p.authorProfileId == myProfileId) {
      ctx.go(RoutePaths.profile);
    } else {
      ctx.push(
        '${RoutePaths.userProfile}/${p.authorUserId}?profileId=${p.authorProfileId}',
      );
    }
  }

  // ── Badges (type / kind, origin, moderation, expiry) ────────────────

  String? _postTypeLabel(PostType type, AppLocalizations l10n) {
    switch (type) {
      case PostType.moment:
        return l10n.post_card_kind_moment;
      case PostType.dab:
        return l10n.post_card_kind_dab;
      case PostType.kickIn:
        return l10n.post_card_kind_kick_in;
      case PostType.allocated:
        return null;
    }
  }

  String? _originLabel(OriginType origin, AppLocalizations l10n) {
    switch (origin) {
      case OriginType.manual:
        return null;
      case OriginType.game:
        return l10n.post_card_kind_game;
      case OriginType.achievement:
        return l10n.post_card_kind_achievement;
      case OriginType.venue:
        return l10n.post_card_kind_venue;
      case OriginType.admin:
        return l10n.post_card_kind_admin;
      case OriginType.system:
        return l10n.post_card_kind_system;
      case OriginType.repost:
        return l10n.post_card_kind_repost;
    }
  }

  String? _expiryLabel(DateTime? expiresAt, AppLocalizations l10n) {
    if (expiresAt == null) return null;
    final diff = expiresAt.difference(DateTime.now());
    if (diff.isNegative) return l10n.post_card_expired;
    if (diff.inDays > 0) return l10n.post_card_expires_in_days(diff.inDays);
    if (diff.inHours > 0) return l10n.post_card_expires_in_hours(diff.inHours);
    if (diff.inMinutes > 0) {
      return l10n.post_card_expires_in_minutes(diff.inMinutes);
    }
    return l10n.post_card_expiring_soon;
  }

  String? _typeLabel(Post post, AppLocalizations l10n) =>
      post.postType == PostType.allocated
      ? _kindLabel(post.kind, l10n)
      : _postTypeLabel(post.postType, l10n);

  Widget? _badges(Post post, AppLocalizations l10n) {
    // The post type is the header pill (see `distance`), never a second badge.
    final originLabel = _originLabel(post.originType, l10n);
    final expiry = _expiryLabel(post.expiresAt, l10n);
    final labels = <Widget>[
      if (originLabel != null) DabblerBadge(label: originLabel),
      if (post.requiresModeration)
        DabblerBadge(
          label: l10n.home_post_pending_review,
          tone: DabblerBadgeTone.warning,
        ),
      if (expiry != null)
        DabblerBadge(label: expiry, tone: DabblerBadgeTone.warning),
    ];
    if (labels.isEmpty) return null;
    if (labels.length == 1) return labels.single;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          if (i > 0) const SizedBox(width: DabblerSpacing.space1),
          labels[i],
        ],
      ],
    );
  }

  void _toast(String message) {
    DabblerToastProvider.maybeOf(
      context,
    )?.show(DabblerToastSpec(message: message));
  }

  // ── Like ────────────────────────────────────────────────────────────

  Future<void> _handleLikeTap(bool currentlyLiked) async {
    final nowLiked = !currentlyLiked;
    _liking = true;
    setState(() {
      _optimisticLiked = nowLiked;
      _localLikeCount = nowLiked
          ? _localLikeCount + 1
          : (_localLikeCount - 1).clamp(0, double.maxFinite).toInt();
    });

    final bool success;
    if (nowLiked) {
      success = await ref.read(postActionsProvider.notifier).likePost(post.id);
    } else {
      success = await ref
          .read(postActionsProvider.notifier)
          .unlikePost(post.id);
    }

    _liking = false;
    if (!success && mounted) {
      setState(() {
        _optimisticLiked = currentlyLiked;
        _localLikeCount = currentlyLiked
            ? _localLikeCount + 1
            : (_localLikeCount - 1).clamp(0, double.maxFinite).toInt();
      });
    }
  }

  // ── Sheets ──────────────────────────────────────────────────────────

  void _showRepostMenu() {
    final l10n = AppLocalizations.of(context);
    showAppSheet<void>(
      context: context,
      wide: DabblerSheetWide.menu,
      detent: DabblerSheetDetent.content,
      builder: (ctx) => DabblerSheetBody(
        spacing: DabblerSpacing.space3,
        children: <Widget>[
          DabblerButton(
            label: l10n.post_card_menu_repost,
            icon: 'refresh',
            tone: DabblerButtonTone.neutral,
            fullWidth: true,
            onPressed: () {
              Navigator.of(ctx).pop();
              ref.read(postActionsProvider.notifier).repostPost(post.id);
            },
          ),
          DabblerButton(
            label: l10n.post_card_menu_quote_repost,
            icon: 'edit-2',
            tone: DabblerButtonTone.neutral,
            fullWidth: true,
            onPressed: () {
              Navigator.of(ctx).pop();
              showQuoteRepostSheet(context, post);
            },
          ),
        ],
      ),
    );
  }

  void _showMoreMenu({required bool isAuthor, required String authorName}) {
    final l10n = AppLocalizations.of(context);
    showAppSheet<void>(
      context: context,
      wide: DabblerSheetWide.menu,
      detent: DabblerSheetDetent.content,
      dragHandle: true,
      pageBackground: true,
      hairlineOutside: true,
      showCloseButton: false,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The frame's header block: 9 above the title, 2 between title and
          // who posted it, 12 below, then a hairline.
          const SizedBox(height: DabblerSpacing.space3),
          DabblerText(l10n.home_post_options_title, style: DabblerType.title3),
          const SizedBox(height: DabblerHomeFrame.sheetTitleGap),
          DabblerText(
            l10n.home_post_options_by(authorName),
            style: DabblerType.caption1,
            tone: DabblerTextTone.secondary,
          ),
          const SizedBox(height: DabblerSpacing.space4),
          const DabblerDivider(),
          // 12 of gap and 12 of padding before the actions.
          const SizedBox(height: DabblerSpacing.space8),
          if (isAuthor)
            DabblerActionRow(
              metrics: DabblerFeedMetrics.drawn,
              icon: 'trash',
              label: l10n.post_detail_delete_post,
              destructive: true,
              onTap: () {
                Navigator.of(ctx).pop();
                _deletePost();
              },
            )
          else ...[
            DabblerActionRow(
              metrics: DabblerFeedMetrics.drawn,
              icon: 'danger',
              label: l10n.home_post_report,
              note: l10n.home_post_report_note,
              destructive: true,
              onTap: () {
                Navigator.of(ctx).pop();
                // The report form is the shared dialog (legacy widgets).
                _showLegacyReportDialog(
                  context,
                  postId: post.id,
                  authorUserId: post.authorUserId,
                );
              },
            ),
            const SizedBox(height: DabblerSpacing.space3),
            DabblerActionRow(
              metrics: DabblerFeedMetrics.drawn,
              icon: 'user-remove',
              label: l10n.home_post_block,
              destructive: true,
              onTap: () {
                Navigator.of(ctx).pop();
                _blockAuthor();
              },
            ),
          ],
          // The actions block closes with 24.
          const SizedBox(height: DabblerSpacing.space8),
        ],
      ),
    );
  }

  Future<void> _deletePost() async {
    if (!await confirmDeletePost(context) || !mounted) return;
    await ref.read(postActionsProvider.notifier).deletePost(post.id);
  }

  Future<void> _blockAuthor() async {
    final targetUserId = post.authorUserId;
    final result = await ref
        .read(blockRepositoryProvider)
        .blockUser(targetUserId);
    if (!mounted) return;
    result.fold(
      (failure) => _toast(
        errorText(
          AppLocalizations.of(context),
          failure,
          fallback: AppLocalizations.of(context).post_detail_block_failed,
        ),
      ),
      (_) {
        // Blocking removes this user's content from the loaded feed at once.
        ref.invalidate(blockedUserIdsProvider);
        ref
            .read(feedNotifierProvider.notifier)
            .removePostsByAuthor(targetUserId);
        _toast('User blocked. Their content is now hidden.');
      },
    );
  }

  // ── Data helpers ────────────────────────────────────────────────────

  String _kindLabel(PostKind kind, AppLocalizations l10n) {
    switch (kind) {
      case PostKind.original:
        return l10n.post_type_original;
      case PostKind.news:
        return l10n.post_type_news;
      case PostKind.announcement:
        return l10n.post_type_announcement;
      case PostKind.alert:
        return l10n.post_type_alert;
      case PostKind.highlight:
        return l10n.post_type_highlight;
      case PostKind.general:
        return l10n.post_type_general;
      case PostKind.feature:
        return l10n.post_type_feature;
    }
  }

  // ── Build ───────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    ref.listen(hasLikedProvider(post.id), (_, answer) {
      if (_optimisticLiked == null || _liking || answer.isLoading) return;
      setState(() => _optimisticLiked = null);
    });
    final hasLiked =
        _optimisticLiked ??
        ref.watch(hasLikedProvider(post.id)).valueOrNull ??
        false;
    final hasReposted =
        ref.watch(hasRepostedProvider(post.id)).valueOrNull ?? false;
    final myReactions =
        ref.watch(myReactionsProvider(post.id)).valueOrNull ?? <String>{};
    final catalogueVibes =
        ref.watch(vibesProvider).valueOrNull ?? const <Vibe>[];
    // KAN-1075 D4: the post's own vibes label their chips while the catalogue
    // loads; a key neither knows is not drawn (never a raw key).
    final vibes = <Vibe>[
      ...catalogueVibes,
      for (final v in post.vibes)
        if (!catalogueVibes.any((c) => c.key == v.key)) v,
    ];
    final vibeCounts = _vibeCounts ?? homeVibeCounts(post.reactionBreakdown);
    final myVibeKeys =
        _myVibeKeys ??
        {
          for (final v in vibes)
            if (myReactions.contains(v.id)) v.key,
        };
    final myVibeIds = {
      for (final v in vibes)
        if (myVibeKeys.contains(v.key)) v.id,
    };
    final myProfileId = ref.watch(myProfileIdProvider).valueOrNull;
    final isAuthor = myProfileId != null && post.authorProfileId == myProfileId;

    final author = (post.authorDisplayName ?? '').trim();
    final authorLabel = author.isEmpty
        ? l10n.post_card_author_anonymous
        : author;
    final persona = post.personaTypeSnapshot == null
        ? null
        : personaLabel(context, post.personaTypeSnapshot);
    final canRepost = post.allowReposts && post.originType != OriginType.repost;

    final sports = ref.watch(sportsProvider).valueOrNull ?? const [];
    final matchedSport = sports.where((s) => s.id == post.sportId).firstOrNull;
    final sportKey = matchedSport?.sportKey ?? post.sport?.toLowerCase();
    // KAN-1075 D4: until the catalogue resolves the sport, a raw key
    // ("gym_training") is never shown; the pill waits instead.
    final rawSport = post.sport;
    final sportLabel = (rawSport == null || rawSport.isEmpty)
        ? null
        : (matchedSport?.chipName(context) ??
              (RegExp(r'^[a-z0-9_]+$').hasMatch(rawSport)
                  ? null
                  : sportChipLabel(context, rawSport)));

    // KAN-592: the header names where the author POSTED FROM (area and city,
    // or the city alone; a legacy post reads Dubai). The place the post is
    // about is its own pill, below, and never reaches the header.
    final place = postedFromHeaderLabel(
      post,
      legacyCity: l10n.post_legacy_city,
    );
    final placeTag = postPlaceTagLabel(post);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DabblerPostRow(
          metrics: widget.metrics,
          name: authorLabel,
          seed: authorLabel,
          imageUrl: avatarImageUrl(post.authorAvatarUrl),
          onAuthorTap: author.isEmpty
              ? null
              : () => _navigateToAuthorProfile(context, post),
          roleLabel: persona,
          // The design's inline pill: "Near you" on the Nearby tab, the post's
          // type ("Dab") everywhere else.
          distance: widget.showNearbyChipInHeader
              ? l10n.post_card_near_you
              : _typeLabel(post, l10n),
          kindBadge: _badges(post, l10n),
          // The post's photos: one image, or a horizontal list of them.
          media: PostMediaCarousel.imageUrls(post.media).isEmpty
              ? null
              : HomePostMedia(urls: PostMediaCarousel.imageUrls(post.media)),
          // The design's share glyph, with no count: it opens the repost menu
          // (or undoes a repost), the action the old repost button carried.
          onShare: canRepost
              ? () {
                  if (hasReposted) {
                    ref.read(postActionsProvider.notifier).undoRepost(post.id);
                  } else {
                    _showRepostMenu();
                  }
                }
              : null,
          showActions: widget.showActions,
          time: homePostAge(context, post.createdAt),
          place: place,
          segments: homePostSegments(post),
          sportLabel: sportLabel,
          onSportTap: sportLabel == null
              ? null
              : postSportTap(
                  context,
                  post,
                  currentSportId: widget.currentSportId,
                ),
          placeTagLabel: placeTag,
          placeTagLeading: placeTag == null
              ? null
              : DabblerIcon('location', size: DabblerSizing.iconXs),
          // The design's sport emoji (`p.sportEmoji`) before the label.
          sportEmoji: sportLabel == null
              ? null
              : homeSportEmoji(sportKey ?? post.sport),
          likes: _localLikeCount,
          replies: post.commentCount,
          liked: hasLiked,
          vibed: _myVibeKeys == null
              ? myReactions.isNotEmpty
              : myVibeKeys.isNotEmpty,
          divider: !widget.isEmbedded,
          onTap: () =>
              context.push('${RoutePaths.socialPostDetail}/${post.id}'),
          onLike: () => _handleLikeTap(hasLiked),
          onVibe: () => showHomeReactionSheet(
            context,
            postId: post.id,
            myReactions: _myVibeKeys == null ? myReactions : myVibeIds,
            onPick: (v) => _toggleVibe(v, vibeCounts, myVibeKeys),
          ),
          // KAN-963: one chip per vibe people added, under the post.
          reactions: !widget.showActions || vibeCounts.isEmpty
              ? null
              : HomeVibeChips(
                  counts: vibeCounts,
                  mine: myVibeKeys,
                  vibes: vibes,
                  metrics: widget.metrics,
                  onToggle: (v) => _toggleVibe(v, vibeCounts, myVibeKeys),
                ),
          onComment: () =>
              context.push('${RoutePaths.socialPostDetail}/${post.id}'),
          onMore: () =>
              _showMoreMenu(isAuthor: isAuthor, authorName: authorLabel),
          likeLabel: l10n.home_post_action_like,
          vibeLabel: l10n.home_post_action_vibe,
          commentLabel: l10n.home_post_action_reply,
          shareLabel: l10n.home_post_action_share,
          moreLabel: l10n.home_post_action_more,
        ),
        if (post.commentCount > 0)
          HomeThreadPreview(postId: post.id, isEmbedded: widget.isEmbedded),
      ],
    );
  }
}

/// Opens the shared report form.
void _showLegacyReportDialog(
  BuildContext context, {
  required String postId,
  required String authorUserId,
}) {
  showReportDialog(
    context,
    targetType: ReportTargetType.post,
    targetId: postId,
    targetUserId: authorUserId,
  );
}

/// A repost: the reposter's header, an optional quote, and the original post
/// embedded in a [DabblerCard].
class HomeRepostRow extends ConsumerWidget {
  const HomeRepostRow({super.key, required this.post, this.detail});

  final Post post;

  /// The open post's timestamp line, drawn under the repost on post detail.
  final DabblerPostDetail? detail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final original = post.originalPost;
    final author = (post.authorDisplayName ?? '').trim();
    final isAnonymous = author.isEmpty;
    final authorLabel = isAnonymous ? l10n.post_card_author_anonymous : author;

    Future<void> openAuthor() async {
      final currentUserId = Supabase.instance.client.auth.currentUser?.id;
      final myProfileId = await ref
          .readHeld(myProfileIdProvider.future)
          .catchError((Object _) => null);
      if (!context.mounted) return;
      if (post.authorUserId == currentUserId &&
          post.authorProfileId == myProfileId) {
        context.go(RoutePaths.profile);
      } else {
        context.push(
          '${RoutePaths.userProfile}/${post.authorUserId}?profileId=${post.authorProfileId}',
        );
      }
    }

    return DabblerRepostRow(
      name: authorLabel,
      seed: authorLabel,
      imageUrl: avatarImageUrl(post.authorAvatarUrl),
      onAuthorTap: isAnonymous ? null : openAuthor,
      badge: post.personaTypeSnapshot == null
          ? null
          : DabblerBadge(
              label: personaLabel(context, post.personaTypeSnapshot),
            ),
      repostedLabel:
          '${l10n.post_card_kind_repost} · ${homePostAge(context, post.createdAt)}',
      quote: post.body,
      original: original != null
          ? HomePostRow(post: original, isEmbedded: true)
          : null,
      unavailableLabel: l10n.repost_card_unavailable,
      detail: detail,
      divider: false,
    );
  }
}

/// The latest comment shown under a post, as a thread.
class HomeThreadPreview extends ConsumerWidget {
  const HomeThreadPreview({
    super.key,
    required this.postId,
    required this.isEmbedded,
  });

  final String postId;
  final bool isEmbedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = DabblerColors.of(context);
    final l10n = AppLocalizations.of(context);
    final asyncComment = ref.watch(latestCommentProvider(postId));

    return asyncComment.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (comment) {
        if (comment == null) return const SizedBox.shrink();
        final name = comment.authorDisplayName ?? l10n.post_card_user_fallback;
        final hasBody = comment.body.trim().isNotEmpty;
        final hasLocation =
            comment.locationName != null && comment.locationName!.isNotEmpty;
        return Padding(
          padding: isEmbedded
              ? const EdgeInsetsDirectional.only(bottom: DabblerSpacing.space4)
              : const EdgeInsetsDirectional.only(
                  start: DabblerSpacing.space10 + DabblerSpacing.space4,
                  bottom: DabblerSpacing.space4,
                ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DabblerAvatar(
                seed: name,
                imageUrl: avatarImageUrl(comment.authorAvatarUrl),
                size: DabblerAvatarSize.xs,
              ),
              const SizedBox(width: DabblerSpacing.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: DabblerText(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: DabblerType.footnote,
                            weight: DabblerTextWeight.semibold,
                          ),
                        ),
                        const SizedBox(width: DabblerSpacing.space2),
                        DabblerText(
                          homePostAge(context, comment.createdAt),
                          style: DabblerType.caption1,
                          tone: DabblerTextTone.secondary,
                        ),
                      ],
                    ),
                    if (hasBody)
                      DabblerText(
                        comment.body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: DabblerType.footnote,
                      ),
                    if (hasLocation)
                      Row(
                        children: [
                          DabblerIcon(
                            'location',
                            size: DabblerSizing.iconXs,
                            color: colors.textTertiary,
                          ),
                          const SizedBox(width: DabblerSpacing.space1),
                          DabblerText(
                            comment.locationName!,
                            style: DabblerType.caption1,
                            tone: DabblerTextTone.secondary,
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// A post's photos in the [DabblerPostRow] media slot: one [DabblerImage], or a
/// horizontal list of them with a position badge. Tapping a photo opens the
/// fullscreen viewer at that photo, as the carousel tiles always did.
class HomePostMedia extends StatelessWidget {
  const HomePostMedia({super.key, required this.urls});

  final List<String> urls;

  static const double listHeight = 240;

  @override
  Widget build(BuildContext context) {
    if (urls.length == 1) {
      return DabblerImage(
        url: urls.first,
        aspectRatio: 16 / 9,
        radius: DabblerRadius.lgAll,
        onTap: () => PostMediaCarousel.openViewer(context, urls, 0),
      );
    }
    // A share of the window on a phone, and of the feed's column beside the
    // side navigation.
    final itemWidth =
        (DabblerWindowSize.of(context).isPhone
            ? MediaQuery.sizeOf(context).width
            : DabblerPageType.feed.column) *
        0.72;
    return SizedBox(
      height: listHeight,
      child: DabblerRailArrows(
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: urls.length,
          separatorBuilder: (_, __) =>
              const SizedBox(width: DabblerSpacing.space2),
          itemBuilder: (context, index) => DabblerImage(
            url: urls[index],
            width: itemWidth,
            height: listHeight,
            radius: DabblerRadius.lgAll,
            overlay: DabblerBadge(label: '${index + 1}/${urls.length}'),
            onTap: () => PostMediaCarousel.openViewer(context, urls, index),
          ),
        ),
      ),
    );
  }
}
