import 'package:dabbler/widgets/load_error.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

import 'package:dabbler/l10n/app_localizations.dart';

import 'package:dabbler/core/utils/search_query_parser.dart';
import 'package:dabbler/data/models/profile.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_parts.dart'
    show ListingCards, listingCardRows;
import 'package:dabbler/features/social/presentation/providers/search_providers.dart';
import 'package:dabbler/features/social/presentation/widgets/search_cards.dart';

const EdgeInsetsDirectional _gutter = EdgeInsetsDirectional.fromSTEB(
  DabblerSpacing.space6,
  DabblerSpacing.space5,
  DabblerSpacing.space6,
  DabblerSpacing.space10,
);

/// The results area: the sectioned overview for [SearchMode.all]
/// (`Search_results`), or one section as a full list (`View_all_*`).
class SearchResultsView extends StatelessWidget {
  const SearchResultsView({
    super.key,
    required this.state,
    required this.mode,
    required this.onViewAll,
    required this.onProfileTap,
    required this.onRetry,
  });

  final SearchState state;
  final SearchMode mode;
  final ValueChanged<SearchMode> onViewAll;
  final ValueChanged<Profile> onProfileTap;

  /// Runs the failed search again (KAN-606).
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    // KAN-606: the localized failure, never the raw error, with Retry.
    if (state.error != null && !state.hasResults) {
      final l10n = AppLocalizations.of(context);
      return Center(
        child: LoadError(
          error: state.error,
          title: l10n.composer_search_failed,
          retryLabel: l10n.feed_retry,
          onRetry: onRetry,
        ),
      );
    }
    if (!state.hasResults && !state.isLoading) {
      return Center(
        child: DabblerEmptyState(
          icon: 'search-normal',
          title: AppLocalizations.of(
            context,
          ).sfx_no_results_for('\u2066${state.query}\u2069'),
          size: DabblerEmptyStateSize.page,
        ),
      );
    }
    if (!state.hasResults) {
      return ListView(
        padding: _gutter,
        children: const [
          ListingCards(
            gap: DabblerSpacing.space3,
            cards: [DabblerSkeleton.card(), DabblerSkeleton.text()],
          ),
        ],
      );
    }
    return mode == SearchMode.all
        ? _Overview(
            state: state,
            onViewAll: onViewAll,
            onProfileTap: onProfileTap,
          )
        : _FullList(state: state, mode: mode, onProfileTap: onProfileTap);
  }
}

String _modeLabel(AppLocalizations l10n, SearchMode mode) => switch (mode) {
  SearchMode.profiles => l10n.sfx_people,
  SearchMode.hashtags => l10n.sfx_hashtags,
  SearchMode.games => l10n.sfx_events,
  SearchMode.venues => l10n.sfx_venues,
  SearchMode.posts => l10n.sfx_posts,
  SearchMode.comments => l10n.sfx_comments,
  SearchMode.meetups => l10n.sfx_events,
  SearchMode.all => '',
};

class _Overview extends StatelessWidget {
  const _Overview({
    required this.state,
    required this.onViewAll,
    required this.onProfileTap,
  });

  final SearchState state;
  final ValueChanged<SearchMode> onViewAll;
  final ValueChanged<Profile> onProfileTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final b = state.bundle;
    final q = state.query;

    Widget section(
      String title,
      String icon,
      SearchMode mode,
      Widget content,
    ) => DabblerSection(
      compact: true,
      icon: icon,
      title: title,
      action: DabblerTextLink(
        label: l10n.sfx_view_all,
        underline: false,
        trailingIcon: 'arrow-circle-right',
        onPressed: () => onViewAll(mode),
      ),
      children: [content],
    );

    Widget stack(List<Widget> cards) =>
        ListingCards(gap: DabblerSpacing.space3, cards: cards);

