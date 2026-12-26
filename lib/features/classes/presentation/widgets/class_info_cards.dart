import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

import '../../domain/class_models.dart';
import 'class_detail_parts.dart';
import 'class_form_parts.dart';
import 'class_formatters.dart';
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
        horizontal: DabblerSpacing.space4,
        vertical: DabblerSpacing.space3,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: DabblerSpacing.space3,
        children: <Widget>[
          DabblerIcon(
            'money',
            size: DabblerSizing.iconInline,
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
                style: DabblerType.caption2,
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
      spacing: DabblerSpacing.space4,
      children: <Widget>[
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            DabblerText(price, style: DabblerType.figureXl),
            if (caption != null)
              DabblerText(
                caption!,
                style: DabblerType.caption2,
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
                  style: DabblerType.small,
                  weight: DabblerTextWeight.semibold,
                ),
              ),
              DabblerText(
                l.classes_booked_of(booked, capacity),
                style: DabblerType.caption1,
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
                    style: DabblerType.caption1,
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
    spacing: DabblerSpacing.space1,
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
        horizontal: DabblerSpacing.space5,
        vertical: DabblerSpacing.space4,
      ),
      child: Row(
        spacing: DabblerSpacing.space4,
        children: <Widget>[
          DabblerIcon(
            'close-circle',
            weight: DabblerIconWeight.bold,
            color: colors.error.strong,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                DabblerText(
                  title,
                  style: DabblerType.small,
                  weight: DabblerTextWeight.semibold,
                  tone: DabblerTextTone.error,
                ),
                if (reason != null && reason!.isNotEmpty)
                  DabblerText(
                    reason!,
                    style: DabblerType.caption1,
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
