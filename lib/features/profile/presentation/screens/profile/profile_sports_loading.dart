import 'package:dabbler/data/models/profile/user_profile.dart';
import 'package:dabbler/features/profile/presentation/controllers/sports_profile_controller.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

/// KAN-1064: no cards yet and no error, while a load runs or before the first
/// one finished, is "loading", never "no sports". Organisers and socialisers
/// do not show cards, so they never wait on them.
bool profileSportsLoading(SportsProfileState state, String personaType) =>
    personaType != 'organiser' &&
    personaType != 'socialiser' &&
    state.profiles.isEmpty &&
    state.errorMessage == null &&
    (state.isLoading || state.lastSyncTime == null);

/// KAN-1064: the profile id the cards can load for before the profile refresh
/// returns, when it is already known (bootstrap or an earlier visit) and is
/// the persona being loaded. Null when it is not known yet.
String? earlyCardsProfileId(
  UserProfile? known,
  String userId,
  String? typeToLoad,
) {
  final knownType = known?.personaType ?? known?.profileType;
  if (known == null || known.userId != userId || knownType == 'organiser') {
    return null;
  }
  return typeToLoad == null || typeToLoad == knownType ? known.id : null;
}

/// The placeholder for the My sports chip row while the cards load.
class ProfileSportsSkeleton extends StatelessWidget {
  const ProfileSportsSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(horizontal: DabblerSpacing.space6),
    child: DabblerSkeleton.rect(),
  );
}
