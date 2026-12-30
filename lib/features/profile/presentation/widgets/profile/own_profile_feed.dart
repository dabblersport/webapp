import 'package:dabbler/core/errors/error_text.dart';
import 'package:dabbler/widgets/load_error.dart';
import 'package:dabbler/core/feed/post_layout_resolver.dart';
import 'package:dabbler/data/models/social/post.dart';
import 'package:dabbler/features/social/presentation/widgets/public_activity_card.dart';
import 'package:dabbler/features/social/providers/post_providers.dart'
    show
        userPostsProvider,
        userLikedPostsProvider,
        userCommentedPostsProvider,
        userRepostedPostsProvider;
import 'package:dabbler/features/social/providers/public_activity_providers.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The profile's feed: the five tabs and the posts, replies, likes, reposts
/// and activity of [profileId], each with the design's empty state
/// (`Profiles.dc.html` FEED_EMPTY). [own] adds the empty states' second line,
/// which speaks to the owner.
class OwnProfileFeed extends ConsumerStatefulWidget {
  const OwnProfileFeed({
    super.key,
    required this.profileId,
    this.own = false,
    this.partner = false,
    this.tab,
  });

  final String profileId;

  /// The signed-in user's own profile.
  final bool own;

  /// The Partner frames' tab and empty-state wording (KAN-1115), which
  /// differs from the other personas' in Arabic.
  final bool partner;

  /// The open tab, held by the page so it survives the page being laid out
  /// anew at another window size. Null keeps it here.
  final ValueNotifier<int>? tab;

  @override
  ConsumerState<OwnProfileFeed> createState() => _OwnProfileFeedState();
}

class _OwnProfileFeedState extends ConsumerState<OwnProfileFeed> {
  late int _tab = widget.tab?.value ?? 0;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        DabblerTabs(
          variant: DabblerTabsVariant.feed,
          strongLabels: true,
          mutedInactive: true,
          scrollable: true,
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: DabblerSpacing.space6,
          ),
          value: '$_tab',
          onChanged: (String id) => setState(() {
            _tab = int.parse(id);
            widget.tab?.value = _tab;
          }),
          items: <DabblerTabItem>[
            DabblerTabItem(
              id: '0',
              label: widget.partner
                  ? l10n.profile_partner_tab_posts
                  : l10n.profile_tab_posts,
            ),
            DabblerTabItem(
              id: '1',
              label: widget.partner
                  ? l10n.profile_partner_tab_replies
                  : l10n.profile_tab_replies,
            ),
            DabblerTabItem(
              id: '2',
              label: widget.partner
                  ? l10n.profile_partner_tab_liked
                  : l10n.profile_tab_liked,
            ),
            DabblerTabItem(
              id: '3',
              label: widget.partner
                  ? l10n.profile_partner_tab_reposts
                  : l10n.profile_tab_reposts,
            ),
            DabblerTabItem(id: '4', label: l10n.profile_tab_activity),
          ],
        ),
        _content(l10n),
      ],
    );
  }

  Widget _content(AppLocalizations l10n) {
    final String id = widget.profileId;
    final ({String profileId, int page}) key = (profileId: id, page: 0);
    switch (_tab) {
      case 1:
        return _posts(
          ref.watch(userCommentedPostsProvider(key)),
          () => ref.invalidate(userCommentedPostsProvider(key)),
          l10n.profile_empty_no_replies,
          l10n.profile_empty_replies_sub,
        );
      case 2:
        return _posts(
          ref.watch(userLikedPostsProvider(key)),
          () => ref.invalidate(userLikedPostsProvider(key)),
          l10n.profile_empty_no_liked,
          l10n.profile_empty_liked_sub,
        );
      case 3:
        return _posts(
          ref.watch(userRepostedPostsProvider(key)),
          () => ref.invalidate(userRepostedPostsProvider(key)),
          l10n.profile_empty_no_reposts,
          l10n.profile_empty_reposts_sub,
        );
      case 4:
        return _activity(l10n);
      default:
        return _posts(
          ref.watch(userPostsProvider(key)),
          () => ref.invalidate(userPostsProvider(key)),
          widget.partner
              ? l10n.profile_partner_no_posts
              : l10n.profile_empty_no_posts,
          widget.partner
              ? l10n.profile_partner_no_posts_sub
              : l10n.profile_empty_posts_sub,
        );
    }
  }

  Widget _activity(AppLocalizations l10n) {
    final PublicActivitiesState state = ref.watch(
      userActivitiesProvider(widget.profileId),
    );
    if (state.isLoading && state.activities.isEmpty) {
      return const _Loading();
    }
    if (state.activities.isEmpty && state.error != null) {
      return _failed(
        state.error!,
        l10n.act_error_title,
        ref.read(userActivitiesProvider(widget.profileId).notifier).load,
      );
    }
    if (state.activities.isEmpty) {
      return _empty(
        l10n.profile_empty_no_activity,
        l10n.profile_empty_activity_sub,
      );
    }
    return Padding(
      padding: DabblerInsets.feedScreen,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          for (final activity in state.activities)
            PublicActivityCard(activity: activity),
        ],
      ),
    );
  }

  Widget _failed(Object error, String title, VoidCallback onRetry) => Padding(
    padding: const EdgeInsets.all(DabblerSpacing.space6),
    child: LoadError(
      error: error,
      title: title,
      size: DabblerEmptyStateSize.inline,
      onRetry: onRetry,
    ),
  );

  Widget _empty(String title, String sub) =>
      _Empty(title, sub: widget.own ? sub : null);

  Widget _posts(
    AsyncValue<List<Post>> async,
    VoidCallback onRetry,
    String empty,
    String sub,
  ) {
    return async.when(
      // Posts already on screen stay when a refresh cannot reach the server.
      skipError: isConnectionError(async.error),
      data: (List<Post> posts) {
        if (posts.isEmpty) return _empty(empty, sub);
        return Padding(
          padding: DabblerInsets.feedScreen,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (final Post post in posts) resolvePostLayout(post),
            ],
          ),
        );
      },
      loading: () => const _Loading(),
      error: (e, _) => _failed(
        e,
        AppLocalizations.of(context).profile_error_failed_load_posts,
        onRetry,
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(DabblerSpacing.space11),
    child: Center(child: DabblerSpinner()),
  );
}

class _Empty extends StatelessWidget {
  const _Empty(this.title, {this.sub});

  final String title;
  final String? sub;

  @override
  Widget build(BuildContext context) => DabblerEmptyState(
    icon: 'document-text',
    title: title,
    text: sub,
    size: DabblerEmptyStateSize.plain,
    feed: true,
    iconColor: DabblerPalette.subtle,
  );
}
