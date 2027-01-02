import 'package:dabbler/core/utils/sport_short_names.dart';
import 'package:dabbler/core/utils/sport_keys.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dabbler/core/utils/avatar_url_resolver.dart';
import 'package:dabbler/features/sports/presentation/widgets/sport_artwork.dart';

import '../../domain/class_models.dart';
import '../providers/classes_providers.dart';
import 'class_card.dart';
import 'class_formatters.dart';

/// The design's sport for [sport], from its English name ("Football" →
/// `football`); null when the design system has no such sport.
DabblerSport? classDesignSport(ClassSport sport) =>
    DabblerSport.fromKey(designSportKey(sport.nameEn) ?? '');

/// The data key of [sport] ("Table Tennis" → `table_tennis`,
/// "Gym & Fitness" → `gym_training`).
String classSportKey(ClassSport sport) => canonicalSportKey(sport.nameEn) ?? '';

/// The name of [sport] on a chip, tab or tag ([sportChipLabel]).
String classSportChip(BuildContext context, ClassSport sport) => sportChipLabel(
  context,
  sport.name(classesArabic(context)),
  key: sport.nameEn,
  shortEn: sport.shortNameEn,
  shortAr: sport.shortNameAr,
);

/// The sport glyph of a class: the app's sport artwork
/// (`assets/sport-icon/<sport>.svg`, as the frames draw it), else the design
/// system's sport icon.
class ClassSportGlyph extends StatelessWidget {
  const ClassSportGlyph({super.key, required this.sport, this.size});

  final ClassSport sport;
  final double? size;

  @override
  Widget build(BuildContext context) => SportArtwork(
    sportKey: classSportKey(sport),
    size: size ?? DabblerSizing.iconMd,
    semanticLabel: sport.nameEn,
  );
}

/// The 44 sport tile of a class card (frame 1A): the brand at 10% over white,
/// `--radius-md`, the 24 sport artwork.
class ClassSportTile extends StatelessWidget {
  const ClassSportTile({super.key, required this.sport});

  final ClassSport sport;

  /// `width:44px;height:44px`.
  static const double side = DabblerClassFrame.sportTile;

  @override
  Widget build(BuildContext context) {
    final colors = DabblerColors.of(context);
    return DabblerSurface(
      width: side,
      height: side,
      radius: DabblerRadius.md,
      borderWidth: 0,
      fill: DabblerSurface.tintedFillOf(colors, colors.brandPrimary),
      center: true,
      child: ClassSportGlyph(sport: sport),
    );
  }
}

/// A host's avatar: the `ds:` portrait, the photo, else the name's portrait.
/// When the row sends no `partner_avatar_url`, the host profile's own avatar
/// is read by [profileId], so the list, the course and the class page draw
/// the same portrait for one host (KAN-1093 D5).
class ClassHostAvatar extends ConsumerWidget {
  const ClassHostAvatar({
    super.key,
    this.name,
    this.avatarUrl,
    this.profileId,
    this.size = DabblerAvatarSize.xs,
  });

  final String? name;
  final String? avatarUrl;
  final String? profileId;
  final DabblerAvatarSize size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    var url = avatarUrl;
    final id = profileId;
    if (url == null && id != null && id.isNotEmpty) {
      final looked = ref.watch(classHostAvatarProvider(id));
      // No name portrait while the read is in flight: it would flash a
      // different face.
      if (looked.isLoading) return DabblerAvatar(size: size);
      url = looked.valueOrNull;
    }
    return DabblerAvatar(
      seed: extractDsAvatarSeed(url) ?? name,
      imageUrl: avatarImageUrl(url),
      size: size,
    );
  }
}

