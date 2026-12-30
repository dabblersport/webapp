import 'package:dabbler/core/config/environment.dart';
import 'package:dabbler/core/maps/dabbler_map.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_share.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'class_formatters.dart';
import 'class_frame_metrics.dart';
import 'class_tags.dart';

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

/// Shares the web link of [path] (a class or course route) titled [title].
Future<void> shareClassLink(WidgetRef ref, String path, String title) =>
    ref.read(meetupShareProvider)('${Environment.webLinkBase}$path', title);

/// A tappable brand label: "View course", "Open in Maps".
class ClassLinkLabel extends StatelessWidget {
  const ClassLinkLabel({super.key, required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: DabblerTabStop.pressable(
      borderRadius: DabblerRadius.smAll,
      onTap: onTap,
      child: DabblerText(
        label,
        style: DabblerType.captionNotif,
        weight: DabblerTextWeight.semibold,
        tone: DabblerTextTone.brand,
      ),
    ),
  );
}

/// The accent band that opens a class or course (design §2A, §3A): back on
/// the inline start and share (and favourite) on the inline end in round card
/// buttons, the tags, the display title, and the host with "Hosted by" and
/// the verified mark. It bleeds up under the status bar.
class ClassDetailBand extends StatelessWidget {
  const ClassDetailBand({
    super.key,
    required this.title,
    required this.tags,
    this.hostName,
    this.hostAvatarUrl,
    this.hostProfileId,
    this.hostedByLabel,
    this.verified = false,
    required this.onBack,
    this.onShare,
    this.showFavourite = false,
    this.favourite = false,
    this.onFavourite,
  });

  final String title;
  final List<Widget> tags;
  final String? hostName;

  /// The host's avatar (`partner_avatar_url`).
  final String? hostAvatarUrl;

  /// The host profile, read for its avatar when [hostAvatarUrl] is null.
  final String? hostProfileId;

  /// "Hosted by" over the host's name; null draws the name alone (§3A).
  final String? hostedByLabel;
  final bool verified;
  final VoidCallback onBack;
  final VoidCallback? onShare;

  /// The heart button of §2A.
  final bool showFavourite;

  /// Whether the class is saved: the heart is drawn filled.
  final bool favourite;
  final VoidCallback? onFavourite;

  static const shareKey = ValueKey<String>('class-share');
  static const favouriteKey = ValueKey<String>('class-favourite');

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = DabblerColors.of(context);
    final top = MediaQuery.paddingOf(context).top;
    return DabblerSurface(
      fill: colors.tileAccentTone.surface,
      borderWidth: 0,
      // Square corners: the band runs edge to edge.
      radius: Radius.zero.x,
      padding: EdgeInsetsDirectional.only(
        start: DabblerSpacing.space6,
        end: DabblerSpacing.space6,
        top: top + DabblerSpacing.space2,
        bottom: DabblerSpacing.space6,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DabblerSpacing.space4,
        children: <Widget>[
          Row(
            spacing: DabblerSpacing.space2,
            children: <Widget>[
              DabblerRoundIconButton(
                borderOutside: true,
                icon: 'arrow-circle-left',
                semanticLabel: l.auth_back,
                mirrorInRtl: true,
                onPressed: onBack,
              ),
              const Spacer(),
              DabblerRoundIconButton(
                borderOutside: true,
                key: shareKey,
                icon: 'share',
                semanticLabel: l.classes_share,
                onPressed: onShare,
              ),
              if (showFavourite)
                DabblerRoundIconButton(
                  borderOutside: true,
                  key: favouriteKey,
                  icon: 'heart',
                  weight: favourite
                      ? DabblerIconWeight.bold
                      : DabblerIconWeight.linear,
                  color: favourite ? colors.brandPrimary : null,
                  semanticLabel: l.fav_title,
                  onPressed: onFavourite,
                ),
            ],
          ),
          if (tags.isNotEmpty)
            Wrap(
              spacing: ClassFrame.gapTag,
              runSpacing: ClassFrame.gapTag,
              children: tags,
            ),
          ClassDisplayTitle(title),
          if (hostName != null)
            Row(
              spacing: DabblerSpacing.space3,
              children: <Widget>[
                ClassHostAvatar(
                  name: hostName,
                  avatarUrl: hostAvatarUrl,
                  profileId: hostProfileId,
                  size: DabblerAvatarSize.sm,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      if (hostedByLabel != null)
                        DabblerText(
                          hostedByLabel!,
                          style: DabblerType.tag,
                          weight: DabblerTextWeight.regular,
                          tone: DabblerTextTone.tertiary,
                        ),
                      DabblerText(
                        hostName!,
                        style: DabblerType.smallTight,
                        weight: DabblerTextWeight.semibold,
                      ),
                    ],
                  ),
                ),
                if (verified)
                  DabblerIcon(
                    'verify',
                    weight: DabblerIconWeight.bold,
                    size: DabblerSizing.iconSm,
                    color: colors.brandPrimary,
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// A white card with the detail's 14 padding inside its hairline.
class ClassInfoCard extends StatelessWidget {
  const ClassInfoCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => DabblerCard(
    variant: DabblerCardVariant.white,
    radius: DabblerRadius.xl,
    padding: padding ?? const EdgeInsetsDirectional.all(ClassFrame.cardInset),
    child: child,
  );
}

/// The course strip of a session (§2A): the repeat glyph, "Session 3 of 8"
/// over the schedule, and View course.
class ClassCourseStrip extends StatelessWidget {
  const ClassCourseStrip({
    super.key,
    required this.title,
    this.schedule,
    required this.onViewCourse,
  });

  final String title;
  final String? schedule;
  final VoidCallback onViewCourse;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ClassInfoCard(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: ClassFrame.cardInset,
        vertical: ClassFrame.cardInsetTight,
      ),
      child: Row(
        spacing: ClassFrame.gapRow,
        children: <Widget>[
          DabblerIcon(
            'repeat',
            size: ClassFrame.glyphStrip,
            color: DabblerColors.of(context).brandPrimary,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: ClassFrame.gapHair,
              children: <Widget>[
                DabblerText(
                  title,
                  style: DabblerType.smallTight,
                  weight: DabblerTextWeight.semibold,
                ),
                if (schedule != null)
                  DabblerText(
                    schedule!,
                    style: DabblerType.tag,
                    weight: DabblerTextWeight.regular,
                    tone: DabblerTextTone.tertiary,
                  ),
              ],
            ),
          ),
          ClassLinkLabel(label: l.classes_view_course, onTap: onViewCourse),
        ],
      ),
    );
  }
}

/// The date row (§2A): a sunken calendar tile, the day and time over the
/// length.
class ClassWhenRow extends StatelessWidget {
  const ClassWhenRow({super.key, required this.when, required this.length});

  final String when;
  final String length;

  /// `width:38px;height:38px`.
  static const double tileSide = ClassFrame.dateTile;

  @override
  Widget build(BuildContext context) => Row(
    spacing: ClassFrame.gapTile,
    children: <Widget>[
      DabblerSurface(
        fill: DabblerColors.of(context).surfaceSunken,
        borderWidth: 0,
        radius: DabblerRadius.md,
        width: tileSide,
        height: tileSide,
        center: true,
        child: DabblerIcon(
          'calendar-1',
          size: DabblerSizing.iconSm,
          color: DabblerColors.of(context).textSecondary,
        ),
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: ClassFrame.gapHair,
          children: <Widget>[
            DabblerText(
              when,
              style: DabblerType.smallTight,
              weight: DabblerTextWeight.semibold,
            ),
            DabblerText(
              length,
              style: DabblerType.captionNotif,
              tone: DabblerTextTone.tertiary,
            ),
          ],
        ),
      ),
    ],
  );
}

/// The place card (§2A): the map on the place, the place over "Venue",
/// and Open in Maps on the same coordinates.
class ClassPlaceCard extends StatelessWidget {
  const ClassPlaceCard({super.key, required this.place, this.lat, this.lng});

