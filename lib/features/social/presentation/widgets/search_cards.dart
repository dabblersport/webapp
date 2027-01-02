import 'package:dabbler/core/utils/sport_short_names.dart';
import 'package:dabbler/core/utils/bidi_isolate.dart';
import 'package:dabbler/core/utils/clock_format.dart';
import 'package:dabbler/core/utils/avatar_url_resolver.dart';
import 'package:dabbler/core/utils/sport_keys.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dabbler/features/profile/presentation/providers/join_eligibility_providers.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:dabbler/features/home/presentation/widgets/home_feed_parts.dart'
    show homeRelativeTime;
import 'package:intl/intl.dart';

import 'package:dabbler/data/models/profile.dart';
import 'package:dabbler/data/models/search/comment_search_result.dart';
import 'package:dabbler/data/models/search/game_search_result.dart';
import 'package:dabbler/data/models/search/hashtag_search_result.dart';
import 'package:dabbler/data/models/search/meetup_search_result.dart';
import 'package:dabbler/data/models/search/post_search_result.dart';
import 'package:dabbler/data/models/search/venue_search_result.dart';
import 'package:dabbler/features/games/presentation/widgets/game_composer_names.dart';
import 'package:dabbler/features/location/providers/area_names_provider.dart';
import 'package:dabbler/utils/constants/route_constants.dart';

/// Strips the search grammar (`@`, `#`, `/g `…) so only the typed words are
/// highlighted.
String searchNeedle(String query) => query
    .trim()
    .replaceAll(RegExp(r'^[@#]'), '')
    .replaceAll(RegExp(r'^/[a-z]\s*'), '')
    .trim();

String _formatWhen(BuildContext context, DateTime dt) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(dt.year, dt.month, dt.day);
  final diff = day.difference(today).inDays;
  final time = plainClock(context, dt);
  final l = AppLocalizations.of(context);
  final locale = l.localeName;
  final label = switch (diff) {
    0 => l.listing_today,
    1 => l.listing_tomorrow,
    > 1 && < 7 => DateFormat('EEE', locale).format(dt),
    // KAN-1102: Western digits, as every other screen shows them.
    _ => DabblerType.toWesternDigits(DateFormat('d MMM', locale).format(dt)),
  };
  return '$label · $time';
}

