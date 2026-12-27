import 'package:dabbler/features/classes/domain/class_zone.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_formatters.dart';
import 'package:dabbler/features/profile/presentation/models/contributor_profile_data.dart';
import 'package:dabbler/features/profile/presentation/models/partner_profile_data.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

/// KAN-1115: the rows of the Partner frames of `Profiles.dc.html`.

/// User data in a first-strong isolate, so a Latin name keeps its own order
/// inside Arabic UI. Only applied in a right-to-left layout.
String _iso(BuildContext context, String s) =>
    Directionality.of(context) == TextDirection.rtl ? '\u2068$s\u2069' : s;

/// The frames' short weekday: `Mon`, and `إثنين` without the article.
String _weekday(BuildContext context, int isoDay) =>
    AppLocalizations.of(context).profile_partner_weekday('d$isoDay');

String _place(BuildContext context, PartnerName place) {
  final AppLocalizations l10n = AppLocalizations.of(context);
  return _iso(
    context,
    classPlaceLabel(l10n, place.of(arabic: classesArabic(context)))!,
  );
}

String _join(Iterable<String> parts) => parts.join(' · ');

/// A venue: Dabbler's rating (or New), its area and sports, and the In review
/// tag on the warning pastel while it waits for approval.
class PartnerVenueRow extends StatelessWidget {
  const PartnerVenueRow({super.key, required this.venue, required this.onTap});

  final PartnerVenue venue;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final bool arabic = classesArabic(context);
    final double? rating = venue.inReview ? null : venue.rating;
    final String sports = venue.sports
        .map((PartnerName s) => s.of(arabic: arabic))
        .join(arabic ? '، ' : ', ');
    final String sub = _join(<String>[
      if (venue.area != null) _iso(context, venue.area!),
      if (sports.isNotEmpty) sports,
    ]);
    return DabblerProfileRow(
      tone: venue.inReview
          ? DabblerProfileRowTone.warning
          : DabblerProfileRowTone.neutral,
      lead: rating?.toStringAsFixed(1) ?? l10n.profile_partner_unrated,
      leadCaption: rating == null ? null : l10n.profile_partner_rating,
      title: _iso(context, venue.name.of(arabic: arabic)),
      subtitle: sub.isEmpty ? null : sub,
      tag: venue.inReview ? l10n.profile_partner_in_review : null,
      onTap: onTap,
    );
  }
}

/// One Upcoming card: a class or course session, or a game, on its date.
class PartnerUpcomingCard extends StatelessWidget {
  /// A session, in the class zone's time.
  PartnerUpcomingCard.session({
    super.key,
    required PartnerSession session,
    required this.own,
    required this.onTap,
  }) : title = session.title,
       wall = ClassZone.current.wall(session.startAt),
       place = session.place,
       inIt = session.booked,
       capacity = session.capacity,
       isSession = true,
       organises = true,
       plays = false;

  PartnerUpcomingCard.game({
    super.key,
    required this.title,
    required ContributorEntity game,
    required this.own,
    required this.onTap,
  }) : wall = game.startAt.toLocal(),
       place = game.venueName == null ? null : PartnerName(game.venueName!),
       inIt = game.rosterCount,
       capacity = game.capacity,
       isSession = false,
       organises = game.isOrganiser,
       plays = game.takesPart;

  final String title;
  final DateTime wall;
  final PartnerName? place;
  final int? inIt;
  final int? capacity;
  final bool isSession;
  final bool organises;
  final bool plays;
  final bool own;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String tag;
    if (isSession) {
      tag = own
          ? l10n.profile_partner_hosting_own
          : l10n.profile_partner_hosting_visitor;
    } else if (organises) {
      tag = own
          ? l10n.profile_partner_organising_own
          : l10n.profile_partner_organising_visitor;
    } else {
      tag = l10n.profile_tag_playing;
    }
    return DabblerProfileRow(
      tone: DabblerProfileRowTone.outline,
      lead: '${wall.day}',
      leadCaption: _weekday(context, wall.weekday),
      captionFirst: true,
      title: _iso(context, title),
      subtitle: _join(<String>[
        classTime(context, wall),
        if (place != null) _place(context, place!),
        if (inIt != null && capacity != null) '$inIt/$capacity',
      ]),
      tag: tag,
      onTap: onTap,
    );
  }
}

/// A class or course: how many are booked, when and where, and Open or Ended.
class PartnerClassListRow extends StatelessWidget {
  const PartnerClassListRow({
    super.key,
    required this.row,
    required this.onTap,
  });

  final PartnerClassRow row;
  final VoidCallback onTap;

  String _when(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final DateTime wall = ClassZone.current.wall(row.startAt);
    if (!row.isCourse || row.daysOfWeek.isEmpty) {
      return l10n.profile_partner_on_date(
        _weekday(context, wall.weekday),
        '${wall.day}',
        classTime(context, wall),
      );
    }
    final List<int> days = <int>[...row.daysOfWeek]..sort();
    final DateTime? start = row.startTime == null
        ? null
        : DateTime.tryParse('2024-01-01 ${row.startTime}');
    return l10n.profile_partner_weekly(
      days
          .map((int d) => _weekday(context, d))
          .join(classesArabic(context) ? ' و' : ' & '),
      classTime(context, start ?? wall),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return DabblerProfileRow(
      tone: row.status == PartnerClassStatus.open
          ? DabblerProfileRowTone.success
          : DabblerProfileRowTone.neutral,
      lead: '${row.booked}/${row.capacity}',
      leadCaption: l10n.profile_partner_booked,
      title: _iso(context, row.title),
      kind: row.isCourse ? l10n.profile_partner_course : null,
      subtitle: _join(<String>[
        _when(context),
        if (row.place != null) _place(context, row.place!),
      ]),
      tag: switch (row.status) {
        PartnerClassStatus.open => l10n.profile_partner_open,
        PartnerClassStatus.full => l10n.profile_partner_full,
        PartnerClassStatus.ended => l10n.profile_partner_ended,
        PartnerClassStatus.ongoing => null,
      },
      onTap: onTap,
    );
  }
}

/// A game he organises: how full it is, its schedule and place, and Open.
class PartnerGameRow extends StatelessWidget {
  const PartnerGameRow({
    super.key,
    required this.title,
    required this.game,
    required this.now,
    required this.onTap,
  });

  final String title;
  final ContributorEntity game;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final DateTime at = game.startAt.toLocal();
    final String time = classTime(context, at);
    final String day = _weekday(context, at.weekday);
    final String when = switch (game.seriesFrequency) {
      'weekly' => l10n.profile_partner_weekly(day, time),
      'biweekly' => l10n.profile_when_biweekly('$day $time'),
      _ => l10n.profile_when_one_off('${classShortDay(context, at)} · $time'),
    };
    final int? cap = game.capacity;
    final int? inIt = game.rosterCount;
    final bool known = cap != null && inIt != null;
    final bool full = known && inIt >= cap;
    // As the Contributor's list: Open and Full are for a game not started.
    final bool tagged = known && game.startAt.isAfter(now);
    return DabblerProfileRow(
      tone: tagged && !full
          ? DabblerProfileRowTone.success
          : DabblerProfileRowTone.neutral,
      lead: known ? '$inIt/$cap' : null,
      leadCaption: known ? l10n.profile_partner_filled : null,
      title: _iso(context, title),
      subtitle: _join(<String>[
        when,
        if (game.venueName != null) _iso(context, game.venueName!),
      ]),
      tag: !tagged
          ? null
          : full
          ? l10n.profile_partner_full
          : l10n.profile_partner_open,
      onTap: onTap,
    );
  }
}
