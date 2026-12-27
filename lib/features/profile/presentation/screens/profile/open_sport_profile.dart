import 'package:dabbler/data/models/profile/user_profile.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/profile/presentation/models/sport_profile_route_args.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/own_profile_sport_picker.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Opens [profile]'s Sport Profile for [sport]; nothing for a persona that
/// has none. [fallbackPersona] stands for a profile without a persona type.
void openSportProfile(
  BuildContext context,
  UserProfile? profile,
  Sport sport, {
  String fallbackPersona = '',
}) {
  final String? profileId = profile?.id;
  final String? userId = profile?.userId;
  final String personaType =
      profile?.personaType ?? profile?.profileType ?? fallbackPersona;
  if (profileId == null ||
      userId == null ||
      (personaType != 'player' &&
          personaType != 'organiser' &&
          personaType != 'contributor')) {
    return;
  }
  final SportProfileRouteArgs args = SportProfileRouteArgs(
    profileId: profileId,
    userId: userId,
    displayName: profile?.displayName ?? '',
    personaType: personaType,
    sportId: sport.id,
    sportKey: OwnProfileSportPicker.sportKeyOf(sport),
    sportName: sport.nameEn,
    avatarUrl: profile?.avatarUrl,
    sportEmoji: sport.emoji,
  );
  // Query params keep the route alive across web refresh; extra stays as
  // the fast path.
  context.push(
    Uri(
      path: RoutePaths.sportProfile,
      queryParameters: args.toQueryParameters(),
    ).toString(),
    extra: args,
  );
}