/// The white result card every result list is drawn on
/// (`Search.dc.html:188-215`): one hairline card, 12 inside.
class SearchResultCard extends StatelessWidget {
  const SearchResultCard({super.key, required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => DabblerCard(
    variant: DabblerCardVariant.white,
    radius: DabblerRadius.lg,
    padding: const EdgeInsets.all(DabblerSpacing.space4),
    onTap: onTap,
    child: child,
  );
}

/// A person: avatar, name with the match highlighted, handle, Follow
/// (`Search.dc.html:238-254`).
class SearchPersonCard extends StatelessWidget {
  const SearchPersonCard({
    super.key,
    required this.profile,
    required this.query,
    required this.onTap,
  });

  final Profile profile;
  final String query;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => DabblerCard(
    variant: DabblerCardVariant.white,
    radius: DabblerRadius.lg,
    width: DabblerSizing.railCardWidth - DabblerSpacing.space6,
    padding: const EdgeInsets.symmetric(
      horizontal: DabblerSpacing.space4,
      vertical: DabblerSpacing.space5,
    ),
    semanticLabel: profile.displayName,
    onTap: onTap,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: DabblerSpacing.space3,
      children: [
        DabblerAvatar(
          seed: profile.id,
          imageUrl: avatarImageUrl(profile.avatarUrl),
          size: DabblerAvatarSize.md,
        ),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DabblerContentDirection(
              text: profile.displayName,
              align: false,
              child: DabblerHighlightedText(
                text: profile.displayName,
                query: searchNeedle(query),
                style: DabblerType.subheadline,
                fontWeight: DabblerHighlightedText.matchWeight,
                maxLines: 1,
              ),
            ),
            DabblerText(
              '\u2066@${profile.username}\u2069',
              style: DabblerType.caption1,
              tone: DabblerTextTone.secondary,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        DabblerButton(
          label: AppLocalizations.of(context).sfx_follow,
          size: DabblerButtonSize.small,
          fullWidth: true,
          onPressed: onTap,
        ),
      ],
    ),
  );
}

/// A person as a list row (`View_all_people`): avatar, highlighted name,
/// handle, Follow.
class SearchPersonRow extends StatelessWidget {
  const SearchPersonRow({
    super.key,
    required this.profile,
    required this.query,
    required this.onTap,
  });

  final Profile profile;
  final String query;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => DabblerInputRow(
    leading: DabblerAvatar(
      seed: profile.id,
      imageUrl: avatarImageUrl(profile.avatarUrl),
      size: DabblerAvatarSize.md,
    ),
    titleSpan: DabblerInputRow.highlightSpan(
      context.isolate(profile.displayName),
      searchNeedle(query),
      DabblerColors.of(context),
    ),
    titleSemibold: true,
    subtitle: '\u2066@${profile.username}\u2069',
    trailing: DabblerButton(
      label: AppLocalizations.of(context).sfx_follow,
      size: DabblerButtonSize.small,
      onPressed: onTap,
    ),
    flat: true,
    onTap: onTap,
  );
}

/// A hashtag as a tappable card (`Search.dc.html:196-203`).
class SearchHashtagCard extends StatelessWidget {
  const SearchHashtagCard({
    super.key,
    required this.hashtag,
    required this.query,
  });

  final HashtagSearchResult hashtag;
  final String query;

  @override
  Widget build(BuildContext context) {
    final colors = DabblerColors.of(context);
    return DabblerTabStop.pressable(
      borderRadius: DabblerRadius.lgAll,
      onTap: () => context.pushNamed(
        RouteNames.hashtagFeed,
        pathParameters: {'slug': hashtag.slug},
        queryParameters: {'postCount': '${hashtag.postCount}'},
      ),
      child: DabblerSurface(
        radius: DabblerRadius.lg,
        borderColor: colors.brandPrimary,
        padding: const EdgeInsets.symmetric(
          horizontal: DabblerSpacing.space5,
          vertical: DabblerSpacing.space4,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DabblerHighlightedText(
              text: '\u2066#${hashtag.slug}\u2069',
              query: searchNeedle(query),
              style: DabblerType.subheadline,
              fontWeight: DabblerHighlightedText.matchWeight,
              maxLines: 1,
            ),
            DabblerText(
              AppLocalizations.of(context).sfx_posts_count(hashtag.postCount),
              style: DabblerType.caption1,
              tone: DabblerTextTone.secondary,
            ),
          ],
        ),
      ),
    );
  }
}

/// A hashtag as a grid card of `View_all_hashtags` (`Search.dc.html`): icon
/// tile, the tag with the match highlighted, the post count. The frame's
/// growth badge, "N today" and Follow have no data or feature in the app.
class SearchHashtagGridCard extends StatelessWidget {
  const SearchHashtagGridCard({
    super.key,
    required this.hashtag,
    required this.query,
  });

  final HashtagSearchResult hashtag;
  final String query;

  @override
  Widget build(BuildContext context) => DabblerCard(
    variant: DabblerCardVariant.white,
    radius: DabblerRadius.lg,
    padding: const EdgeInsetsDirectional.symmetric(
      horizontal: DabblerSpacing.space4,
      vertical: DabblerSpacing.space5,
    ),
    semanticLabel: '\u2066#${hashtag.slug}\u2069',
    onTap: () => context.pushNamed(
      RouteNames.hashtagFeed,
      pathParameters: {'slug': hashtag.slug},
      queryParameters: {'postCount': '${hashtag.postCount}'},
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: DabblerSpacing.space3,
      children: [
        const DabblerIconTile.named(
          'hashtag',
          weight: DabblerIconWeight.bold,
          tone: DabblerIconTileTone.sunken,
          size: DabblerSizing.iconXl,
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DabblerHighlightedText(
              text: '\u2066#${hashtag.slug}\u2069',
              query: searchNeedle(query),
              style: DabblerType.footnote,
              fontWeight: DabblerHighlightedText.matchWeight,
              maxLines: 1,
            ),
            DabblerText(
              AppLocalizations.of(context).sfx_posts_count(hashtag.postCount),
              style: DabblerType.caption1,
              tone: DabblerTextTone.secondary,
            ),
          ],
        ),
      ],
    ),
  );
}

