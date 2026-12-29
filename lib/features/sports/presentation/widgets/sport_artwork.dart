import 'package:dabbler/core/utils/sport_keys.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// KAN-591: the supplied sport artwork, by the `sports.sport_key` the data
/// carries. The file names are the supplied ones, case-sensitive and
/// misspellings included (`Badmition`, `Volyball`, `Rakby`, `Bowloing`): they
/// are never renamed, and the artwork is never edited.
///
/// Only a sport the data names is mapped. `Frame 5.svg` is baseball (CEO
/// ruling on KAN-591 R2); no `sports` row has that key yet, so it is inert
/// until one does. `Golf` and `Bowloing` are named by their files and are inert
/// for the same reason.
const Map<String, String> kSportArtworkFiles = <String, String>{
  'football': 'Football.svg',
  'basketball': 'Basketball.svg',
  'swimming': 'Swimming.svg',
  'running': 'Running.svg',
  'cycling': 'Cycling.svg',
  'road_cycling': 'Cycling.svg',
  'cricket': 'Cricket.svg',
  'gym_training': 'GYM.svg',
  'gym': 'GYM.svg',
  'tennis': 'Tennis.svg',
  'padel': 'Padel.svg',
  'golf': 'Golf.svg',
  'table_tennis': 'Ping-Pong.svg',
  'pool_billiards': 'Pool.svg',
  'badminton': 'Badmition.svg',
  'volleyball': 'Volyball.svg',
  'rugby_union': 'Rakby.svg',
  'bowling': 'Bowloing.svg',
  'baseball': 'Frame 5.svg',
};

const String kSportArtworkFolder = 'assets/sport-icon';

/// The asset path for [sportKey] (any spelling, KAN-1081), or null when no
/// supplied artwork is mapped.
String? sportArtworkAsset(String? sportKey) {
  final String? file =
      kSportArtworkFiles[sportKey?.trim()] ??
      kSportArtworkFiles[canonicalSportKey(sportKey)];
  return file == null ? null : '$kSportArtworkFolder/$file';
}

/// The artwork of one sport at [size], or the design system's sport icon (its
/// own generic glyph for a key it does not know) when none is supplied.
class SportArtwork extends StatelessWidget {
  const SportArtwork({
    super.key,
    required this.sportKey,
    required this.size,
    this.semanticLabel,
  });

  final String? sportKey;
  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final String? asset = sportArtworkAsset(sportKey);
    if (asset != null) {
      return SvgPicture.asset(
        asset,
        width: size,
        height: size,
        fit: BoxFit.contain,
        semanticsLabel: semanticLabel,
      );
    }
    return DabblerSportIcon.fromKey(
      // The design system names sports in kebab-case; the data uses snake_case.
      designSportKey(sportKey) ?? 'unknown',
      size: size,
      semanticLabel: semanticLabel,
    );
  }
}
