// KAN-1092: the four empty answers of the Play tab, as the Listings design's
// `Play · empty_all`, `Play · empty_padel`, `Play · empty_swim` and
// `Play · empty_filter` frames draw them:
// - All sports, no filters: a title and the generic "get ready" tips.
// - One sport, no filters: the sport's photo, a Team game / Meetup badge, a
//   "No <sport> games/meetups yet" title and that sport's tips (padel and
//   swimming have their own; every other sport gets the generic set).
// - Any filter on: "No ... with these filters", a Clear filters button and,
//   for a viewer who can create, the tab's create button.

import 'package:dabbler/core/feedback/shell_action_area_host.dart';
import 'package:dabbler/core/utils/sport_background_assets.dart';
import 'package:dabbler/core/utils/sport_keys.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_parts.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

/// Which empty answer Play shows.
enum PlayEmptyKind { all, sport, filtered }

/// The empty answer for a page: [filtered] whenever a filter is on, else
/// [sport] on a sport tab and [all] on the All tab.
PlayEmptyKind playEmptyKind({
  required bool filtersActive,
  required String? sportId,
}) {
  if (filtersActive) return PlayEmptyKind.filtered;
  return sportId == null ? PlayEmptyKind.all : PlayEmptyKind.sport;
}

/// The sport a sport tab's empty answer talks about.
class PlayEmptySport {
  const PlayEmptySport({
    this.id,
    required this.label,
    required this.sportKey,
    required this.games,
  });

  /// The sport's id, for its create button.
  final String? id;

  /// The sport's name in the viewer's language.
  final String label;

  /// Any spelling of the sport's key (`padel`, `swimming`), or null.
  final String? sportKey;

  /// True when the sport is played as games ("Team game"), false when it is a
  /// can-solo sport ("Meetup"), the same rule Step 0 routes by.
  final bool games;
}

/// One "get ready to play" tip.
typedef PlayTip = ({String icon, String title, String text});

/// The tips for [sportKey]: padel and swimming have their own, every other
/// sport (and the All tab, [sportKey] null) the generic set.
List<PlayTip> playTipsFor(AppLocalizations l, String? sportKey) {
  final first = (
    icon: 'people',
    title: l.play_tip_first_title,
    text: l.play_tip_first_text,
  );
  return switch (designSportKey(sportKey)) {
    'padel' => <PlayTip>[
      (
        icon: 'book',
        title: l.play_tip_padel_rules_title,
        text: l.play_tip_padel_rules_text,
      ),
      (
        icon: 'bag-2',
        title: l.play_tip_bring_title,
        text: l.play_tip_padel_bring_text,
      ),
      (
        icon: 'flash',
        title: l.play_tip_warmup_title,
        text: l.play_tip_padel_warmup_text,
      ),
      (
        icon: 'warning-2',
        title: l.play_tip_mistake_title,
        text: l.play_tip_padel_mistake_text,
      ),
      first,
    ],
    'swimming' => <PlayTip>[
      (
        icon: 'book',
        title: l.play_tip_swim_rules_title,
        text: l.play_tip_swim_rules_text,
      ),
      (
        icon: 'bag-2',
        title: l.play_tip_bring_title,
        text: l.play_tip_swim_bring_text,
      ),
      (
        icon: 'flash',
        title: l.play_tip_warmup_title,
        text: l.play_tip_swim_warmup_text,
      ),
      (
        icon: 'warning-2',
        title: l.play_tip_mistake_title,
        text: l.play_tip_swim_mistake_text,
      ),
      first,
    ],
    _ => <PlayTip>[
      (
        icon: 'ranking',
        title: l.play_tip_level_title,
        text: l.play_tip_level_text,
      ),
      (
        icon: 'bag-2',
        title: l.play_tip_bring_title,
        text: l.play_tip_bring_text,
      ),
      (
        icon: 'flash',
        title: l.play_tip_warmup_title,
        text: l.play_tip_warmup_text,
      ),
      (
        icon: 'add-circle',
        title: l.play_tip_start_title,
        text: l.play_tip_start_text,
      ),
      first,
    ],
  };
}

