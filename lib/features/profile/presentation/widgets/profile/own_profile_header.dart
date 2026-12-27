import 'package:dabbler/core/utils/avatar_url_resolver.dart';
import 'package:dabbler/data/models/profile/user_profile.dart';
import 'package:dabbler/features/location/presentation/city_name.dart';
import 'package:dabbler/features/profile/utils/persona_label.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show Bidi;

/// What a counter knows: a figure, nothing yet, or a failed read. Loading and
/// failed both draw a dash, never a zero (KAN-688); only failed offers retry.
enum ProfileCounterState { data, loading, failed }

/// The Profiles design's identity block: the brand-tint band holding the
/// avatar, display-face name, handle, persona and city badges, bio and the
/// counters row. It owns no data and no navigation.
class OwnProfileHeader extends StatelessWidget {
  const OwnProfileHeader({
    super.key,
    required this.profile,
    required this.posts,
    required this.following,
    required this.followers,
    this.onFollowing,
    this.onFollowers,
    this.onPosts,
    this.sportsCount,
    this.sportsLabel,
    this.actions,
    this.mutuals,
    this.showPersonaBadge = true,
    this.postsFailed = false,
    this.onRetryPosts,
    this.followersState = ProfileCounterState.data,
    this.followingState = ProfileCounterState.data,
    this.postsState = ProfileCounterState.data,
    this.onRetryCounts,
    this.onCopyLink,
    this.linkCopied = false,
    this.partner = false,
  });

  /// The Partner frames' counter labels (KAN-1115), which differ from the
  /// other personas' in Arabic.
  final bool partner;

  final UserProfile? profile;
  final int posts;
  final int following;
  final int followers;
  final VoidCallback? onFollowing;
  final VoidCallback? onFollowers;
  final VoidCallback? onPosts;

  /// When set, the third counter counts sports (the frames' socialiser and
  /// seen-by-another-user rows) instead of posts, captioned [sportsLabel].
  final int? sportsCount;
  final String? sportsLabel;

  /// The action row under the counters (Follow / Message on another user's
  /// profile); null on the own profile, which the design draws without one.
  final Widget? actions;

  /// A Contributor shows no persona badge.
  final bool showPersonaBadge;

  /// The posts fetch failed: the counter reads as an error with a retry,
  /// never a zero.
  final bool postsFailed;
  final VoidCallback? onRetryPosts;

  /// The visitor's typed counters (KAN-688). The owner leaves them at
  /// [ProfileCounterState.data] and keeps its own [postsFailed] path.
  final ProfileCounterState followersState;
  final ProfileCounterState followingState;
  final ProfileCounterState postsState;

  /// Re-reads whichever counter failed.
  final VoidCallback? onRetryCounts;

  /// The copy-link pill beside the handle (`Profiles.dc.html` lines 91-98).
  /// Null hides it.
  final VoidCallback? onCopyLink;

  /// The pill's confirmed state: tick and "Link copied" on the success tint.
  final bool linkCopied;

  /// Drawn under [actions], with its own top gap (the visitor's mutuals row).
  final Widget? mutuals;

  static const ValueKey<String> copyLinkKey = ValueKey<String>(
    'profile-copy-link',
  );

  Widget _counter({
    required ProfileCounterState state,
    required String value,
    required String label,
    required String retryLabel,
    VoidCallback? onTap,
  }) => switch (state) {
    ProfileCounterState.data => DabblerCounterLink(
      metrics: DabblerFeedMetrics.drawn,
      value: value,
      label: label,
      onTap: onTap,
    ),
    ProfileCounterState.loading => DabblerCounterLink(
      metrics: DabblerFeedMetrics.drawn,
      value: '\u2014',
      label: label,
    ),
    ProfileCounterState.failed => DabblerCounterLink(
      metrics: DabblerFeedMetrics.drawn,
      value: '\u2014',
      label: retryLabel,
      onTap: onRetryCounts,
    ),
  };

  String _followersLabel(AppLocalizations l10n) => partner
      ? l10n.profile_partner_followers(followers)
      : l10n.profile_follower_count(followers);

  String _postsLabel(AppLocalizations l10n) => partner
      ? l10n.profile_partner_posts(posts)
      : l10n.profile_post_count(posts);

  static String personaIcon(String? persona) =>
      switch (persona?.toLowerCase()) {
        'player' => 'activity',
        'organiser' => 'calendar',
        'host' || 'partner' => 'location',
        _ => 'people',
      };

  /// The persona badge's glyph in the identity block: the Profiles frames
  /// draw the organiser badge with `people`, where the switch sheet uses the
  /// calendar ([personaIcon]).
  static String badgeIcon(String? persona) =>
      persona?.toLowerCase() == 'organiser' ? 'people' : personaIcon(persona);

  /// The name steps down with its length, as the Profiles frame does: up to
  /// 14 characters 22/28, up to 20 characters 19/25, longer 17/22.
  static DabblerTypeStyle nameStyle(String name) => name.length <= 14
      ? DabblerType.title2
      : name.length <= 20
      ? DabblerType.displayNameMid
      : DabblerType.displayNameSmall;

