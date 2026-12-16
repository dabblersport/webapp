import 'package:dabbler/data/models/profile/sports_profile.dart';
import 'package:dabbler/data/models/profile/user_profile.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/profile/presentation/controllers/sports_profile_controller.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/own_profile_header.dart'
    show ProfileCounterState;
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// KAN-1074 D8: a header counter with no value yet (or no profile id yet)
/// is loading, a skeleton, never a 0. [failed] false leaves a failure to the
/// caller's own retry path (the posts counter).
ProfileCounterState profileCountState(
  AsyncValue<int>? v, {
  bool failed = true,
}) {
  if (v == null || (v.isLoading && !v.hasValue)) {
    return ProfileCounterState.loading;
  }
  if (failed && v.hasError && !v.isLoading) return ProfileCounterState.failed;
  return ProfileCounterState.data;
}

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

/// The "All" chip's subtitle: the primary sports' names, or else My sports',
/// at most three. Moved out of profile_screen.dart (file-size rule 013).
String profileAllSportsSub(
  BuildContext context,
  List<SportProfile> sportProfiles,
  Map<String, Sport> byId,
  List<Sport> mySports,
) {
  final primaryNames = [
    for (final p in sportProfiles)
      if (p.isPrimarySport)
        byId[p.sportId]?.localizedName(context) ?? p.sportName,
  ];
  return (primaryNames.isNotEmpty
          ? primaryNames
          : [for (final s in mySports) s.localizedName(context)])
      .take(3)
      .join(' · ');
}
