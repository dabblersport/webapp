import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import 'class_formatters.dart';

/// The chat of a class or course: the shared chat screen by conversation id.
void openClassChat(BuildContext context, String conversationId) =>
    context.push('/messaging/thread/${Uri.encodeComponent(conversationId)}');

/// Opens [lat],[lng] in the device's maps.
Future<void> openClassMaps(double lat, double lng) async {
  try {
    await launchUrl(
      Uri.parse('https://www.google.com/maps?q=$lat,$lng'),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    // Nothing to open: the place line stays on screen.
  }
}

/// The header of a class or course: sport and Class/Course tags, the title
/// and the level.
class ClassHeader extends StatelessWidget {
  const ClassHeader({
    super.key,
    required this.sportName,
    this.emoji,
    required this.isCourse,
    required this.title,
    this.level,
    this.subtitle,
  });

  final String sportName;
  final String? emoji;
  final bool isCourse;
  final String title;
  final String? level;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final levelText = classLevelLabel(l, level) ?? l.classes_level_all;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: DabblerSpacing.space2,
      children: <Widget>[
        Wrap(
          spacing: DabblerSpacing.space2,
          runSpacing: DabblerSpacing.space2,
          children: <Widget>[
            DabblerChip(label: sportName, emoji: emoji, tag: true),
            DabblerChip(
              label: isCourse ? l.classes_tag_course : l.classes_tag_class,
              tag: true,
            ),
            DabblerChip(label: levelText, tag: true),
          ],
        ),
        DabblerText(title, style: DabblerType.title2),
        if (subtitle != null)
          DabblerText(
            subtitle!,
            style: DabblerType.subheadline,
            tone: DabblerTextTone.secondary,
          ),
      ],
    );
  }
}

/// Hosted by, the place with Open in Maps, and the price with the "Pay at
/// venue" note.
class ClassInfoRows extends StatelessWidget {
  const ClassInfoRows({
    super.key,
    this.partnerName,
    this.when,
    this.placeLabel,
    this.lat,
    this.lng,
    this.price,
    this.priceCaption,
    this.payAtVenue = false,
  });

  final String? partnerName;
  final String? when;
  final String? placeLabel;
  final double? lat;
  final double? lng;
  final String? price;
  final String? priceCaption;

  /// Shows the "Pay at venue" note under the rows; false for a free class.
  final bool payAtVenue;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final group = DabblerListGroup(
      children: <Widget>[
        if (partnerName != null)
          DabblerListRow(
            leading: DabblerAvatar(
              seed: partnerName,
              size: DabblerAvatarSize.sm,
            ),
            overline: l.classes_hosted_by,
            title: partnerName!,
          ),
        if (when != null)
          DabblerListRow(
            leading: const DabblerIcon('calendar-1'),
            title: when!,
          ),
        if (placeLabel != null)
          DabblerListRow(
            leading: const DabblerIcon('location'),
            overline: l.classes_venue,
            title: placeLabel!,
            trailing: (lat != null && lng != null)
                ? DabblerButton(
                    label: l.classes_open_maps,
                    size: DabblerButtonSize.small,
                    tone: DabblerButtonTone.neutral,
                    onPressed: () => openClassMaps(lat!, lng!),
                  )
                : null,
          ),
        if (price != null)
          DabblerListRow(
            leading: const DabblerIcon('wallet'),
            title: price!,
            overline: priceCaption,
          ),
      ],
    );
    if (!payAtVenue) return group;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        group,
        const DabblerGap.v(DabblerSpacing.space2),
        const PayAtVenueNote(),
      ],
    );
  }
}

/// "Pay at venue · You pay the coach…", wrapped to as many lines as it needs.
class PayAtVenueNote extends StatelessWidget {
  const PayAtVenueNote({super.key});

  static const noteKey = ValueKey<String>('classes-pay-at-venue');

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DabblerText(
      '${l.classes_pay_at_venue} · ${l.classes_pay_at_venue_note}',
      key: noteKey,
      style: DabblerType.footnote,
      tone: DabblerTextTone.secondary,
    );
  }
}