  /// The live map, shown when the place has coordinates.
  static const mapKey = ValueKey<String>('class-place-map');

  /// How far over the middle of the map the frame draws the pin (`top:44%`).
  static const double mapPinLift =
      DabblerMapPlaceholder.defaultHeight *
      (0.5 - DabblerMapPlaceholder.iconTop);

  final String place;
  final double? lat;
  final double? lng;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DabblerCard(
      variant: DabblerCardVariant.white,
      radius: DabblerRadius.xl,
      // The map sits inside the hairline, not over it.
      borderOutside: true,
      padding: EdgeInsetsDirectional.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          // The live map on the class's pin or venue, as on venue detail;
          // the placeholder only when the class has no coordinates.
          if (lat != null && lng != null)
            SizedBox(
              key: mapKey,
              height: DabblerMapPlaceholder.defaultHeight,
              child: Semantics(
                label: place,
                child: DabblerMap(
                  showUserLocation: false,
                  initialCenter: LatLng(lat!, lng!),
                  initialZoom: 15,
                  // The frame's 34 pin, its box centred at 44% of the map; the
                  // glyph sits higher in the box by the line under it.
                  markerSize: DabblerMapPlaceholder.defaultIconSize,
                  markerLift:
                      mapPinLift +
                      (classesArabic(context)
                          ? ClassFrame.gapAbout
                          : ClassFrame.gapLabel),
                  markers: <DabblerMapMarker>[
                    DabblerMapMarker(id: 'class', point: LatLng(lat!, lng!)),
                  ],
                ),
              ),
            )
          else
            const DabblerMapPlaceholder(),
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: ClassFrame.inset,
              vertical: ClassFrame.gapRow,
            ),
            child: Row(
              spacing: DabblerSpacing.space2,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      DabblerText(
                        place,
                        style: DabblerType.smallTight,
                        weight: DabblerTextWeight.semibold,
                      ),
                      DabblerText(
                        l.classes_venue,
                        style: DabblerType.tag,
                        weight: DabblerTextWeight.regular,
                        tone: DabblerTextTone.tertiary,
                      ),
                    ],
                  ),
                ),
                if (lat != null && lng != null)
                  ClassLinkLabel(
                    label: l.classes_open_maps,
                    onTap: () => openClassMaps(lat!, lng!),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The web route of a class, for sharing.
String classSharePath(String classId) => RoutePaths.classDetail(classId);

/// A class or course title in the display face of its own script: a Latin
/// title on an Arabic page keeps the Latin display face it has in English
/// (KAN-1093 D13), still set against the page's start edge.
class ClassDisplayTitle extends StatelessWidget {
  const ClassDisplayTitle(this.title, {super.key});

  final String title;

  static final RegExp _arabic = RegExp('[\u0600-\u06FF\u0750-\u077F]');

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    if (!rtl || _arabic.hasMatch(title)) {
      return DabblerText(title, style: DabblerType.displaySection);
    }
    return Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(
        width: double.infinity,
        child: DabblerText(
          title,
          style: DabblerType.displaySection,
          textAlign: TextAlign.right,
        ),
      ),
    );
  }
}
