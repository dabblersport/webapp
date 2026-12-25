// KAN-1092 / KAN-1103: the empty answers Play and Classes share, as the
// Listings design's `Play · empty_all / empty_padel / empty_swim /
// empty_filter` frames draw them. Each tab brings its own words and buttons;
// the layout lives here once.

import 'package:dabbler/core/feedback/shell_action_area_host.dart';
import 'package:dabbler/core/utils/sport_background_assets.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_parts.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_tips.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

/// A sport's name as it sits inside an English sentence ("No padel games");
/// other languages keep the name as it is.
String sportInSentence(BuildContext context, String label) =>
    Localizations.localeOf(context).languageCode == 'en'
    ? label.toLowerCase()
    : label;

/// An empty answer's button.
typedef ListingEmptyAction = ({String label, VoidCallback onPressed});

/// A sport tab's hero: the sport's photo, a badge, a title and a line.
class ListingEmptyHero {
  const ListingEmptyHero({
    required this.sportKey,
    required this.badge,
    required this.badgeIcon,
    required this.title,
    required this.text,
  });

  /// Any spelling of the sport's key (`padel`, `road_cycling`), or null.
  final String? sportKey;
  final String badge;
  final String badgeIcon;
  final String title;
  final String text;
}

/// Nothing to list and no filter to blame: the sport's [hero], or the row of
/// sports over [allTitle] on the All tab, then the five cards and one button.
/// A plain column, so a page can put something above it.
class ListingGetReady extends StatelessWidget {
  const ListingGetReady.sport({
    super.key,
    required ListingEmptyHero this.hero,
    required this.tips,
    this.action,
  }) : allTitle = null;

  const ListingGetReady.all({
    super.key,
    required String title,
    required this.tips,
    this.action,
  }) : allTitle = title,
       hero = null;

  final ListingEmptyHero? hero;
  final String? allTitle;
  final List<ListingTip> tips;

  /// Null shows no button.
  final ListingEmptyAction? action;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DabblerSpacing.space4,
      children: <Widget>[
        if (hero case final h?)
          _SportHero(hero: h)
        else ...<Widget>[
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
          DabblerText(allTitle!, style: DabblerType.displaySection),
        ],
        DabblerText(l.play_tips_title, style: DabblerType.displaySection),
        _TipCards(tips: tips),
        if (action case final a?)
          DabblerButton(
            label: a.label,
            fullWidth: true,
            onPressed: a.onPressed,
          ),
      ],
    );
  }
}

/// The filters hide everything: the answer with its Clear filters button and,
/// where the tab offers one, a second button at the page's width.
class ListingFilteredEmpty extends StatelessWidget {
  const ListingFilteredEmpty({
    super.key,
    required this.title,
    required this.text,
    required this.clear,
    this.action,
  });

  final String title;
  final String text;
  final ListingEmptyAction clear;
  final ListingEmptyAction? action;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: DabblerSpacing.space4,
    children: <Widget>[
      DabblerEmptyState(
        icon: 'filter',
        title: title,
        text: text,
        size: DabblerEmptyStateSize.listing,
        action: DabblerButton(
          label: clear.label,
          tone: DabblerButtonTone.secondary,
          onPressed: clear.onPressed,
        ),
      ),
      // The frame's create button, below the answer at the page's width like
      // the other empty answers (the empty state holds one action).
      if (action case final a?)
        DabblerButton(label: a.label, fullWidth: true, onPressed: a.onPressed),
    ],
  );
}

/// A whole listing page holding an empty answer: [top] under the chrome, and
/// clear of the shell's floating bottom nav, so the last button stays above
/// it and takes the tap (KAN-1092 QA).
class ListingEmptyPage extends StatelessWidget {
  const ListingEmptyPage({
    super.key,
    this.top = ListingLayout.listTop,
    this.onRefresh,
    required this.child,
  });

  final double top;
  final Future<void> Function()? onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final refresh = onRefresh;
    final list = ListView(
      // An empty or short list must still overscroll for the pull to arm.
      physics: refresh == null ? null : const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsetsDirectional.fromSTEB(
        ListingLayout.gutter,
        top,
        ListingLayout.gutter,
        ListingLayout.listBottom + ShellOverlayInset.of(context),
      ),
      children: <Widget>[child],
    );
    return refresh == null
        ? list
        : DabblerRefresh(onRefresh: refresh, child: list);
  }
}

/// The sport's photo with its badge, title and line under it.
class _SportHero extends StatelessWidget {
  const _SportHero({required this.hero});

  final ListingEmptyHero hero;

  /// The photo band: the frame's 190, on the spacing grid.
  static const double heroHeight = DabblerSpacing.space11 * 4;

  @override
  Widget build(BuildContext context) {
    final photo = sportBackgroundWidget(hero.sportKey);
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
                label: hero.badge,
                tone: DabblerBadgeTone.withIcon,
                icon: DabblerIcon(hero.badgeIcon),
              ),
              DabblerText(hero.title, style: DabblerType.displaySection),
            ],
          ),
        ),
        DabblerText(
          hero.text,
          style: DabblerType.footnote,
          tone: DabblerTextTone.secondary,
        ),
      ],
    );
  }
}

/// The swipeable tip cards with their page dots.
class _TipCards extends StatefulWidget {
  const _TipCards({required this.tips});

  final List<ListingTip> tips;

  @override
  State<_TipCards> createState() => _TipCardsState();
}

class _TipCardsState extends State<_TipCards> {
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

  final ListingTip tip;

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