  /// The direction (and so the display face) [name] is set in: right to left
  /// when it holds an Arabic letter, else left to right.
  static TextDirection nameDirection(String name) =>
      Bidi.hasAnyRtl(name) ? TextDirection.rtl : TextDirection.ltr;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final UserProfile? p = profile;
    final String name = p?.getDisplayName() ?? '';
    final String? username = p?.username;
    final String? persona = p?.personaType;
    final String? city = p?.city?.trim();
    final String? bio = p?.bio;

    final bool hasBadge =
        showPersonaBadge && persona != null && persona.isNotEmpty;
    final bool hasCity = city != null && city.isNotEmpty;

    return DabblerSurface.brandTintBleed(
      child: Padding(
        // The frame's 12 / 18 / 21. The counters are 45 tall touch targets
        // (the frame's are 21), so the 12 above, the 12 before the actions
        // and the bottom padding give up the 12 the target adds each side.
        padding: EdgeInsetsDirectional.fromSTEB(
          DabblerSpacing.space6,
          DabblerSpacing.space4,
          DabblerSpacing.space6,
          actions == null ? DabblerSpacing.space3 : DabblerSpacing.space7,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                DabblerAvatar(
                  seed: name.isNotEmpty ? name : 'User',
                  imageUrl: avatarImageUrl(p?.avatarUrl),
                  size: DabblerAvatarSize.lg,
                ),
                const DabblerGap.h(DabblerSpacing.space5),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      // KAN-1101: the display face follows the name's own
                      // script, not the page's: Wingx has no Latin glyphs
                      // and Gloock no Arabic ones, so the page direction
                      // alone drops a Latin name in Arabic to a system face.
                      Directionality(
                        textDirection: name.isEmpty
                            ? Directionality.of(context)
                            : nameDirection(name),
                        child: DabblerText(
                          name.isNotEmpty
                              ? name
                              : l10n.profile_complete_your_profile,
                          style: nameStyle(name),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (username != null && username.isNotEmpty) ...<Widget>[
                        const DabblerGap.v(DabblerSpacing.space1),
                        Row(
                          children: <Widget>[
                            Flexible(
                              child: DabblerText(
                                '\u200E@$username',
                                style: DabblerType.smallTight,
                                tone: DabblerTextTone.tertiary,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (onCopyLink != null) ...<Widget>[
                              const DabblerGap.h(DabblerSpacing.space2),
                              DabblerProfilePill.link(
                                key: copyLinkKey,
                                semanticLabel: l10n.post_detail_copy_link,
                                copied: linkCopied,
                                copiedLabel: l10n.sfx_link_copied,
                                onTap: onCopyLink,
                              ),
                            ],
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            if (hasBadge || hasCity) ...<Widget>[
              const DabblerGap.v(DabblerSpacing.space4),
              Wrap(
                spacing: DabblerSpacing.space2,
                runSpacing: DabblerSpacing.space2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  if (hasBadge)
                    DabblerBadge(
                      label: personaLabel(context, persona),
                      comfortable: true,
                      icon: DabblerIcon(
                        badgeIcon(persona),
                        weight: DabblerIconWeight.bold,
                        size: DabblerSizing.iconXs,
                      ),
                    ),
                  if (hasCity)
                    DabblerProfilePill.place(
                      label: localizedCityName(l10n, city),
                    ),
                ],
              ),
            ],
            // The "Add a short bio" prompt is the owner's; a visitor
            // (the header carries [actions]) sees nothing for an empty bio.
            if ((bio != null && bio.isNotEmpty) || actions == null) ...<Widget>[
              const DabblerGap.v(DabblerSpacing.space4),
              DabblerText(
                bio != null && bio.isNotEmpty
                    ? bio
                    : l10n.profile_bio_placeholder,
                style: DabblerType.copy,
                tone: DabblerTextTone.secondary,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            Wrap(
              spacing: DabblerSpacing.space6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                _counter(
                  state: followersState,
                  value: '$followers',
                  label: _followersLabel(l10n),
                  retryLabel: l10n.feed_retry,
                  onTap: onFollowers,
                ),
                _counter(
                  state: followingState,
                  value: '$following',
                  label: partner
                      ? l10n.profile_partner_following
                      : l10n.profile_following_label,
                  retryLabel: l10n.feed_retry,
                  onTap: onFollowing,
                ),
                if (sportsCount != null)
                  DabblerCounterLink(
                    metrics: DabblerFeedMetrics.drawn,
                    value: '$sportsCount',
                    label: sportsLabel ?? l10n.profile_section_sports,
                  )
                else if (postsState != ProfileCounterState.data)
                  _counter(
                    state: postsState,
                    value: '$posts',
                    label: _postsLabel(l10n),
                    retryLabel: l10n.feed_retry,
                  )
                else if (postsFailed)
                  DabblerCounterLink(
                    metrics: DabblerFeedMetrics.drawn,
                    value: '\u2014',
                    label: l10n.feed_retry,
                    onTap: onRetryPosts,
                  )
                else
                  DabblerCounterLink(
                    metrics: DabblerFeedMetrics.drawn,
                    value: '$posts',
                    label: _postsLabel(l10n),
                    onTap: onPosts,
                  ),
              ],
            ),
            if (actions != null) ...<Widget>[actions!, ?mutuals],
          ],
        ),
      ),
    );
  }
}