/// A sport's name as it sits inside an English sentence ("No padel games");
/// other languages keep the name as it is.
String playSportInSentence(BuildContext context, String label) =>
    Localizations.localeOf(context).languageCode == 'en'
    ? label.toLowerCase()
    : label;

class PlayEmpty extends StatelessWidget {
  const PlayEmpty({
    super.key,
    required this.kind,
    this.sport,
    required this.onClearFilters,
    this.onRefresh,
    this.onCreate,
  });

  final PlayEmptyKind kind;

  /// The tab's sport; null on the All tab.
  final PlayEmptySport? sport;
  final VoidCallback onClearFilters;
  final Future<void> Function()? onRefresh;

  /// Opens the create flow: Step 0 on the All tab, the sport's game or meetup
  /// composer on a sport tab. Null (a partner) shows no create button.
  final VoidCallback? onCreate;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = sport;
    final name = s == null ? null : playSportInSentence(context, s.label);
    final createLabel = s == null || name == null
        ? l.play_create_game_or_meetup
        : s.games
        ? l.play_create_sport_game(name)
        : l.play_create_sport_meetup(name);
    // The shell's bottom nav floats over the page: pad by its inset so the
    // last button stays above it and takes the tap (KAN-1092 QA).
    final bottom = ListingLayout.listBottom + ShellOverlayInset.of(context);
    if (kind == PlayEmptyKind.filtered) {
      final title = s == null || name == null
          ? l.play_filtered_all_title
          : s.games
          ? l.play_filtered_games_title(name)
          : l.play_filtered_meetups_title(name);
      final create = onCreate;
      return _scroll(
        padding: EdgeInsetsDirectional.fromSTEB(
          ListingLayout.gutter,
          ListingLayout.emptyTop,
          ListingLayout.gutter,
          bottom,
        ),
        children: <Widget>[
          DabblerEmptyState(
            icon: 'filter',
            title: title,
            text: s != null && s.games
                ? l.play_filtered_games_text
                : l.play_filtered_text,
            size: DabblerEmptyStateSize.listing,
            action: DabblerButton(
              label: l.play_clear_filters,
              tone: DabblerButtonTone.secondary,
              onPressed: onClearFilters,
            ),
          ),
          // The frame's create button, below the answer at the page's width
          // like the other empty answers (the empty state holds one action).
          if (create != null) ...<Widget>[
            const DabblerGap.v(DabblerSpacing.space4),
            DabblerButton(
              label: createLabel,
              fullWidth: true,
              onPressed: create,
            ),
          ],
        ],
      );
    }

    final children = <Widget>[
      if (s == null || name == null) ...<Widget>[
        Row(
          spacing: DabblerSpacing.space2,
          children: <Widget>[
            for (final sp in const <DabblerSport>[
              DabblerSport.football,
              DabblerSport.padel,
              DabblerSport.basketball,
              DabblerSport.swimming,
              DabblerSport.tennis,
            ])
              DabblerIconTile(
                DabblerSportIcon(sp),
                tone: DabblerIconTileTone.sunken,
              ),
          ],
        ),
        DabblerText(l.play_empty_all_title, style: DabblerType.displaySection),
      ] else
        _SportHero(
          sport: s,
          title: s.games
              ? l.play_empty_games_title(name)
              : l.play_empty_meetups_title(name),
          text: s.games
              ? l.play_empty_games_text(name)
              : l.play_empty_meetups_text(name),
        ),
      DabblerText(l.play_tips_title, style: DabblerType.displaySection),
      _PlayTips(tips: playTipsFor(l, s?.sportKey)),
      if (onCreate case final create?)
        DabblerButton(label: createLabel, fullWidth: true, onPressed: create),
    ];
    return _scroll(
      padding: EdgeInsetsDirectional.fromSTEB(
        ListingLayout.gutter,
        ListingLayout.listTop,
        ListingLayout.gutter,
        bottom,
      ),
      children: <Widget>[
        for (var i = 0; i < children.length; i++) ...<Widget>[
          if (i > 0) const DabblerGap.v(DabblerSpacing.space4),
          children[i],
        ],
      ],
    );
  }

  Widget _scroll({
    required EdgeInsetsGeometry padding,
    required List<Widget> children,
  }) {
    final refresh = onRefresh;
    final list = ListView(
      // An empty or short list must still overscroll for the pull to arm.
      physics: refresh == null ? null : const AlwaysScrollableScrollPhysics(),
      padding: padding,
      children: children,
    );
    return refresh == null
        ? list
        : DabblerRefresh(onRefresh: refresh, child: list);
  }
}

