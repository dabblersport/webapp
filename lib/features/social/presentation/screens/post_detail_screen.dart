import 'package:dabbler/core/utils/read_held.dart';
import 'package:dabbler/core/errors/error_text.dart';
import 'package:dabbler/widgets/load_error.dart';
import 'package:dabbler/core/utils/clock_format.dart';
import 'package:dabbler/features/social/presentation/widgets/post_delete_confirm.dart';
import 'package:dabbler/features/profile/utils/persona_label.dart';
import 'package:dabbler/core/utils/avatar_url_resolver.dart';
import 'package:dabbler/utils/transitions/app_sheet_route.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:dabbler/data/models/social/post.dart';
import 'package:dabbler/data/models/social/post_enums.dart';
import 'package:dabbler/data/models/social/comment.dart';
import 'package:dabbler/data/models/place.dart';
import 'package:dabbler/features/home/presentation/widgets/home_feed_parts.dart';
import 'package:dabbler/features/home/presentation/widgets/home_post_row.dart';
import 'package:dabbler/features/home/presentation/widgets/home_reaction_sheet.dart';
import 'package:dabbler/features/moderation/presentation/widgets/report_dialog.dart';
import 'package:dabbler/features/social/block_providers.dart';
import 'package:dabbler/features/social/providers/feed_notifier.dart';
import 'package:dabbler/features/social/providers/post_providers.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/social/presentation/widgets/post_media_carousel.dart';
import 'package:dabbler/features/social/presentation/widgets/post_sport_tap.dart';
import 'package:dabbler/features/venues/presentation/widgets/place_picker_sheet.dart';
import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/core/navigation/back_or_tab.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler/utils/helpers/share_links.dart';
import 'package:dabbler/features/social/utils/post_sport_label.dart';
import 'package:dabbler/l10n/app_localizations.dart';

/// Post detail (design rows P01-P03): the post as the design-system post row,
/// its replies as threaded rows, and the reply composer pinned at the bottom.
class PostDetailScreen extends ConsumerStatefulWidget {
  const PostDetailScreen({
    super.key,
    required this.postId,
    @visibleForTesting this.debugAttachedImageUrl,
  });
  final String postId;

  /// Test-only: starts the composer with this image already attached.
  final String? debugAttachedImageUrl;

