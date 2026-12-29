import 'package:dabbler/core/utils/sport_background_assets.dart';
import 'package:dabbler/core/utils/sport_keys.dart';
import 'package:dabbler/features/location/presentation/widgets/location_map_preview.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../domain/class_models.dart';
import 'class_tags.dart';

/// The artwork of the creation flow (Creation design, KAN-1093): the two
/// class illustrations and the sport photographs. Where each frame places the
/// illustrations is the design system's [DabblerCreationArtwork].
abstract final class ClassCreateArt {
  /// `assets/classes/single-class.webp`.
  static const String single = 'assets/classes/single-class.webp';

  /// `assets/classes/course.webp`.
  static const String course = 'assets/classes/course.webp';

  /// The Place step's venue photograph, `object-position:center 92%`.
  static const Alignment venuePhoto = Alignment(0, 0.84);

  /// The illustration of a single class or a course.
  static Widget illustration({required bool course}) =>
      Image(image: AssetImage(course ? ClassCreateArt.course : single));

  /// The card ground under each illustration: `--social-p-700` for a single
  /// class, `--active-p-600` for a course.
  static Color ground({required bool course}) =>
      course ? DabblerPalette.activeP600 : DabblerPalette.socialP700;

  /// The sport's photograph, covering its card at [alignment].
  static Widget? sportPhoto(ClassSport? sport, {Alignment? alignment}) {
    if (sport == null) return null;
    final asset = sportBackgroundAsset(classSportKey(sport));
    if (asset == null) return null;
    return Image(
      image: AssetImage(asset),
      fit: BoxFit.cover,
      alignment: alignment ?? DabblerSportChoiceCard.artworkAlignment,
    );
  }

  /// The ground under a sport photograph while it loads: the design's
  /// per-sport card ground ([DabblerSportGround]).
  static Color sportGround(ClassSport? sport) {
    final key = sport == null ? null : designSportKey(classSportKey(sport));
    return DabblerSportGround.of(
      key == null ? null : DabblerSport.fromKey(key),
    );
  }
}

/// The street map of the Place step: in the "Drop a pin" card and in the
/// place card under it. Centred on [centre]; the card draws its own pin at
/// the centre. With [onMoved] the partner drags the map to move the pin
/// ("Move the map to adjust"). No map without a map token.
class ClassPlaceMap extends ConsumerWidget {
  const ClassPlaceMap({super.key, required this.centre, this.onMoved});

  final LatLng centre;
  final ValueChanged<LatLng>? onMoved;

  static const double _zoom = 14;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String token = ref.watch(mapTokenProvider);
    final stub = ref.watch(mapTileLayerBuilderProvider);
    if (token.isEmpty && stub == null) return const SizedBox.shrink();
    final moved = onMoved;
    final Widget map = FlutterMap(
      key: moved == null
          ? ValueKey<String>('${centre.latitude},${centre.longitude}')
          : null,
      options: MapOptions(
        initialCenter: centre,
        initialZoom: _zoom,
        interactionOptions: moved == null
            ? const InteractionOptions(flags: InteractiveFlag.none)
            : kLocationMapInteraction,
        onMapEvent: moved == null
            ? null
            : (e) {
                if (e is MapEventMoveEnd ||
                    e is MapEventFlingAnimationEnd ||
                    e is MapEventDoubleTapZoomEnd) {
                  moved(e.camera.center);
                }
              },
      ),
      children: <Widget>[mapboxTileLayer(token, stub)],
    );
    return moved == null ? IgnorePointer(child: map) : map;
  }
}