/// The "Course" tag: the accent tile pill (`--tile-accent-surface` and
/// `--tile-accent-ink`, design §1A, §2A, §3A).
class ClassCourseTag extends StatelessWidget {
  const ClassCourseTag({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) =>
      DabblerListingTag(label: label, tone: DabblerListingTagTone.tileAccent);
}

/// Class or Course: the kind tag of a class.
Widget classKindTag(AppLocalizations l, {required bool isCourse}) => isCourse
    ? ClassCourseTag(label: l.classes_tag_course)
    : DabblerListingTag(
        label: l.classes_tag_class,
        tone: DabblerListingTagTone.brandTint,
      );

/// The level tag, or null for no level. [outlined] is the list and history
/// cards' white pill with a hairline (frames 1A, 6A).
Widget? classLevelTag(
  AppLocalizations l,
  String? level, {
  bool outlined = false,
}) {
  final text = classLevelLabel(l, level);
  if (text == null) return null;
  return DabblerListingTag(
    label: text,
    tone: outlined
        ? DabblerListingTagTone.outline
        : DabblerListingTagTone.neutral,
  );
}

/// The viewer's status tag on a card: Waitlisted #n, Booked or Cancelled.
Widget? classStatusTag(
  AppLocalizations l, {
  required ClassMyStatus myStatus,
  int? position,
  bool cancelled = false,
}) {
  if (cancelled) {
    return DabblerListingTag(
      label: l.classes_status_cancelled,
      tone: DabblerListingTagTone.error,
    );
  }
  return switch (myStatus) {
    ClassMyStatus.waitlisted => DabblerListingTag(
      label: position == null
          ? l.classes_status_on_waitlist
          : l.classes_status_waitlisted(position),
      tone: DabblerListingTagTone.warning,
    ),
    ClassMyStatus.booked => DabblerListingTag(
      label: l.classes_status_booked,
      tone: DabblerListingTagTone.success,
    ),
    ClassMyStatus.none => null,
  };
}

/// The coach and place line of a card: the coach's avatar and name, a dot,
/// the location glyph and the place (design §1A).
class ClassHostPlaceLine extends StatelessWidget {
  const ClassHostPlaceLine({
    super.key,
    this.partnerName,
    this.partnerAvatarUrl,
    this.partnerProfileId,
    this.placeLabel,
    this.compact = false,
  });

  final String? partnerName;
  final String? partnerAvatarUrl;
  final String? partnerProfileId;
  final String? placeLabel;

  /// The calendar timeline's line (frame 1B): `11/15` and no pin. False is
  /// the list card's `12/17`.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final style = compact ? DabblerType.tag : DabblerType.captionNotif;
    final double nameCap =
        MediaQuery.sizeOf(context).shortestSide / (placeLabel == null ? 2 : 3);
    return Row(
      spacing: ClassCard.tagGap,
      children: <Widget>[
        if (partnerName != null) ...<Widget>[
          ClassHostAvatar(
            name: partnerName,
            avatarUrl: partnerAvatarUrl,
            profileId: partnerProfileId,
          ),
          // The name keeps its own width and the place gives way (1A, 1B);
          // the cap only holds a name that would leave the place no room.
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: nameCap),
            child: DabblerContentDirection(
              text: partnerName!,
              align: false,
              child: DabblerText(
                partnerName!,
                style: style,
                weight: DabblerTextWeight.medium,
                tone: DabblerTextTone.secondary,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
        if (partnerName != null && placeLabel != null) const ClassDot(),
        if (placeLabel != null) ...<Widget>[
          if (!compact)
            DabblerIcon(
              'location',
              size: DabblerClassFrame.placeIcon,
              color: DabblerPalette.subtle,
            ),
          Flexible(
            child: DabblerContentDirection(
              text: placeLabel!,
              align: false,
              child: DabblerText(
                placeLabel!,
                style: style,
                weight: DabblerTextWeight.regular,
                tone: DabblerTextTone.tertiary,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// The 3px separator dot of a meta line.
class ClassDot extends StatelessWidget {
  const ClassDot({super.key});

  @override
  Widget build(BuildContext context) => const DabblerSurface(
    fill: DabblerPalette.subtle,
    borderWidth: 0,
    radius: DabblerRadius.pill,
    width: DabblerSpacing.space1,
    height: DabblerSpacing.space1,
  );
}
