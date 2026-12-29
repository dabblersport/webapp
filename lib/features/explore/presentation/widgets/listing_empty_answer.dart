// KAN-1092 / KAN-1103: the empty answers Play and Classes share, as the
// Listings design's `Play · empty_all / empty_padel / empty_swim /
// empty_filter` frames draw them. Each tab brings its own words and buttons;
// the layout lives here once.

import 'package:dabbler/core/feedback/shell_action_area_host.dart';
import 'package:dabbler/core/utils/sport_background_assets.dart';
import 'package:dabbler/core/utils/sport_keys.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_parts.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_tips.dart';
import 'package:dabbler/features/sports/presentation/widgets/sport_artwork.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

/// A sport's name as it sits inside a sentence. English lower-cases it ("No
/// padel games"). Every Arabic sentence here puts it right after its noun with
/// no article ("لقاءات سباحة"), so a name that starts with "ال" loses it, on
/// its adjective too ("الكرة الطائرة" is "كرة طائرة"); "كرة القدم" and "بادل"
/// stay as they are.
String sportInSentence(BuildContext context, String label) =>
    switch (Localizations.localeOf(context).languageCode) {
      'en' => label.toLowerCase(),
      'ar' when label.startsWith('ال') =>
        label
            .split(' ')
            .map((word) => word.startsWith('ال') ? word.substring(2) : word)
            .join(' '),
      _ => label,
    };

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
/// sports over [allTitle] on the All tab, or the title alone (the calendar's
/// empty day and month), then the five cards and one button.
/// A plain column with its own gutter, so a page gives it the full width and
/// can put something above it.
class ListingGetReady extends StatelessWidget {
  const ListingGetReady.sport({
    super.key,
    required ListingEmptyHero this.hero,
    required this.tips,
    this.action,
  }) : allTitle = null,
       sportsRow = false,
       tipsTitle = true;

  const ListingGetReady.all({
    super.key,
    required String title,
    required this.tips,
    this.action,
  }) : allTitle = title,
       sportsRow = true,
       tipsTitle = true,
       hero = null;

  /// The title with no picture over it (`1B Calendar · Empty day / month`).
  /// An empty history has no line over its cards: [tipsTitle] false.
  const ListingGetReady.titled({
    super.key,
    required String title,
    required this.tips,
    this.action,
    this.tipsTitle = true,
  }) : allTitle = title,
       sportsRow = false,
       hero = null;

  final ListingEmptyHero? hero;
  final String? allTitle;

  /// Draws the All tab's row of sports over [allTitle].
  final bool sportsRow;

  /// Draws "While you wait, get ready to play" over the cards.
  final bool tipsTitle;
  final List<ListingTip> tips;

  /// Null shows no button.
  final ListingEmptyAction? action;

  /// The All tab's sports, in the frame's order.
  static const List<String> _allSports = <String>[
    'football',
    'padel',
    'basketball',
    'swimming',
    'tennis',
  ];

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final h = hero;
    // Each part, and the button, is its own semantics node: read as one, the
    // whole answer was the button (KAN-1103 QA).
    return _AnswerColumn(
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DabblerSpacing.space4,
          children: <Widget>[
            if (h != null) ...<Widget>[
              _Gutter(
                child: DabblerPhotoHero(
                  title: h.title,
                  badgeLabel: h.badge,
                  badgeIcon: h.badgeIcon,
                  ground: DabblerSportGround.of(
                    DabblerSport.fromKey(designSportKey(h.sportKey) ?? ''),
                  ),
                  photo: sportBackgroundWidget(
                    h.sportKey,
                    alignment: DabblerPhotoHero.photoAlignment,
                  ),
                ),
              ),
              _Gutter(
                child: DabblerText(
                  h.text,
                  style: DabblerType.footnote,
                  tone: DabblerTextTone.secondary,
                  drawnSize: true,
                ),
              ),
            ] else ...<Widget>[
              if (sportsRow)
                _Gutter(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: DabblerIconStack(
                      children: <Widget>[
                        for (final key in _allSports)
                          SportArtwork(
                            sportKey: key,
                            size: DabblerIconStack.pictureSize,
                          ),
                      ],
                    ),
                  ),
                ),
              _Gutter(
                child: DabblerText(
                  allTitle!,
                  style: DabblerType.displayFeature,
                  drawnSize: true,
                ),
              ),
            ],
            if (tipsTitle)
              _Gutter(
                child: h == null
                    ? DabblerText(
                        l.play_tips_title,
                        style: DabblerType.displayNote,
                        tone: DabblerTextTone.secondary,
                        drawnSize: true,
                      )
                    : DabblerText(
                        l.play_tips_title,
                        style: DabblerType.title3,
                        drawnSize: true,
                      ),
              ),
            DabblerTipRail(
              gutter: ListingLayout.gutter,
              tips: <DabblerTip>[
                for (final t in tips)
                  DabblerTip(icon: t.icon, title: t.title, text: t.text),
              ],
              dotLabelBuilder: (i, n) => l.play_tips_page('${i + 1}', '$n'),
            ),
            if (action case final a?)
              _Gutter(
                child: DabblerEmptyStateActions(
                  actions: <DabblerEmptyStateAction>[
                    DabblerEmptyStateAction(
                      label: a.label,
                      onPressed: a.onPressed,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The filters hide everything: the answer with its Clear filters button and,
/// where the tab offers one, the create button beside it.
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
  Widget build(BuildContext context) => _AnswerColumn(
    child: _Gutter(
      child: DabblerEmptyState.filtered(
        title: title,
        text: text,
        actions: <DabblerEmptyStateAction>[
          DabblerEmptyStateAction(
            label: clear.label,
            tone: DabblerButtonTone.secondary,
            onPressed: clear.onPressed,
          ),
          if (action case final a?)
            DabblerEmptyStateAction(label: a.label, onPressed: a.onPressed),
        ],
      ),
    ),
  );
}

/// The answer's column: the phone's full width, and a centred column on a wider
/// window, so its photo keeps its shape and its button is not stretched.
class _AnswerColumn extends StatelessWidget {
  const _AnswerColumn({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    heightFactor: 1,
    child: SizedBox(
      width: DabblerPageLayout.contentWidthOf(
        DabblerWindowSize.of(context),
        DabblerPageType.focus,
      ),
      child: child,
    ),
  );
}

/// The screen gutter. The answers bring their own, because the tip cards run
/// from edge to edge.
class _Gutter extends StatelessWidget {
  const _Gutter({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.symmetric(
      horizontal: ListingLayout.gutter,
    ),
    child: child,
  );
}

/// A whole listing page holding an empty answer: [top] under the chrome, and
/// clear of the shell's floating bottom nav, so the last button stays above
/// it and takes the tap (KAN-1092 QA). The [child] brings its own gutter.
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
      padding: EdgeInsetsDirectional.only(
        top: top,
        bottom: ListingLayout.listBottom + ShellOverlayInset.of(context),
      ),
      children: <Widget>[child],
    );
    return refresh == null
        ? list
        : DabblerRefresh(onRefresh: refresh, child: list);
  }
}
