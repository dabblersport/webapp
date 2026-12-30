import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/games/presentation/controllers/game_counts.dart';
import 'package:dabbler/features/profile/presentation/models/contributor_profile_data.dart';
import 'package:dabbler/features/profile/presentation/models/partner_profile_data.dart';
import 'package:dabbler/features/social/providers/post_providers.dart'
    show sportsProvider;
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../profile_game_cards.dart';
import 'partner_rows.dart';

/// One Upcoming entry: a class or course session, or a game.
typedef PartnerUpcoming = ({
  DateTime startAt,
  PartnerSession? session,
  ContributorEntity? game,
});

/// What the Partner page lists, worked out from its two reads (KAN-1115).
class PartnerLists {
  const PartnerLists({
    required this.venues,
    required this.upcoming,
    required this.classes,
    required this.games,
    required this.gamesOrganised,
  });

  factory PartnerLists.of({
    required PartnerProfileData data,
    required List<ContributorEntity> games,
    required bool own,
    required DateTime now,
  }) {
    final ContributorScope scope = buildContributorScope(
      games: games,
      meetups: const <ContributorEntity>[],
      now: now,
    );
    // One rule for both kinds: it is upcoming until it has ended.
    bool coming(DateTime start, DateTime? end) => !(end ?? start).isBefore(now);

    final List<PartnerUpcoming> upcoming = <PartnerUpcoming>[
      for (final PartnerSession s in data.upcoming)
        if (coming(s.startAt, s.endAt))
          (startAt: s.startAt, session: s, game: null),
      for (final ContributorEntity g in scope.activity)
        if (coming(g.startAt, g.endAt))
          (startAt: g.startAt, session: null, game: g),
    ]..sort((a, b) => a.startAt.compareTo(b.startAt));
    // The read holds the next sessions only. When there are more, a game
    // after the last one would skip over sessions this list does not have.
    if (data.upcomingHasMore && data.upcoming.isNotEmpty) {
      final DateTime last = data.upcoming.last.startAt;
      upcoming.removeWhere((PartnerUpcoming u) => u.startAt.isAfter(last));
    }

    return PartnerLists(
      venues: <PartnerVenue>[
        for (final PartnerVenue v in data.venues)
          if (own || !v.inReview) v,
      ],
      upcoming: upcoming,
      classes: data.classes,
      games: organisedOrder(scope.counts.organisedGames, now),
      gamesOrganised: scope.counts.organised,
    );
  }

  final List<PartnerVenue> venues;
  final List<PartnerUpcoming> upcoming;
  final List<PartnerClassRow> classes;

  /// Soonest first, then the ended ones, most recent first.
  final List<GameCountRow> games;

  /// The Contributor's Organised figure.
  final int gamesOrganised;

  bool get isEmpty =>
      venues.isEmpty && upcoming.isEmpty && classes.isEmpty && games.isEmpty;
}

/// Venues, Upcoming, classes and games, in the frames' order. A section with
/// nothing in it is not drawn, and a visitor gets no action. The owner's
/// classes and games are short: [profileShortList] rows and View all.
class PartnerSections extends ConsumerWidget {
  const PartnerSections({
    super.key,
    required this.lists,
    required this.own,
    required this.now,
    required this.onOpen,
    required this.onCalendar,
    this.venuesAnchor,
  });

  final PartnerLists lists;
  final bool own;
  final DateTime now;

  /// Pushes a route path.
  final ValueChanged<String> onOpen;
  final VoidCallback onCalendar;

  /// Marks the venues section, for the big box to scroll to.
  final Key? venuesAnchor;

  static const ValueKey<String> venuesKey = ValueKey<String>('partner-venues');
  static const ValueKey<String> upcomingKey = ValueKey<String>(
    'partner-upcoming',
  );
  static const ValueKey<String> classesKey = ValueKey<String>(
    'partner-classes',
  );
  static const ValueKey<String> gamesKey = ValueKey<String>('partner-games');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Map<String, Sport> sports = <String, Sport>{
      for (final Sport s
          in ref.watch(sportsProvider).valueOrNull ?? const <Sport>[])
        s.id: s,
    };
    // KAN-1074 D16a: the sport names a game with no title.
    String gameTitle(String? title, String? sportId) {
      final String t = title?.trim() ?? '';
      if (t.isNotEmpty) return t;
      return sports[sportId]?.localizedName(context) ?? l10n.gd_untitled_game;
    }

