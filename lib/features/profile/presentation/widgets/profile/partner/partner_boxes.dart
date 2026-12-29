import 'package:dabbler/features/profile/presentation/models/partner_profile_data.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show NumberFormat;

/// The Partner's boxes (`Profiles.dc.html` `partnerBoxes`, KAN-1115). An
/// approved venue makes venues the big box, otherwise classes and courses. A
/// small box is drawn only above zero and the grid never leaves a gap: with
/// three, People booked stands tall beside the big box.
class PartnerBoxes extends StatelessWidget {
  const PartnerBoxes({
    super.key,
    required this.data,
    required this.gamesOrganised,
    required this.own,
    this.onVenues,
    this.onClasses,
    this.onGames,
  });

  final PartnerProfileData data;
  final int gamesOrganised;
  final bool own;

  /// What the boxes open on the owner's page (KAN-1119): the venues section,
  /// Classes history (for People booked too) and Games history. Null leaves
  /// them inert, with no chevron.
  final VoidCallback? onVenues;
  final VoidCallback? onClasses;
  final VoidCallback? onGames;

  static const ValueKey<String> heroKey = ValueKey<String>('partner-hero');
  static const ValueKey<String> classesKey = ValueKey<String>(
    'partner-box-classes',
  );
  static const ValueKey<String> peopleKey = ValueKey<String>(
    'partner-box-people',
  );
  static const ValueKey<String> gamesKey = ValueKey<String>(
    'partner-box-games',
  );

  static const AssetImage _art = AssetImage(
    'assets/images/profile/profile_hero_art.webp',
  );

  /// The frame's art box, as fractions of the tile.
  static const double _artWidth = 0.46;
  static const double _artHeight = 0.6;
  static const double _artRight = 0.02;
  static const double _artTop = 0.05;

  static String _figure(int n) => NumberFormat('#,##0', 'en').format(n);

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool arabic = Localizations.localeOf(context).languageCode == 'ar';
    final PartnerCounts c = data.counts;
    final bool venuesFirst = c.venues > 0;
    final bool classesBox = venuesFirst && c.classesTotal > 0;
    final bool peopleBox = c.peopleBooked > 0;
    final bool gamesBox = gamesOrganised > 0;
    final int n = <bool>[
      classesBox,
      peopleBox,
      gamesBox,
    ].where((b) => b).length;
    final bool tall = n == 3;
    final int span = tall || n == 0
        ? DabblerStatGrid.columns ~/ 2
        : DabblerStatGrid.columns ~/ n;

    final DabblerStatTile people = _small(
      key: peopleKey,
      value: c.peopleBooked,
      label: l10n.profile_partner_people_booked,
      tone: DabblerStatTileTone.info,
      size: tall ? DabblerStatTileSize.hero : DabblerStatTileSize.small,
      span: tall ? DabblerStatGrid.columns ~/ 3 : span,
      rows: tall ? 2 : null,
      onTap: onClasses,
    );
    final VoidCallback? onHero = venuesFirst ? onVenues : onClasses;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: DabblerSpacing.space6),
      child: DabblerStatGrid(
        children: <DabblerStatTile>[
          DabblerStatTile(
            key: heroKey,
            size: DabblerStatTileSize.hero,
            span: tall
                ? DabblerStatGrid.columns * 2 ~/ 3
                : DabblerStatGrid.columns,
            tone: venuesFirst
                ? DabblerStatTileTone.amber
                : DabblerStatTileTone.brand,
            accent: venuesFirst ? null : DabblerSportAccent.activeRamp,
            metrics: DabblerFeedMetrics.drawn,
            value: _figure(venuesFirst ? c.venues : c.classesTotal),
            label: !venuesFirst
                ? l10n.profile_partner_classes
                : own
                ? l10n.profile_partner_venues_own
                : l10n.profile_partner_venues_visitor,
            sub: venuesFirst
                ? <String>[
                    for (final PartnerVenue v in data.venues)
                      if (!v.inReview) v.name.of(arabic: arabic),
                  ].join(' · ')
                : _classesSub(l10n, c),
            fitValue: true,
            art: _art,
            artWidth: _artWidth,
            artHeight: _artHeight,
            artRight: _artRight,
            artTop: _artTop,
            onTap: onHero,
            chevron: onHero != null,
          ),
          if (tall) people,
          if (classesBox)
            _small(
              key: classesKey,
              value: c.classesTotal,
              label: l10n.profile_partner_classes,
              tone: DabblerStatTileTone.brand,
              accent: DabblerSportAccent.activeRamp,
              span: span,
              onTap: onClasses,
            ),
          if (peopleBox && !tall) people,
          if (gamesBox)
            _small(
              key: gamesKey,
              value: gamesOrganised,
              label: own
                  ? l10n.profile_partner_games_own
                  : l10n.profile_partner_games_visitor,
              tone: DabblerStatTileTone.brand,
              accent: DabblerSportAccent.all,
              span: span,
              onTap: onGames,
            ),
        ],
      ),
    );
  }

  static String? _classesSub(AppLocalizations l10n, PartnerCounts c) {
    final String sub = <String>[
      if (c.classes > 0) l10n.profile_partner_class_count(c.classes),
      if (c.courses > 0) l10n.profile_partner_course_count(c.courses),
    ].join(' · ');
    return sub.isEmpty ? null : sub;
  }

  static DabblerStatTile _small({
    required Key key,
    required int value,
    required String label,
    required DabblerStatTileTone tone,
    required int span,
    DabblerSportAccent? accent,
    DabblerStatTileSize size = DabblerStatTileSize.small,
    int? rows,
    VoidCallback? onTap,
  }) => DabblerStatTile(
    key: key,
    value: _figure(value),
    label: label,
    tone: tone,
    accent: accent,
    size: size,
    span: span,
    rows: rows,
    metrics: DabblerFeedMetrics.drawn,
    fitValue: true,
    onTap: onTap,
    chevron: onTap != null,
  );
}

/// Either read behind the boxes failed: the big box alone, asking to retry
/// (the Contributor bento's treatment), never a zero.
class PartnerBoxesFailed extends StatelessWidget {
  const PartnerBoxesFailed({super.key, required this.onRetry});

  final VoidCallback onRetry;

  static const ValueKey<String> retryKey = ValueKey<String>('partner-retry');

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: DabblerSpacing.space6),
      child: DabblerStatGrid(
        children: <DabblerStatTile>[
          DabblerStatTile(
            key: retryKey,
            size: DabblerStatTileSize.hero,
            span: DabblerStatGrid.columns,
            tone: DabblerStatTileTone.brand,
            metrics: DabblerFeedMetrics.drawn,
            value: '\u2014',
            label: l10n.feed_retry,
            sub: l10n.profile_partner_load_failed,
            fitValue: true,
            link: true,
            onTap: onRetry,
          ),
        ],
      ),
    );
  }
}