    return ListView(
      padding: _gutter,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DabblerSpacing.space8,
          children: [
            DabblerCard(
              variant: DabblerCardVariant.outlined,
              radius: DabblerRadius.lg,
              padding: const EdgeInsets.symmetric(
                horizontal: DabblerSpacing.space5,
                vertical: DabblerSpacing.space4,
              ),
              child: Row(
                spacing: DabblerSpacing.space3,
                children: [
                  const DabblerIcon(
                    'search-normal',
                    size: DabblerSizing.iconXs,
                  ),
                  Expanded(
                    child: DabblerText.rich(
                      [
                        DabblerTextSpan('${l10n.sfx_showing_results_for} '),
                        DabblerTextSpan(
                          '\u2066"$q"\u2069',
                          tone: DabblerTextTone.brand,
                          weight: DabblerTextWeight.semibold,
                        ),
                      ],
                      style: DabblerType.footnote,
                      tone: DabblerTextTone.secondary,
                    ),
                  ),
                  DabblerText(
                    '\u2066~${b.totalCount}\u2069',
                    style: DabblerType.footnote,
                    weight: DabblerTextWeight.semibold,
                  ),
                ],
              ),
            ),
            if (b.profiles.isNotEmpty)
              section(
                l10n.sfx_people,
                'people',
                SearchMode.profiles,
                DabblerRailArrows(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: DabblerSpacing.space3,
                        children: [
                          for (final p in b.profiles.take(8))
                            SearchPersonCard(
                              profile: p,
                              query: q,
                              onTap: () => onProfileTap(p),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            if (b.hashtags.isNotEmpty)
              section(
                l10n.sfx_hashtags,
                'hashtag',
                SearchMode.hashtags,
                Wrap(
                  spacing: DabblerSpacing.space3,
                  runSpacing: DabblerSpacing.space3,
                  children: [
                    for (final h in b.hashtags.take(8))
                      SearchHashtagCard(hashtag: h, query: q),
                  ],
                ),
              ),
            if (b.games.isNotEmpty)
              section(
                l10n.sfx_games,
                'game',
                SearchMode.games,
                stack([
                  for (final g in b.games.take(3))
                    SearchGameCard(game: g, query: q),
                ]),
              ),
            if (b.venues.isNotEmpty)
              section(
                l10n.sfx_venues,
                'buildings',
                SearchMode.venues,
                stack([
                  for (final v in b.venues.take(8))
                    SearchVenueCard(venue: v, query: q),
                ]),
              ),
            if (b.posts.isNotEmpty)
              section(
                l10n.sfx_posts,
                'message-text',
                SearchMode.posts,
                // Text posts read in one column (`WEB-LAYOUT.md` §3, type 1).
                _ReadingColumn(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: DabblerSpacing.space3,
                    children: [
                      for (final p in b.posts.take(3))
                        SearchPostCard(post: p, query: q),
                    ],
                  ),
                ),
              ),
            if (b.comments.isNotEmpty)
              section(
                l10n.sfx_comments,
                'sms',
                SearchMode.comments,
                stack([
                  for (final c in b.comments.take(3))
                    SearchCommentCard(comment: c, query: q),
                ]),
              ),
            if (b.meetups.isNotEmpty)
              section(
                l10n.sfx_meetups,
                'calendar',
                SearchMode.meetups,
                stack([
                  for (final m in b.meetups.take(3))
                    SearchMeetupCard(meetup: m, query: q),
                ]),
              ),
          ],
        ),
      ],
    );
  }
}

class _FullList extends StatelessWidget {
  const _FullList({
    required this.state,
    required this.mode,
    required this.onProfileTap,
  });

  final SearchState state;
  final SearchMode mode;
  final ValueChanged<Profile> onProfileTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final b = state.bundle;
    final q = state.query;
    final List<Widget> rows = switch (mode) {
      SearchMode.profiles => [
        for (final p in b.profiles)
          SearchPersonRow(profile: p, query: q, onTap: () => onProfileTap(p)),
      ],
      SearchMode.hashtags => [
        for (final h in b.hashtags) SearchHashtagGridCard(hashtag: h, query: q),
      ],
      SearchMode.games || SearchMode.meetups => [
        for (final g in b.games) SearchGameEventCard(game: g, query: q),
        for (final m in b.meetups) SearchMeetupEventCard(meetup: m, query: q),
      ],
      SearchMode.venues => [
        for (final v in b.venues) SearchVenueCard(venue: v, query: q),
      ],
      SearchMode.posts => [
        for (final p in b.posts) SearchPostRow(post: p, query: q),
      ],
      SearchMode.comments => [
        for (final c in b.comments) SearchCommentCard(comment: c, query: q),
      ],
      SearchMode.all => const [],
    };
    final label = _modeLabel(l10n, mode);
    if (rows.isEmpty) {
      return Center(
        child: DabblerEmptyState(
          icon: 'search-normal',
          title: l10n.sfx_none_found(label),
        ),
      );
    }
    // People and posts are rows of text, not cards: one readable column.
    final plain = mode == SearchMode.profiles || mode == SearchMode.posts;
    final list = ListView(
      padding: _gutter,
      children: [
        DabblerText(
          // KAN-1074 D15: LRMs, not U+2066/U+2069 isolates, which the web
          // font drew as a stray glyph beside the count.
          l10n.sfx_list_header(
            rows.length,
            label.toLowerCase(),
            '\u200E$q\u200E',
          ),
          style: DabblerType.footnote,
          tone: DabblerTextTone.secondary,
        ),
        const SizedBox(height: DabblerSpacing.space5),
        if (plain)
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows)
        else if (mode == SearchMode.hashtags)
          // Two in a row on a phone already.
          DabblerCardGridBuilder(
            gutter: 0,
            gap: DabblerSpacing.space3,
            builder: (context, columns) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: listingCardRows(
                columns: columns < 2 ? 2 : columns,
                cards: rows,
                gap: DabblerSpacing.space3,
              ),
            ),
          )
        else
          ListingCards(gap: DabblerSpacing.space3, cards: rows),
      ],
    );
    return plain ? _ReadingColumn(child: list) : list;
  }
}

/// [child] no wider than a feed's column, at the start of the page.
class _ReadingColumn extends StatelessWidget {
  const _ReadingColumn({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.topStart,
    child: ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: DabblerPageLayout.contentWidthOf(
          DabblerWindowSize.of(context),
          DabblerPageType.feed,
        ),
      ),
      child: child,
    ),
  );
}
