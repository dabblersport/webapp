import 'package:dabbler/data/models/profile/sports_profile.dart';
import 'package:dabbler/data/models/profile/user_profile.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/own_profile_stats.dart';
import 'package:flutter/widgets.dart';

/// The legacy (non-Contributor) bento: Player and Organiser figures from the
/// profile's own statistics. Contributors never reach this.
class VisitorStats extends StatelessWidget {
  const VisitorStats({
    super.key,
    required this.profile,
    required this.sports,
    this.sportsKnown = true,
  });

  final UserProfile profile;
  final List<SportProfile> sports;

  /// Whether [sports] was read; until then their number is a dash.
  final bool sportsKnown;

  @override
  Widget build(BuildContext context) {
    final statistics = profile.statistics;
    final rated = [
      for (final p in sports)
        if (p.averageRating > 0) p,
    ];
    return OwnProfileStats(
      posts: 0,
      sportsCount: sportsKnown ? sports.length : null,
      gamesPlayed: statistics.totalGamesPlayed,
      rating: rated.isEmpty
          ? null
          : rated.fold<double>(0, (a, p) => a + p.averageRating) / rated.length,
      minutesPlayed: (statistics.totalHoursPlayed * 60).round(),
      primarySports: sports.where((p) => p.isPrimarySport).length,
      heroSub: sports.isEmpty
          ? null
          : [
              for (final p in sports)
                if (p.isPrimarySport) p.sportName,
            ].take(3).join(' · '),
    );
  }
}