/// A leading tile + a title line + a meta line, with an optional trailing
/// block — the games / venues / meet-ups card (`Search.dc.html:260-293`).
class SearchTileCard extends StatelessWidget {
  const SearchTileCard({
    super.key,
    required this.icon,
    required this.title,
    required this.query,
    this.meta,
    this.trailing,
    this.onTap,
  });

  final String icon;
  final String title;
  final String query;
  final Widget? meta;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => SearchResultCard(
    onTap: onTap,
    child: Row(
      spacing: DabblerSpacing.space4,
      children: [
        DabblerIconTile.named(
          icon,
          weight: DabblerIconWeight.bold,
          tone: DabblerIconTileTone.sunken,
          size: DabblerSizing.resultTile,
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: DabblerSpacing.space1,
            children: [
              DabblerContentDirection(
                text: title,
                align: false,
                child: DabblerHighlightedText(
                  text: title,
                  query: searchNeedle(query),
                  style: DabblerType.subheadline,
                  fontWeight: DabblerHighlightedText.matchWeight,
                  maxLines: 1,
                ),
              ),
              ?meta,
            ],
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

class SearchGameCard extends StatelessWidget {
  const SearchGameCard({super.key, required this.game, required this.query});

  final GameSearchResult game;
  final String query;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final startAt = game.startAt;
    // Whatever the details read did not bring is left out, never guessed.
    final hasSport = game.sportKey != null || game.sportNameEn != null;
    return SearchTileCard(
      icon: 'game',
      title: game.title,
      query: query,
      onTap: () => context.push(RoutePaths.gameDetail(game.id)),
      meta: !hasSport && startAt == null
          ? null
          : Row(
              spacing: DabblerSpacing.space2,
              children: [
                if (hasSport)
                  DabblerBadge(
                    label: sportChipLabel(
                      context,
                      localizedSportName(
                        l,
                        languageCode: Localizations.localeOf(
                          context,
                        ).languageCode,
                        key: game.sportKey,
                        nameEn: game.sportNameEn,
                        nameAr: game.sportNameAr,
                      ),
                      key: game.sportKey,
                    ),
                    tone: DabblerBadgeTone.warning,
                  ),
                if (startAt != null)
                  Expanded(
                    child: DabblerText(
                      _formatWhen(context, startAt),
                      style: DabblerType.caption1,
                      tone: DabblerTextTone.secondary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ),
      trailing: !game.hasSpots
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                DabblerText(
                  '${game.playersIn}/${game.capacity}',
                  style: DabblerType.subheadline,
                  tone: DabblerTextTone.brand,
                  weight: DabblerTextWeight.bold,
                ),
                DabblerText(
                  l.sfx_spots,
                  style: DabblerType.caption2,
                  tone: DabblerTextTone.secondary,
                ),
              ],
            ),
    );
  }
}

/// A venue, by the name and area the Venues list shows for it (KAN-1145):
/// Arabic in Arabic when there is one, else English.
class SearchVenueCard extends ConsumerWidget {
  const SearchVenueCard({super.key, required this.venue, required this.query});

  final VenueSearchResult venue;
  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = Localizations.localeOf(context).languageCode;
    final area =
        watchAreaNames(context, ref).arabic(venue.area) ??
        gameLocalizedName(
          languageCode: lang,
          nameEn: venue.area,
          nameAr: venue.areaAr,
        );
    return SearchTileCard(
      icon: 'buildings',
      title:
          gameLocalizedName(
            languageCode: lang,
            nameEn: venue.name,
            nameAr: venue.nameAr,
          ) ??
          venue.name,
      query: query,
      onTap: () => context.push(RoutePaths.venueDetail(venue.id)),
      meta: area == null || area.trim().isEmpty
          ? null
          : DabblerContentDirection(
              text: area,
              align: false,
              child: DabblerText(
                area,
                style: DabblerType.caption1,
                tone: DabblerTextTone.secondary,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
    );
  }
}

class SearchMeetupCard extends StatelessWidget {
  const SearchMeetupCard({
    super.key,
    required this.meetup,
    required this.query,
  });

  final MeetupSearchResult meetup;
  final String query;

  @override
  Widget build(BuildContext context) => SearchTileCard(
    icon: 'calendar',
    title: meetup.title,
    query: query,
    // KAN-933: the app's own route from the id, never the RPC's route string.
    onTap: () => context.push(RoutePaths.meetupDetail(meetup.id)),
    meta: meetup.startAt == null
        ? null
        : DabblerText(
            _formatWhen(context, meetup.startAt!),
            style: DabblerType.caption1,
            tone: DabblerTextTone.secondary,
          ),
  );
}

class SearchPostCard extends StatelessWidget {
  const SearchPostCard({super.key, required this.post, required this.query});

  final PostSearchResult post;
  final String query;

  @override
  Widget build(BuildContext context) => SearchResultCard(
    onTap: () => context.push('${RoutePaths.socialPostDetail}/${post.id}'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: DabblerSpacing.space2,
      children: [
        Row(
          spacing: DabblerSpacing.space3,
          children: [
            DabblerAvatar(
              seed: post.authorDisplayName ?? post.id,
              size: DabblerAvatarSize.sm,
            ),
            Flexible(
              child: DabblerContentDirection(
                text: post.authorDisplayName,
                align: false,
                child: DabblerText(
                  post.authorDisplayName ?? '',
                  style: DabblerType.subheadline,
                  weight: DabblerTextWeight.semibold,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
        DabblerContentDirection(
          text: post.body,
          child: DabblerHighlightedText(
            text: post.body,
            query: searchNeedle(query),
            style: DabblerType.subheadline,
            maxLines: 3,
          ),
        ),
      ],
    ),
  );
}

/// A post as a flat row of `View_all_posts` (`Search.dc.html`): avatar, author
/// and age on one line, the body with the match highlighted, a hairline under.
class SearchPostRow extends StatelessWidget {
  const SearchPostRow({super.key, required this.post, required this.query});

  final PostSearchResult post;
  final String query;

  @override
  Widget build(BuildContext context) {
    final created = post.createdAt;
    return DabblerTabStop.pressable(
      borderRadius: DabblerRadius.smAll,
      onTap: () => context.push('${RoutePaths.socialPostDetail}/${post.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: DabblerSpacing.space5),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: DabblerSpacing.space4,
            children: [
              DabblerAvatar(
                seed: post.authorDisplayName ?? post.id,
                size: DabblerAvatarSize.sm,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: DabblerSpacing.space2,
                  children: [
                    Row(
                      spacing: DabblerSpacing.space2,
                      children: [
                        Flexible(
                          child: DabblerContentDirection(
                            text: post.authorDisplayName,
                            align: false,
                            child: DabblerText(
                              post.authorDisplayName ?? '',
                              style: DabblerType.footnote,
                              weight: DabblerTextWeight.semibold,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        if (created != null) ...[
                          const DabblerText(
                            '\u00b7',
                            style: DabblerType.caption1,
                            tone: DabblerTextTone.secondary,
                          ),
                          DabblerText(
                            homeRelativeTime(created),
                            style: DabblerType.caption1,
                            tone: DabblerTextTone.secondary,
                          ),
                        ],
                      ],
                    ),
                    DabblerContentDirection(
                      text: post.body,
                      child: DabblerHighlightedText(
                        text: post.body,
                        query: searchNeedle(query),
                        style: DabblerType.subheadline,
                        maxLines: 4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: DabblerSpacing.space5),
          const DabblerDivider(),
        ],
      ),
    );
  }
}

class SearchCommentCard extends StatelessWidget {
  const SearchCommentCard({
    super.key,
    required this.comment,
    required this.query,
  });

  final CommentSearchResult comment;
  final String query;

  @override
  Widget build(BuildContext context) => SearchResultCard(
    onTap: () =>
        context.push('${RoutePaths.socialPostDetail}/${comment.postId}'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: DabblerSpacing.space1,
      children: [
        DabblerContentDirection(
          text: comment.snippet,
          child: DabblerHighlightedText(
            text: comment.snippet,
            query: searchNeedle(query),
            style: DabblerType.subheadline,
            maxLines: 3,
          ),
        ),
        if (comment.postTitle != null)
          Row(
            spacing: DabblerSpacing.space2,
            children: [
              const DabblerIcon('message-text', size: DabblerSizing.iconXs),
              Expanded(
                child: DabblerText(
                  AppLocalizations.of(
                    context,
                  ).sfx_on_post(context.isolate(comment.postTitle)),
                  style: DabblerType.caption1,
                  tone: DabblerTextTone.secondary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
      ],
    ),
  );
}

/// A game as the events row of `View_all_events` (date tile, kind, Join). The
/// card and Join both open the game; a Partner cannot join, so has no Join.
class SearchGameEventCard extends ConsumerWidget {
  const SearchGameEventCard({
    super.key,
    required this.game,
    required this.query,
  });

  final GameSearchResult game;
  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = game.startAt;
    // No date, no date tile: the plain result card.
    if (d == null) return SearchGameCard(game: game, query: query);
    final canJoin = ref.watch(canOfferJoinProvider);
    final ended = game.hasEnded(DateTime.now());
    void open() => context.push(RoutePaths.gameDetail(game.id));
    return DabblerCardEventResult(
      month: DateFormat('MMM').format(d),
      day: DateFormat('d').format(d),
      kind: AppLocalizations.of(context).sfx_kind_game,
      kindIcon: 'game',
      time: _formatWhen(context, d),
      title: context.isolate(game.title),
      query: searchNeedle(query),
      place: game.place == null ? null : context.isolate(game.place),
      meta: game.hasSpots
          ? AppLocalizations.of(
              context,
            ).sfx_spots_meta(game.playersIn!, game.capacity!)
          : null,
      // KAN-1143: a game that ended takes no Join; the game page's own label.
      actionLabel: !canJoin
          ? null
          : ended
          ? AppLocalizations.of(context).gd_status_ended
          : AppLocalizations.of(context).sfx_join,
      onAction: canJoin && !ended ? open : null,
      onTap: open,
    );
  }
}

/// A meet-up as the events row of `View_all_events`; the card opens the
/// meet-up detail. It carries no RSVP action.
class SearchMeetupEventCard extends StatelessWidget {
  const SearchMeetupEventCard({
    super.key,
    required this.meetup,
    required this.query,
  });

  final MeetupSearchResult meetup;
  final String query;

  @override
  Widget build(BuildContext context) {
    final d = meetup.startAt;
    // No date, no date tile: the plain result card.
    if (d == null) return SearchMeetupCard(meetup: meetup, query: query);
    return DabblerCardEventResult(
      month: DateFormat('MMM').format(d),
      day: DateFormat('d').format(d),
      kind: AppLocalizations.of(context).sfx_kind_meetup,
      kindIcon: 'calendar',
      time: _formatWhen(context, d),
      title: context.isolate(meetup.title),
      query: searchNeedle(query),
      onTap: () => context.push(RoutePaths.meetupDetail(meetup.id)),
    );
  }
}
