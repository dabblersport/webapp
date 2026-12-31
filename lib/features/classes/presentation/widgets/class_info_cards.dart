import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

import '../../domain/class_models.dart';
import 'class_detail_parts.dart';
import 'class_form_parts.dart';
import 'class_formatters.dart';
import 'class_frame_metrics.dart';
import 'class_tags.dart';

/// "Pay at venue · You pay the coach…" on the amber tile, with the money
/// glyph (§2A).
class PayAtVenueNote extends StatelessWidget {
  const PayAtVenueNote({super.key});

  static const noteKey = ValueKey<String>('classes-pay-at-venue');

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = DabblerColors.of(context);
    return DabblerSurface(
      key: noteKey,
      fill: colors.tileAmberTone.surface,
      borderWidth: 0,
      radius: DabblerRadius.md,
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: ClassFrame.gapTile,
        vertical: DabblerSpacing.space3,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: ClassFrame.gapLine,
        children: <Widget>[
          DabblerIcon(
            'money',
            size: ClassFrame.glyphNote,
            color: colors.tileAmberTone.ink,
          ),
          Expanded(
            // KAN-1111: the amber is the same in both themes, so the words
            // take its own ink, not the page's.
            child: ClassInk(
              color: colors.tileAmberTone.ink,
              child: DabblerText.rich(
                <DabblerTextSpan>[
                  DabblerTextSpan(
                    l.classes_pay_at_venue,
                    weight: DabblerTextWeight.bold,
                  ),
                  DabblerTextSpan(' · ${l.classes_pay_at_venue_note}'),
                ],
                style: DabblerType.tag,
                weight: DabblerTextWeight.regular,
                tone: DabblerTextTone.inherit,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The price card (§2A): the figure over its unit, and the Pay at venue note
/// for a paid class.
class ClassPriceCard extends StatelessWidget {
  const ClassPriceCard({
    super.key,
    required this.price,
    this.caption,
    this.payAtVenue = true,
  });

  final String price;

  /// The unit under the figure; null for a free class.
  final String? caption;
  final bool payAtVenue;

  @override
  Widget build(BuildContext context) => ClassInfoCard(
    child: Row(
      spacing: ClassFrame.gapTile,
      children: <Widget>[
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            DabblerText(price, style: DabblerType.figureXlRelaxed),
            if (caption != null)
              DabblerText(
                caption!,
                style: DabblerType.tag,
                weight: DabblerTextWeight.regular,
                tone: DabblerTextTone.tertiary,
              ),
          ],
        ),
        if (payAtVenue) const Expanded(child: PayAtVenueNote()),
      ],
    ),
  );
}

/// The players card (§2A): "Players", "10 of 12 booked", the fill bar (red
/// once full), up to six avatars and "+N".
class ClassPlayersCard extends StatelessWidget {
  const ClassPlayersCard({
    super.key,
    required this.booked,
    required this.capacity,
    this.players = const <ClassPlayer>[],
    this.more = 0,
  });

  final int booked;
  final int capacity;
  final List<ClassPlayer> players;

  /// The booked players not drawn: "+N".
  final int more;

  static const moreKey = ValueKey<String>('class-players-more');

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final full = capacity > 0 && booked >= capacity;
    return ClassInfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DabblerSpacing.space3,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: DabblerText(
                  l.classes_players,
                  style: DabblerType.smallTight,
                  weight: DabblerTextWeight.semibold,
                ),
              ),
              DabblerText(
                l.classes_booked_of(booked, capacity),
                style: DabblerType.captionNotif,
                weight: DabblerTextWeight.semibold,
                tone: DabblerTextTone.tertiary,
              ),
            ],
          ),
          DabblerProgressBar(
            value: capacity <= 0 ? 0 : (booked / capacity).clamp(0.0, 1.0),
            tone: full
                ? DabblerProgressBarTone.errorStrong
                : DabblerProgressBarTone.brand,
          ),
          if (players.isNotEmpty)
            Row(
              children: <Widget>[
                for (final p in players)
                  ClassHostAvatar(
                    name: p.displayName ?? p.profileId,
                    avatarUrl: p.avatarUrl,
                  ),
                if (more > 0)
                  DabblerText(
                    key: moreKey,
                    '+${classWesternDigits('$more')}',
                    style: DabblerType.captionNotif,
                    weight: DabblerTextWeight.semibold,
                    tone: DabblerTextTone.tertiary,
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// About and its text (§2A).
class ClassAboutBlock extends StatelessWidget {
  const ClassAboutBlock({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: ClassFrame.gapAbout,
    children: <Widget>[
      DabblerText(
        AppLocalizations.of(context).classes_about,
        style: DabblerType.smallTight,
        weight: DabblerTextWeight.semibold,
      ),
      // KAN-1102: user-written text reads in its own direction.
      DabblerContentDirection(
        text: text,
        child: DabblerText(
          text,
          style: DabblerType.footnote,
          tone: DabblerTextTone.secondary,
        ),
      ),
    ],
  );
}

/// The red note of a cancelled class (§2F): the close glyph, the title and
/// the reason, on the error surface.
class ClassCancelledBanner extends StatelessWidget {
  const ClassCancelledBanner({super.key, required this.title, this.reason});

  final String title;
  final String? reason;

  @override
  Widget build(BuildContext context) {
    final colors = DabblerColors.of(context);
    return DabblerSurface(
      fill: colors.error.surface,
      borderWidth: 0,
      radius: DabblerRadius.lg,
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: ClassFrame.inset,
        vertical: DabblerSpacing.space4,
      ),
      child: Row(
        spacing: ClassFrame.gapRow,
        children: <Widget>[
          DabblerIcon(
            'close-circle',
            size: ClassFrame.glyphStrip,
            weight: DabblerIconWeight.bold,
            color: colors.error.strong,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: ClassFrame.gapLabel,
              children: <Widget>[
                DabblerText(
                  title,
                  style: DabblerType.smallTight,
                  weight: DabblerTextWeight.semibold,
                  tone: DabblerTextTone.error,
                ),
                if (reason != null && reason!.isNotEmpty)
                  DabblerText(
                    reason!,
                    style: DabblerType.captionNotif,
                    tone: DabblerTextTone.secondary,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The white pill of a class or course head (2A, 3A): the level in
/// `--ink-soft`, the sport in the brand.
class ClassBandTag extends StatelessWidget {
  const ClassBandTag({super.key, required this.label, this.brand = false});

  final String label;
  final bool brand;

  @override
  Widget build(BuildContext context) {
    final colors = DabblerColors.of(context);
    return ClassPill(
      label: label,
      fill: colors.surfaceCard,
      ink: brand ? colors.brandPrimary : colors.textSecondary,
    );
  }
}

/// The tags of a class or course head: the brand Course (or Class) pill, the
/// level, the sport, and Cancelled in the strong error fill (2A, 2F, 3A).
List<Widget> classBandTags(
  BuildContext context, {
  required bool isCourse,
  required ClassSport sport,
  String? level,
  bool cancelled = false,
}) {
  final l = AppLocalizations.of(context);
  final colors = DabblerColors.of(context);
  final levelLabel = classLevelLabel(l, level);
  return <Widget>[
    DabblerListingTag(
      label: isCourse ? l.classes_tag_course : l.classes_tag_class,
      tone: DabblerListingTagTone.solid,
    ),
    if (levelLabel != null) ClassBandTag(label: levelLabel),
    ClassBandTag(
      label: classSportChip(l, sport, classesArabic(context)),
      brand: true,
    ),
    if (cancelled)
      ClassPill(
        label: l.classes_status_cancelled,
        fill: colors.error.strong,
        ink: colors.surfaceCard,
      ),
  ];
}