/// The sport's photo with its badge, title and line under it.
class _SportHero extends StatelessWidget {
  const _SportHero({
    required this.sport,
    required this.title,
    required this.text,
  });

  final PlayEmptySport sport;
  final String title;
  final String text;

  /// The photo band: the frame's 190, on the spacing grid.
  static const double heroHeight = DabblerSpacing.space11 * 4;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final photo = sportBackgroundWidget(sport.sportKey);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DabblerSpacing.space4,
      children: <Widget>[
        DabblerCard(
          variant: DabblerCardVariant.outlined,
          media: photo == null
              ? null
              : SizedBox(height: heroHeight, child: photo),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: DabblerSpacing.space2,
            children: <Widget>[
              DabblerBadge(
                label: sport.games
                    ? l.play_badge_team_game
                    : l.play_badge_meetup,
                tone: DabblerBadgeTone.withIcon,
                icon: DabblerIcon(sport.games ? 'people' : 'routing-2'),
              ),
              DabblerText(title, style: DabblerType.displaySection),
            ],
          ),
        ),
        DabblerText(
          text,
          style: DabblerType.footnote,
          tone: DabblerTextTone.secondary,
        ),
      ],
    );
  }
}

/// The swipeable tip cards with their page dots.
class _PlayTips extends StatefulWidget {
  const _PlayTips({required this.tips});

  final List<PlayTip> tips;

  @override
  State<_PlayTips> createState() => _PlayTipsState();
}

class _PlayTipsState extends State<_PlayTips> {
  int _page = 0;

  /// The tip card's height: room for the tile, the title and five lines.
  static const double cardHeight = DabblerSpacing.space11 * 5;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tips = widget.tips;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DabblerSpacing.space4,
      children: <Widget>[
        LayoutBuilder(
          builder: (context, box) {
            // The next card peeks in at the inline end, as in the frame.
            final width = box.maxWidth;
            final fraction = width <= 0
                ? 1.0
                : (width - DabblerSpacing.space10) / width;
            return SizedBox(
              height: cardHeight,
              child: PageView.builder(
                controller: PageController(viewportFraction: fraction),
                padEnds: false,
                itemCount: tips.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, i) => Padding(
                  padding: const EdgeInsetsDirectional.only(
                    end: DabblerSpacing.space3,
                  ),
                  child: _TipCard(tip: tips[i]),
                ),
              ),
            );
          },
        ),
        Center(
          child: DabblerPageDots(
            count: tips.length,
            index: _page,
            semanticLabelBuilder: (i, n) => l.play_tips_page('${i + 1}', '$n'),
          ),
        ),
      ],
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard({required this.tip});

  final PlayTip tip;

  @override
  Widget build(BuildContext context) => DabblerCard(
    variant: DabblerCardVariant.white,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: DabblerSpacing.space3,
      children: <Widget>[
        DabblerIconTile.named(tip.icon, weight: DabblerIconWeight.bold),
        DabblerText(
          tip.title,
          style: DabblerType.headline,
          weight: DabblerTextWeight.semibold,
        ),
        Flexible(
          child: DabblerText(
            tip.text,
            style: DabblerType.footnote,
            tone: DabblerTextTone.secondary,
            overflow: TextOverflow.fade,
          ),
        ),
      ],
    ),
  );
}
