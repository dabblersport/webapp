import 'package:dabbler/features/profile/presentation/models/contributor_profile_data.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

import '../profile_game_cards.dart';

/// The visitor's Upcoming list (`Profiles.dc.html` `contributorVisitor`,
/// lines 725-727): one card per game or meetup the Contributor plays in or
/// organises, date block first, then title, time and the role tag.
///
/// The rows are exactly what the read model let this viewer read: games from
/// the public game card view and the target's active roster, and meetups the
/// target hosts through the meetup list view's visibility gate. Games carry
/// their venue and headcount (KAN-1100); a meetup's meta line is its time.
class ContributorVisitorUpcoming extends StatelessWidget {
  const ContributorVisitorUpcoming({
    super.key,
    required this.rows,
    required this.onOpen,
  });

  final List<ContributorEntity> rows;
  final ValueChanged<ContributorEntity> onOpen;

  static ValueKey<String> rowKey(ContributorEntity e) =>
      ValueKey<String>('visitor-upcoming-${e.key}');

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: DabblerSpacing.space6),
      child: DabblerSection(
        title: l10n.listing_upcoming,
        subtitle: l10n.profile_visitor_upcoming_note,
        style: DabblerSectionStyle.note,
        children: <Widget>[
          for (final ContributorEntity e in rows)
            ProfileUpcomingGameCard(
              key: rowKey(e),
              title: e.title ?? '',
              own: false,
              startAt: e.startAt,
              isOrganiser: e.isOrganiser,
              takesPart: e.takesPart,
              venueName: e.venueName,
              rosterCount: e.rosterCount,
              capacity: e.capacity,
              onTap: () => onOpen(e),
            ),
        ],
      ),
    );
  }
}

/// The failed state of the Upcoming list: a games or meetups read failed, so
/// the list would be partial. It says so and offers a retry instead.
class ContributorVisitorUpcomingFailed extends StatelessWidget {
  const ContributorVisitorUpcomingFailed({super.key, required this.onRetry});

  final VoidCallback onRetry;

  static const ValueKey<String> retryKey = ValueKey<String>(
    'visitor-upcoming-retry',
  );

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: DabblerSpacing.space6),
      child: DabblerSection(
        title: l10n.listing_upcoming,
        style: DabblerSectionStyle.note,
        children: <Widget>[
          DabblerEmptyState(
            icon: 'calendar',
            text: l10n.listing_load_games_failed,
            action: DabblerButton(
              key: retryKey,
              label: l10n.feed_retry,
              tone: DabblerButtonTone.outlined,
              onPressed: onRetry,
            ),
          ),
        ],
      ),
    );
  }
}