  @override
  ConsumerState<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends ConsumerState<PostDetailScreen> {
  final _commentFocusNode = FocusNode();
  final _commentController = TextEditingController();
  final _scrollController = ScrollController();

  bool _isSending = false;
  bool _hasText = false;
  bool _isUploading = false;

  PostComment? _replyingTo;
  String? _attachedImageUrl;
  String? _attachedGifUrl;
  Place? _attachedPlace;

  final Set<String> _collapsed = <String>{};

  RealtimeChannel? _realtimeChannel;

  @override
  void initState() {
    super.initState();
    _attachedImageUrl = widget.debugAttachedImageUrl;
    _hasText = _attachedImageUrl != null;
    _commentController.addListener(_onTextChanged);
    Future.microtask(
      () => ref.read(postActionsProvider.notifier).recordView(widget.postId),
    );
    _subscribeRealtime();
  }

  void _subscribeRealtime() {
    final db = Supabase.instance.client;
    void refresh({bool comments = false}) {
      if (!mounted) return;
      if (comments) ref.invalidate(postCommentsProvider(widget.postId));
      ref.invalidate(postDetailProvider(widget.postId));
    }

    PostgresChangeFilter eq(String column) => PostgresChangeFilter(
      type: PostgresChangeFilterType.eq,
      column: column,
      value: widget.postId,
    );

    _realtimeChannel = db
        .channel('post_detail_${widget.postId}')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'posts',
          filter: eq('id'),
          callback: (_) => refresh(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'comments',
          filter: eq('parent_activity_id'),
          callback: (_) => refresh(comments: true),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.delete,
          schema: 'public',
          table: 'comments',
          filter: eq('parent_activity_id'),
          callback: (_) => refresh(comments: true),
        )
        .subscribe();
  }

  void _onTextChanged() {
    final has =
        _commentController.text.trim().isNotEmpty ||
        _attachedImageUrl != null ||
        _attachedGifUrl != null;
    if (has != _hasText) setState(() => _hasText = has);
  }

  @override
  void dispose() {
    _realtimeChannel?.unsubscribe();
    _commentController
      ..removeListener(_onTextChanged)
      ..dispose();
    _commentFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _toast(
    String message, {
    DabblerToastTone tone = DabblerToastTone.neutral,
  }) {
    DabblerToastProvider.maybeOf(
      context,
    )?.show(DabblerToastSpec(message: message, tone: tone));
  }

  // ── Navigation ──────────────────────────────────────────────────────────────

  Future<void> _openProfile({
    required String? authorUserId,
    required String? authorProfileId,
  }) async {
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    final myProfileId = await ref
        .readHeld(myProfileIdProvider.future)
        .catchError((Object _) => null);
    if (!mounted) return;

    if (authorUserId == currentUserId && authorProfileId == myProfileId) {
      context.go(RoutePaths.profile);
    } else if (authorUserId != null) {
      context.push(
        '${RoutePaths.userProfile}/$authorUserId?profileId=$authorProfileId',
      );
    }
  }

  // ── Comment actions ─────────────────────────────────────────────────────────

  Future<void> _submitComment(String postId) async {
    final body = _commentController.text.trim();
    final hasAttachment = _attachedImageUrl != null || _attachedGifUrl != null;
    if ((body.isEmpty && !hasAttachment) || _isSending) return;

    setState(() => _isSending = true);

    final includeLocation = body.isNotEmpty && _attachedPlace != null;
    await ref
        .read(postActionsProvider.notifier)
        .addComment(
          postId: postId,
          body: body,
          parentCommentId: _replyingTo?.id,
          imageUrl: _attachedImageUrl,
          gifUrl: _attachedGifUrl,
          locationName: includeLocation ? _attachedPlace!.name : null,
          locationLat: includeLocation ? _attachedPlace!.latitude : null,
          locationLng: includeLocation ? _attachedPlace!.longitude : null,
        );

    _commentController.clear();
    if (mounted) {
      setState(() {
        _isSending = false;
        _replyingTo = null;
        _attachedImageUrl = null;
        _attachedGifUrl = null;
        _attachedPlace = null;
        _hasText = false;
      });
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1920,
      maxHeight: 1920,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;

    setState(() => _isUploading = true);
    final result = await ref
        .read(postRepositoryProvider)
        .uploadCommentMedia(picked);
    if (!mounted) return;

    result.fold(
      (err) {
        setState(() => _isUploading = false);
        _toast(
          AppLocalizations.of(context).post_detail_upload_failed,
          tone: DabblerToastTone.error,
        );
      },
      (url) => setState(() {
        _attachedImageUrl = url;
        _attachedGifUrl = null;
        _isUploading = false;
        _hasText = true;
      }),
    );
  }

  Future<void> _toggleFollow(
    String targetProfileId,
    String currentProfileId,
    bool following,
  ) async {
    final db = Supabase.instance.client;
    final key = (
      currentProfileId: currentProfileId,
      targetProfileId: targetProfileId,
    );
    try {
      if (following) {
        await db.rpc(
          SupabaseConfig.rpcUnfollowUserFn,
          params: {'p_target_profile_id': targetProfileId},
        );
      } else {
        await db.from(SupabaseConfig.profileFollowsTable).insert({
          'follower_profile_id': currentProfileId,
          'following_profile_id': targetProfileId,
        });
      }
    } catch (_) {
      _toast(
        'Something went wrong. Please try again.',
        tone: DabblerToastTone.error,
      );
    }
    ref.invalidate(isFollowingProvider(key));
  }

  Future<void> _pickLocation() async {
    final place = await PlacePickerSheet.show(context);
    if (place != null && mounted) setState(() => _attachedPlace = place);
  }

  void _copyLink(Post post) {
    // KAN-597: the full web link for the running environment (Alpha shares Alpha), never the bare post id.
    Clipboard.setData(
      ClipboardData(
        text: ShareLinks.post(
          post.id,
          sharerProfileId: ref.read(myProfileIdProvider).valueOrNull,
        ),
      ),
    );
    _toast(AppLocalizations.of(context).post_detail_link_copied);
  }

  /// A content-sized sheet holding a column of full-width buttons.
  void _showActionSheet(List<Widget> Function(BuildContext ctx) buttons) {
    showAppSheet<void>(
      context: context,
      wide: DabblerSheetWide.menu,
      detent: DabblerSheetDetent.content,
      builder: (ctx) => DabblerSheetBody(
        spacing: DabblerSpacing.space3,
        children: buttons(ctx),
      ),
    );
  }

  Widget _sheetButton(
    BuildContext ctx,
    String label,
    String icon,
    VoidCallback action, {
    bool destructive = false,
  }) => DabblerButton(
    label: label,
    icon: icon,
    tone: destructive
        ? DabblerButtonTone.destructive
        : DabblerButtonTone.neutral,
    fullWidth: true,
    onPressed: () {
      Navigator.of(ctx).pop();
      action();
    },
  );

  void _showPostMenu(Post post, String? myProfileId) {
    final isOwner = myProfileId != null && post.authorProfileId == myProfileId;
    _showActionSheet(
      (ctx) => [
        _sheetButton(
          ctx,
          AppLocalizations.of(context).post_detail_copy_link,
          'copy',
          () => _copyLink(post),
        ),
        if (isOwner)
          _sheetButton(
            ctx,
            AppLocalizations.of(context).post_detail_delete_post,
            'trash',
            () => _confirmDeletePost(post.id),
            destructive: true,
          )
        else ...[
          _sheetButton(
            ctx,
            AppLocalizations.of(context).home_post_report,
            'flag',
            () => showReportDialog(
              context,
              targetType: ReportTargetType.post,
              targetId: post.id,
              targetUserId: post.authorUserId,
            ),
            destructive: true,
          ),
          _sheetButton(
            ctx,
            AppLocalizations.of(context).home_post_block,
            'user-remove',
            () => _blockAuthor(post.authorUserId),
            destructive: true,
          ),
        ],
      ],
    );
  }

  Future<void> _blockAuthor(String targetUserId) async {
    final result = await ref
        .read(blockRepositoryProvider)
        .blockUser(targetUserId);
    if (!mounted) return;
    result.fold(
      (_) => _toast(AppLocalizations.of(context).post_detail_block_failed),
      (_) {
        ref.invalidate(blockedUserIdsProvider);
        ref
            .read(feedNotifierProvider.notifier)
            .removePostsByAuthor(targetUserId);
        _toast(AppLocalizations.of(context).post_detail_block_done);
      },
    );
  }

  Future<void> _confirmDeletePost(String postId) async {
    if (!await confirmDeletePost(context) || !mounted) return;
    await ref.read(postActionsProvider.notifier).deletePost(postId);
    if (mounted) backOrTab(context);
  }

  void _showCommentMenu(PostComment comment, String? myProfileId) {
    final isOwner =
        myProfileId != null && comment.authorProfileId == myProfileId;
    _showActionSheet(
      (ctx) => [
        if (isOwner)
          _sheetButton(
            ctx,
            AppLocalizations.of(context).post_detail_delete_reply,
            'trash',
            () => ref
                .read(postActionsProvider.notifier)
                .deleteComment(commentId: comment.id, postId: comment.postId),
            destructive: true,
          )
        else
          _sheetButton(
            ctx,
            AppLocalizations.of(context).post_detail_report,
            'flag',
            () => showReportDialog(
              context,
              targetType: ReportTargetType.comment,
              targetId: comment.id,
              targetUserId: comment.authorUserId,
            ),
          ),
      ],
    );
  }

  // ── Helpers ─────────────────────────────────────────────────────────────────

  // KAN-1074 D1: the locale's time and date, Western digits.
  String _loc() => Localizations.localeOf(context).toLanguageTag();
  String _time(DateTime dt) => localeClock(context, dt);
  String _date(DateTime dt) =>
      DabblerType.toWesternDigits(DateFormat.yMMMd(_loc()).format(dt));
  String _fullTimestamp(DateTime dt) => '${_time(dt)} · ${_date(dt)}';

  String? _visibilityLabel(PostVisibility v) => switch (v) {
    PostVisibility.public => null,
    PostVisibility.followers => AppLocalizations.of(
      context,
    ).composer_vis_followers,
    PostVisibility.circle => AppLocalizations.of(context).composer_vis_circle,
    PostVisibility.squad => AppLocalizations.of(context).composer_vis_squad,
    PostVisibility.private => AppLocalizations.of(context).composer_vis_private,
    PostVisibility.link => AppLocalizations.of(context).composer_vis_link,
  };

  String _visibilityIcon(PostVisibility v) => switch (v) {
    PostVisibility.public => 'global',
    PostVisibility.followers || PostVisibility.circle => 'people',
    PostVisibility.squad => 'profile-2user',
    PostVisibility.private => 'lock',
    PostVisibility.link => 'share',
  };

  // ── Build ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final postAsync = ref.watch(postDetailProvider(widget.postId));
    final myProfileId = ref.watch(myProfileIdProvider).valueOrNull;
    final post = postAsync.valueOrNull;

    return DabblerPageLayout(
      type: DabblerPageType.feed,
      topBar: DabblerNavigationTopBar.titled(
        title: AppLocalizations.of(context).post_detail_title,
        onBack: () => backOrTab(context),
        backLabel: AppLocalizations.of(context).auth_back,
        actions: [
          if (post != null)
            DabblerNavigationAction(
              icon: 'more',
              label: AppLocalizations.of(context).post_detail_more,
              onPressed: () => _showPostMenu(post, myProfileId),
            ),
        ],
      ),
      bottomBar: post == null ? null : _buildCommentBar(post.id),
      child: postAsync.when(
        skipError: isConnectionError(postAsync.error),
        loading: () => const Center(child: DabblerSpinner()),
        error: (e, _) => LoadError(
          error: e,
          title: AppLocalizations.of(context).post_detail_failed,
          retryLabel: AppLocalizations.of(context).post_detail_retry,
          onRetry: () => ref.invalidate(postDetailProvider(widget.postId)),
        ),
        data: (post) => _buildScrollContent(post, myProfileId),
      ),
    );
  }

  bool get _composing =>
      _hasText ||
      _attachedImageUrl != null ||
      _attachedGifUrl != null ||
      _attachedPlace != null ||
      _isUploading ||
      _replyingTo != null;

  Widget _buildScrollContent(Post post, String? myProfileId) {
    final commentsAsync = ref.watch(postCommentsProvider(widget.postId));
    final isAuthor = myProfileId != null && post.authorProfileId == myProfileId;

    final scroll = CustomScrollView(
      controller: _scrollController,
      slivers: [
        SliverToBoxAdapter(
          child: post.originType == OriginType.repost
              ? Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: DabblerSpacing.space6,
                  ),
                  child: HomePostRow.resolve(post, detail: _postDetail(post)),
                )
              : _buildOpenPost(post, isAuthor, myProfileId),
        ),
        _buildCommentsSection(
          commentsAsync,
          myProfileId,
          post.commentCount,
          showHeader: !_composing,
        ),
        const SliverToBoxAdapter(
          child: SizedBox(height: DabblerSpacing.space6),
        ),
      ],
    );
    if (!_composing) return scroll;
    // Composing frame: the replies count is pinned above the scrolling post.
    return Column(
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: DabblerSpacing.space6,
            vertical: DabblerSpacing.space2,
          ),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: DabblerText(
              AppLocalizations.of(
                context,
              ).post_detail_replies_count(post.commentCount),
              style: DabblerType.footnote,
              weight: DabblerTextWeight.semibold,
            ),
          ),
        ),
        Expanded(child: scroll),
      ],
    );
  }

  /// The post as the design's open-post block (`Post.dc.html` :58-126).
  Widget _buildOpenPost(Post post, bool isAuthor, String? myProfileId) {
    final isLiked = ref.watch(hasLikedProvider(post.id)).valueOrNull ?? false;
    final myReactions =
        ref.watch(myReactionsProvider(post.id)).valueOrNull ?? <String>{};
    final name = (post.authorDisplayName ?? '').trim();
    final label = name.isEmpty
        ? AppLocalizations.of(context).post_detail_anonymous
        : name;
    final actions = ref.read(postActionsProvider.notifier);
    final hasMedia = PostMediaCarousel.imageUrls(post.media).isNotEmpty;
    final canFollow = !isAuthor && myProfileId != null;
    final following = canFollow
        ? ref
                  .watch(
                    isFollowingProvider((
                      currentProfileId: myProfileId,
                      targetProfileId: post.authorProfileId,
                    )),
                  )
                  .valueOrNull ??
              false
        : false;
    final breakdown = post.reactionBreakdown['breakdown'];
    final vibeTotal = breakdown is Map
        ? breakdown.values.whereType<int>().fold<int>(0, (a, b) => a + b)
        : 0;
    final visLabel = _visibilityLabel(post.visibility);
    final lang = post.lang?.trim() ?? '';

    return DabblerOpenPost(
      name: label,
      seed: label,
      imageUrl: avatarImageUrl(post.authorAvatarUrl),
      badgeLabel: post.postType == PostType.dab
          ? AppLocalizations.of(context).composer_type_dab
          : null,
      roleLabel: (post.personaTypeSnapshot ?? '').isEmpty
          ? null
          : personaLabel(context, post.personaTypeSnapshot),
      handle: (post.authorUsername ?? '').isEmpty
          ? null
          : '@${post.authorUsername}',
      onAuthorTap: name.isEmpty
          ? null
          : () => _openProfile(
              authorUserId: post.authorUserId,
              authorProfileId: post.authorProfileId,
            ),
      followLabel: canFollow
          ? (following
                ? AppLocalizations.of(context).post_detail_following
                : AppLocalizations.of(context).post_detail_follow)
          : null,
      following: following,
      onFollow: canFollow
          ? () => _toggleFollow(post.authorProfileId, myProfileId, following)
          : null,
      segments: <DabblerPostSegment>[
        if (post.body?.trim().isNotEmpty == true)
          DabblerPostSegment(post.body!),
        for (final tag in post.tags.skip(1))
          DabblerPostSegment(' #$tag', link: true),
      ],
      media: hasMedia
          ? PostMediaCarousel(media: post.media, carouselHeight: 280)
          : null,
      sportLabel: post.sport?.isNotEmpty == true
          ? resolvePostSportLabel(context, ref, post)
          : null,
      onSportTap: post.sport?.isNotEmpty == true
          ? postSportTap(context, post)
          : null,
      // The saved place name only; never the area name.
      placeLabel: (post.locationName ?? '').trim().isEmpty
          ? null
          : post.locationName!.trim(),
      timeLabel: _time(post.createdAt),
      dateLabel: _date(post.createdAt),
      viewsLabel: post.viewCount > 0
          ? AppLocalizations.of(context).post_detail_views_n(
              post.viewCount,
              DabblerType.toWesternDigits(
                NumberFormat.decimalPattern(_loc()).format(post.viewCount),
              ),
            )
          : null,
      audienceIcon: visLabel == null
          ? 'global'
          : _visibilityIcon(post.visibility),
      audienceLabel: visLabel ?? (lang.isEmpty ? null : lang.toUpperCase()),
      likes: post.likeCount,
      vibes: vibeTotal,
      replies: post.commentCount,
      liked: isLiked,
      vibed: myReactions.isNotEmpty,
      onLike: () =>
          isLiked ? actions.unlikePost(post.id) : actions.likePost(post.id),
      onVibe: () => showHomeReactionSheet(
        context,
        postId: post.id,
        myReactions: myReactions,
      ),
      onComment: () => _commentFocusNode.requestFocus(),
      onShare: () => _copyLink(post),
      // KAN-1077: the action names in the app's language.
      likeSemanticLabel: AppLocalizations.of(context).home_post_action_like,
      vibeSemanticLabel: AppLocalizations.of(context).home_post_action_vibe,
      commentSemanticLabel: AppLocalizations.of(context).home_post_action_reply,
      shareSemanticLabel: AppLocalizations.of(context).home_post_action_share,
    );
  }

  /// The full timestamp line under the post row, for a post or a repost.
  DabblerPostDetail _postDetail(Post post) => DabblerPostDetail(
    timestamp: _fullTimestamp(post.createdAt),
    editedLabel: post.isEdited
        ? AppLocalizations.of(context).post_detail_edited
        : null,
    visibilityLabel: _visibilityLabel(post.visibility),
    visibilityIcon: _visibilityIcon(post.visibility),
  );

  // ── Comments section ─────────────────────────────────────────────────────────

  Widget _buildCommentsSection(
    AsyncValue<List<PostComment>> commentsAsync,
    String? myProfileId,
    int replyCount, {
    bool showHeader = true,
  }) {
    return commentsAsync.when(
      skipError: isConnectionError(commentsAsync.error),
      loading: () => const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: DabblerSpacing.space10),
          child: Center(child: DabblerSpinner()),
        ),
      ),
      error: (e, _) => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: DabblerSpacing.space6,
          ),
          child: LoadError(
            error: e,
            title: AppLocalizations.of(context).post_detail_replies_failed,
            size: DabblerEmptyStateSize.inline,
            onRetry: () => ref.invalidate(postCommentsProvider(widget.postId)),
          ),
        ),
      ),
      data: (comments) {
        if (comments.isEmpty) {
          return SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: DabblerEmptyState(
                size: DabblerEmptyStateSize.plain,
                icon: 'message-text',
                title: AppLocalizations.of(context).post_detail_no_replies,
                text: AppLocalizations.of(context).post_detail_first_reply,
              ),
            ),
          );
        }

        final topLevel = <PostComment>[];
        final children = <String, List<PostComment>>{};
        for (final c in comments) {
          if (c.parentCommentId == null) {
            topLevel.add(c);
          } else {
            children.putIfAbsent(c.parentCommentId!, () => []).add(c);
          }
        }

        Widget row(
          PostComment c, {
          required PostComment thread,
          bool reply = false,
          int kids = 0,
        }) => _commentRow(
          c,
          reply: reply,
          repliesLabel: kids == 0
              ? null
              : (_collapsed.contains(c.id)
                    ? AppLocalizations.of(context).post_detail_view_replies
                    : AppLocalizations.of(context).post_detail_hide_replies),
          onToggleReplies: () => setState(() {
            if (!_collapsed.remove(c.id)) _collapsed.add(c.id);
          }),
          onReply: () => setState(() {
            _replyingTo = thread;
            _commentFocusNode.requestFocus();
          }),
          onLongPress: () => _showCommentMenu(c, myProfileId),
        );

        return SliverPadding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: DabblerSpacing.space6,
          ),
          sliver: SliverMainAxisGroup(
            slivers: [
              if (topLevel.isNotEmpty && showHeader)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(
                      top: DabblerSpacing.space5,
                      bottom: DabblerSpacing.space1,
                    ),
                    child: DabblerText(
                      AppLocalizations.of(
                        context,
                      ).post_detail_replies_count(replyCount),
                      style: DabblerType.footnote,
                      weight: DabblerTextWeight.semibold,
                    ),
                  ),
                ),
              SliverList.builder(
                itemCount: topLevel.length,
                itemBuilder: (context, i) {
                  final parent = topLevel[i];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      row(
                        parent,
                        thread: parent,
                        kids: (children[parent.id] ?? const []).length,
                      ),
                      if (!_collapsed.contains(parent.id))
                        for (final r
                            in children[parent.id] ?? const <PostComment>[])
                          row(r, thread: parent, reply: true),
                      if (i != topLevel.length - 1) const DabblerDivider(),
                    ],
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  /// One reply, on [DabblerCommentRow]. Replies to a reply nest one level
  /// and carry no Reply action, as before.
  Widget _commentRow(
    PostComment c, {
    required bool reply,
    required VoidCallback onReply,
    required VoidCallback onLongPress,
    String? repliesLabel,
    VoidCallback? onToggleReplies,
  }) {
    final name = (c.authorDisplayName ?? '').trim();
    final displayName = name.isEmpty
        ? AppLocalizations.of(context).post_detail_anonymous
        : name;
    final colors = DabblerColors.of(context);

    Widget media(String url, {bool gif = false}) => DabblerImage(
      url: url,
      aspectRatio: 16 / 9,
      radius: DabblerRadius.lgAll,
      overlay: gif ? const DabblerBadge(label: 'GIF') : null,
    );

    final attachments = <Widget>[
      if (c.imageUrl != null) media(c.imageUrl!),
      if (c.gifUrl != null) media(c.gifUrl!, gif: true),
      if (c.locationName != null)
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            DabblerIcon(
              'location',
              size: DabblerSizing.iconXs,
              color: colors.brandPrimary,
            ),
            const SizedBox(width: DabblerSpacing.space1),
            Flexible(
              child: DabblerText(
                c.locationName!,
                overflow: TextOverflow.ellipsis,
                style: DabblerType.caption1,
                tone: DabblerTextTone.brand,
                weight: DabblerTextWeight.semibold,
              ),
            ),
          ],
        ),
    ];

    return DabblerCommentRow(
      name: displayName,
      seed: displayName,
      imageUrl: avatarImageUrl(c.authorAvatarUrl),
      time: homeRelativeTime(c.createdAt),
      body: c.body,
      depth: reply ? 1 : 0,
      showLike: false,
      divider: false,
      attachments: attachments.isEmpty ? null : attachments,
      onLongPress: onLongPress,
      onMore: onLongPress,
      replyLabel: AppLocalizations.of(context).post_detail_reply,
      moreLabel: AppLocalizations.of(context).post_detail_more,
      repliesLabel: repliesLabel,
      onViewReplies: onToggleReplies,
      onReply: reply ? null : onReply,
      onAuthorTap: name.isEmpty
          ? null
          : () => _openProfile(
              authorUserId: c.authorUserId,
              authorProfileId: c.authorProfileId,
            ),
    );
  }

  // ── Comment input bar ────────────────────────────────────────────────────────

  Widget _buildCommentBar(String postId) {
    final hasVisual = _attachedImageUrl != null || _attachedGifUrl != null;
    final canAttach = !hasVisual && !_isUploading;
    final replyName = (_replyingTo?.authorDisplayName ?? '').trim();
    final showAttachments = hasVisual || _attachedPlace != null || _isUploading;
    final composing = _composing;

    return DabblerReplyComposer(
      controller: _commentController,
      focusNode: _commentFocusNode,
      placeholder: _replyingTo != null
          ? AppLocalizations.of(context).post_detail_reply_to_hint
          : AppLocalizations.of(context).post_detail_reply_hint,
      replyingTo: _replyingTo == null
          ? null
          : (replyName.isEmpty
                ? AppLocalizations.of(context).post_detail_anonymous
                : replyName),
      onCancelReply: () => setState(() => _replyingTo = null),
      sending: _isSending,
      // Text or an attached image/GIF makes a reply sendable, as before.
      canSendEmpty: _hasText,
      sendLabel: AppLocalizations.of(context).post_detail_send_reply,
      replyingToLabel: AppLocalizations.of(context).post_detail_replying_to,
      cancelReplyLabel: AppLocalizations.of(context).post_detail_cancel_reply,
      replyLabel: AppLocalizations.of(context).post_detail_reply,
      composing: composing,
      multiline: composing,
      onSend: (_) => _submitComment(postId),
      attachActions: [
        DabblerReplyComposerAction(
          icon: 'gallery',
          label: AppLocalizations.of(context).post_detail_add_image,
          onTap: canAttach ? () => _pickImage(ImageSource.gallery) : null,
        ),
        DabblerReplyComposerAction(
          icon: 'location',
          label: AppLocalizations.of(context).post_detail_add_location,
          onTap: _pickLocation,
          active: _attachedPlace != null,
        ),
      ],
      attachments: showAttachments ? _buildAttachmentRow() : null,
    );
  }

  Widget _buildAttachmentRow() {
    return DabblerRailArrows(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(
                end: DabblerSpacing.space2,
              ),
              child: DabblerAttachmentAddTile(
                semanticLabel: AppLocalizations.of(context).post_detail_add,
                label: AppLocalizations.of(context).post_detail_add,
                onTap: _isUploading
                    ? null
                    : () => _pickImage(ImageSource.gallery),
              ),
            ),
            if (_isUploading)
              const SizedBox(
                width: DabblerSizing.thumbnail,
                height: DabblerSizing.thumbnail,
                child: Center(
                  child: DabblerSpinner(size: DabblerSpinnerSize.sm),
                ),
              ),
            if (_attachedImageUrl != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  end: DabblerSpacing.space2,
                ),
                child: DabblerAttachmentChip(
                  thumbnail: DabblerImage(url: _attachedImageUrl),
                  thumbnailSize: 60,
                  borderRadius: DabblerRadius.mdAll,
                  semanticLabel: AppLocalizations.of(context).post_detail_image,
                  removeLabel: AppLocalizations.of(
                    context,
                  ).post_detail_remove_image,
                  onRemove: () => setState(() {
                    _attachedImageUrl = null;
                    _onTextChanged();
                  }),
                ),
              ),
            if (_attachedGifUrl != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  end: DabblerSpacing.space2,
                ),
                child: DabblerAttachmentChip(
                  thumbnail: DabblerImage(
                    url: _attachedGifUrl,
                    overlay: const DabblerBadge(label: 'GIF'),
                  ),
                  size: const Size(80, 60),
                  borderRadius: DabblerRadius.mdAll,
                  semanticLabel: 'GIF',
                  removeLabel: AppLocalizations.of(
                    context,
                  ).post_detail_remove_gif,
                  onRemove: () => setState(() {
                    _attachedGifUrl = null;
                    _onTextChanged();
                  }),
                ),
              ),
            if (_attachedPlace != null)
              DabblerAttachmentChip(
                icon: 'location',
                label: _attachedPlace!.name,
                removeLabel: AppLocalizations.of(
                  context,
                ).post_detail_remove_location,
                onRemove: () => setState(() => _attachedPlace = null),
              ),
          ],
        ),
      ),
    );
  }
}
