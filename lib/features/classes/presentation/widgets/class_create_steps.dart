import 'package:dabbler/features/classes/presentation/widgets/class_tags.dart';
import 'package:dabbler/features/location/presentation/widgets/location_map_preview.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:latlong2/latlong.dart';

import '../../domain/class_draft.dart';
import 'class_create_art.dart';
import 'class_create_host.dart';
import 'class_formatters.dart';

/// Step 0 · class or course: the sport carousel (Creation design).
Widget classSportCarousel(BuildContext context, ClassCreateHost h) {
  final l = AppLocalizations.of(context);
  final ar = classesArabic(context);
  final sports = h.sports;
  final chosen = sports.indexWhere((s) => s.id == h.draft.sportId);
  return DabblerSportCarousel(
    key: const ValueKey<String>('class-create-sports'),
    initialIndex: chosen < 0 ? 0 : chosen,
    hint: l.class_create_swipe_hint,
    semanticLabel: l.class_create_choose_sport,
    onChanged: h.chooseSport,
    items: <DabblerSportCarouselItem>[
      for (final s in sports)
        DabblerSportCarouselItem(
          // KAN-1147: one line of 60px type, 260 wide: only the short name fits.
          name: classSportChip(l, s, ar),
          background: ClassCreateArt.sportGround(s),
          artwork: ClassCreateArt.sportPhoto(s),
        ),
    ],
  );
}

/// Class flow 2 · Type: single class or course.
List<Widget> classTypeStep(BuildContext context, ClassCreateHost h) {
  final l = AppLocalizations.of(context);
  final d = h.draft;
  return <Widget>[
    DabblerImageChoiceCard(
      key: const ValueKey<String>('class-create-type-single'),
      title: l.class_create_single_title,
      subtitle: l.class_create_single_line,
      selected: !d.isCourse,
      onTap: () => h.update(() => d.type = ClassDraftType.single),
      background: ClassCreateArt.ground(course: false),
      artwork: ClassCreateArt.illustration(course: false),
      placement: DabblerCreationArtwork.typeSingle,
    ),
    DabblerImageChoiceCard(
      key: const ValueKey<String>('class-create-type-course'),
      title: l.class_create_course_title,
      subtitle: l.class_create_course_line,
      selected: d.isCourse,
      onTap: () => h.update(() => d.type = ClassDraftType.course),
      background: ClassCreateArt.ground(course: true),
      artwork: ClassCreateArt.illustration(course: true),
      placement: DabblerCreationArtwork.typeCourse(Directionality.of(context)),
    ),
  ];
}

/// The pin, or where it would drop: the partner's place, else the city.
LatLng classPinCentre(ClassDraft d) {
  final lat = d.pinLat;
  final lng = d.pinLng;
  return lat == null || lng == null ? kDefaultMapCentre : LatLng(lat, lng);
}

/// The chosen venue on the map, else the city.
LatLng classVenueCentre(ClassDraft d) {
  final lat = d.venueLat;
  final lng = d.venueLng;
  return lat == null || lng == null ? kDefaultMapCentre : LatLng(lat, lng);
}

/// Class flow 3 · Place and level: venue or pin, the chosen place, and the
/// optional level.
List<Widget> classPlaceStep(BuildContext context, ClassCreateHost h) {
  final l = AppLocalizations.of(context);
  final d = h.draft;
  final locked = h.edit != null;
  final kind = d.placeKind;
  final venue = kind == ClassPlaceKind.venue;
  final centre = classPinCentre(d);
  final Widget? card = switch (kind) {
    ClassPlaceKind.venue when d.venueSpaceId != null => DabblerVenuePickCard(
      key: const ValueKey<String>('class-create-place-card'),
      map: ClassPlaceMap(centre: classVenueCentre(d)),
      title: classPlaceLabel(l, d.placeLabel) ?? '',
      subtitle: l.class_create_venue_selected,
      actionLabel: locked ? null : l.class_create_change,
      onAction: locked ? null : h.changeVenue,
    ),
    ClassPlaceKind.pin when d.pinLat != null => DabblerVenuePickCard(
      key: const ValueKey<String>('class-create-place-card'),
      map: ClassPlaceMap(centre: centre, onMoved: locked ? null : h.movePin),
      title: classPlaceLabel(l, d.placeLabel) ?? l.location_point_selected,
      subtitle: locked ? null : l.class_create_pin_adjust,
    ),
    _ => null,
  };
  return <Widget>[
    DabblerCreationSection(
      label: l.class_create_place,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: DabblerImageChoiceCard(
                  key: const ValueKey<String>('class-create-venue'),
                  size: DabblerImageChoiceSize.compact,
                  title: l.class_create_venue,
                  subtitle: l.class_create_venue_line,
                  selected: venue,
                  onTap: locked ? null : h.chooseVenue,
                  background: ClassCreateArt.sportGround(d.sport),
                  artwork: ClassCreateArt.sportPhoto(
                    d.sport,
                    alignment: ClassCreateArt.venuePhoto,
                  ),
                ),
              ),
              const SizedBox(width: DabblerSpacing.space4),
              Expanded(
                child: DabblerImageChoiceCard(
                  key: const ValueKey<String>('class-create-pin'),
                  size: DabblerImageChoiceSize.compact,
                  title: l.class_create_pin,
                  subtitle: l.class_create_pin_line,
                  selected: kind == ClassPlaceKind.pin,
                  pinIcon: 'location',
                  onTap: locked ? null : h.choosePin,
                  // Both Place cards sit on the chosen sport's ground.
                  background: ClassCreateArt.sportGround(d.sport),
                  artwork: ClassPlaceMap(centre: centre),
                ),
              ),
            ],
          ),
          if (card != null) ...<Widget>[
            // The frame's Place column keeps its `gap:8px` between the tiles
            // and the card, plus the card's own `margin-top:6px`: 14px.
            const SizedBox(
              height:
                  DabblerCreationSection.gap + DabblerVenuePickCard.topMargin,
            ),
            card,
          ],
        ],
      ),
    ),
    DabblerCreationSection(
      label: l.class_create_level,
      note: l.class_create_optional,
      child: DabblerPillChoices(
        key: const ValueKey<String>('class-create-level'),
        labels: <String>[
          l.classes_level_beginner,
          l.classes_level_intermediate,
          l.classes_level_advanced,
        ],
        selectedIndex: d.level?.index,
        // Tapping the chosen level again clears it: the level is optional.
        onSelected: (i) => h.update(
          () => d.level = d.level?.index == i ? null : ClassLevel.values[i],
        ),
      ),
    ),
  ];
}