    // A visitor has no history page to go on to, so he gets the whole list.
    Iterable<T> short<T>(List<T> rows) =>
        own ? rows.take(profileShortList) : rows;
    bool more(List<Object> rows) => rows.length > profileShortList;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (lists.venues.isNotEmpty)
          _section(
            context,
            key: venuesKey,
            anchor: venuesAnchor,
            title: own
                ? l10n.profile_partner_venues_own
                : l10n.profile_partner_venues_visitor,
            action: l10n.profile_partner_add_venue,
            onAction: () => onOpen(RoutePaths.createVenueSubmission),
            children: <Widget>[
              for (final PartnerVenue v in lists.venues)
                PartnerVenueRow(
                  key: ValueKey<String>('partner-venue-${v.id}'),
                  venue: v,
                  onTap: () => onOpen(
                    v.inReview
                        ? RoutePaths.venueSubmissionDetail(v.id)
                        : RoutePaths.venueDetail(v.id),
                  ),
                ),
            ],
          ),
        if (lists.upcoming.isNotEmpty)
          _section(
            context,
            key: upcomingKey,
            title: l10n.listing_upcoming,
            note: own ? l10n.profile_partner_upcoming_note : null,
            action: l10n.profile_calendar,
            onAction: onCalendar,
            cards: true,
            children: <Widget>[
              for (final PartnerUpcoming u in lists.upcoming)
                if (u.session case final PartnerSession s)
                  PartnerUpcomingCard.session(
                    key: ValueKey<String>('partner-session-${s.classId}'),
                    session: s,
                    own: own,
                    onTap: () => onOpen(_classPath(s.classId)),
                  )
                else if (u.game case final ContributorEntity g)
                  PartnerUpcomingCard.game(
                    key: ValueKey<String>('partner-upcoming-game-${g.id}'),
                    title: gameTitle(g.title, g.sportId),
                    game: g,
                    own: own,
                    onTap: () => onOpen(RoutePaths.gameDetail(g.id)),
                  ),
            ],
          ),
        if (lists.classes.isNotEmpty)
          _section(
            context,
            key: classesKey,
            title: own
                ? l10n.profile_partner_classes_created
                : l10n.profile_partner_classes,
            note: own ? l10n.profile_partner_classes_created_note : null,
            action: more(lists.classes) ? l10n.sfx_view_all : null,
            onAction: () => onOpen(RoutePaths.classHistory),
            children: <Widget>[
              for (final PartnerClassRow c in short(lists.classes))
                PartnerClassListRow(
                  key: ValueKey<String>('partner-class-${c.classId}'),
                  row: c,
                  onTap: () => onOpen(
                    c.courseId == null
                        ? _classPath(c.classId)
                        : own
                        ? RoutePaths.courseManage(c.courseId!)
                        : RoutePaths.courseDetail(c.courseId!),
                  ),
                ),
            ],
          ),
        if (lists.games.isNotEmpty)
          _section(
            context,
            key: gamesKey,
            title: own
                ? l10n.profile_partner_games_organise
                : l10n.profile_partner_games_visitor,
            note: l10n.profile_partner_games_note,
            action: more(lists.games) ? l10n.sfx_view_all : null,
            onAction: () => onOpen(RoutePaths.gamesHistory),
            children: <Widget>[
              for (final GameCountRow g in short(lists.games))
                ProfileOrganisedGameRow(
                  key: ValueKey<String>('partner-game-${g.id}'),
                  title: gameTitle(g.title, g.sportId),
                  game: g,
                  now: now,
                  onTap: () => onOpen(RoutePaths.gameDetail(g.id)),
                ),
            ],
          ),
      ],
    );
  }

  /// The page My classes opens for its host, or the public class page.
  String _classPath(String id) =>
      own ? RoutePaths.classManage(id) : RoutePaths.classDetail(id);

  Widget _section(
    BuildContext context, {
    required Key key,
    required String title,
    required String? action,
    required VoidCallback onAction,
    required List<Widget> children,
    String? note,
    bool cards = false,
    Key? anchor,
  }) => Padding(
    key: key,
    padding: const EdgeInsetsDirectional.only(
      start: DabblerSpacing.space6,
      end: DabblerSpacing.space6,
      bottom: DabblerSpacing.space8,
    ),
    child: DabblerSection(
      key: anchor,
      title: title,
      subtitle: note,
      style: DabblerSectionStyle.note,
      gap: cards ? null : DabblerSpacing.space2,
      action: !own || action == null
          ? null
          // Its own button node in the accessibility tree (KAN-1091 QA).
          : Semantics(
              container: true,
              button: true,
              label: action,
              onTap: onAction,

              child: DabblerFocusSemantics(
                child: ExcludeSemantics(
                  child: DabblerTextLink(
                    label: action,
                    underline: false,
                    alignment: AlignmentDirectional.centerEnd,
                    style: DabblerType.footnote
                        .resolveForDirection(Directionality.of(context))
                        .copyWith(fontWeight: DabblerType.semibold),
                    onPressed: onAction,
                  ),
                ),
              ),
            ),
      children: children,
    ),
  );
}

/// The new Partner's one card (`contributorPartnerNew`): both ways to start.
class PartnerEmptyCard extends StatelessWidget {
  const PartnerEmptyCard({super.key});

  static const ValueKey<String> createClassKey = ValueKey<String>(
    'partner-empty-create-class',
  );
  static const ValueKey<String> addVenueKey = ValueKey<String>(
    'partner-empty-add-venue',
  );

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: DabblerSpacing.space6),
      child: DabblerEmptyState(
        // The web Iconsax `calendar` dot grid is `calendar-1` in
        // iconsax_flutter (DS calendar_glyph_test).
        icon: 'calendar-1',
        iconSize: DabblerEmptyState.sectionGlyph,
        iconColor: DabblerPalette.subtle,
        radius: DabblerRadius.lg,
        text: l10n.profile_partner_empty,
        snugAction: true,
        action: Wrap(
          alignment: WrapAlignment.center,
          spacing: DabblerSpacing.space3,
          runSpacing: DabblerSpacing.space3,
          children: <Widget>[
            DabblerButton(
              key: createClassKey,
              label: l10n.profile_partner_create_class,
              metrics: DabblerFeedMetrics.drawn,
              onPressed: () => context.push(RoutePaths.createClass),
            ),
            DabblerButton(
              key: addVenueKey,
              label: l10n.profile_partner_add_venue,
              tone: DabblerButtonTone.outlined,
              metrics: DabblerFeedMetrics.drawn,
              onPressed: () => context.push(RoutePaths.createVenueSubmission),
            ),
          ],
        ),
      ),
    );
  }
}
