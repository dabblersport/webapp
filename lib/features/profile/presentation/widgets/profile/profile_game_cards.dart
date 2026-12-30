import 'package:dabbler/core/utils/clock_format.dart';
import 'package:dabbler/features/games/presentation/controllers/game_counts.dart'
    show GameCountRow;
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show DateFormat;

/// KAN-1100: the two game rows of the Contributor profile, drawn from
/// `Profiles.dc.html` (contributor frames, lines 254-273 and 213-231).

/// `intl` puts a narrow no-break space before AM/PM; the design sets a plain
/// space ("7:00 PM").
String _time(BuildContext context, String locale, DateTime at) => clockFormat(
  locale,
  use24h: use24HourClock(context),
).format(at).replaceAll('\u202f', ' ');

/// Wraps user data (a title, a venue) in a first-strong isolate, so an
/// English name keeps its own order inside Arabic UI ("6-a-side football",
/// not "a-side football-6") and does not pull its neighbours into its run.
/// Only needed, and only applied, in a right-to-left layout.
String _iso(BuildContext context, String s) =>
    Directionality.of(context) == TextDirection.rtl ? '\u2068$s\u2069' : s;

/// The frames' short weekday: `Mon`, and `إثنين` without the article.
String profileWeekday(BuildContext context, DateTime day) =>
    AppLocalizations.of(context).profile_partner_weekday('d${day.weekday}');

/// The Upcoming card: the weekday over the day, the title, a meta line of
/// time, place and headcount, and the viewer's role as a tag. No fill, the
/// card hairline (the design's tone-less game card).
class ProfileUpcomingGameCard extends StatelessWidget {
  const ProfileUpcomingGameCard({
    super.key,
    required this.title,
    required this.startAt,
    required this.isOrganiser,
    required this.takesPart,
    required this.onTap,
    this.own = true,
    this.venueName,
    this.rosterCount,
    this.capacity,
  });

  final String title;

  /// The viewer's own profile; another's is said about him in Arabic.
  final bool own;
  final DateTime startAt;
  final bool isOrganiser;
  final bool takesPart;
  final VoidCallback onTap;
  final String? venueName;
  final int? rosterCount;
  final int? capacity;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String locale = Localizations.localeOf(context).toString();
    final DateTime at = startAt.toLocal();
    final String tag = isOrganiser && takesPart
        ? (own
              ? l10n.profile_tag_organising_playing
              : l10n.profile_tag_organising_playing_visitor)
        : isOrganiser
        ? (own
              ? l10n.profile_partner_organising_own
              : l10n.profile_partner_organising_visitor)
        : own
        ? l10n.profile_tag_playing
        : l10n.profile_tag_playing_visitor;
    final String meta = <String>[
      _time(context, locale, at),
      if (venueName != null) _iso(context, venueName!),
      if (rosterCount != null && capacity != null) '$rosterCount/$capacity',
    ].join(' · ');
    return DabblerProfileRow(
      tone: DabblerProfileRowTone.outline,
      lead: DabblerType.toWesternDigits(DateFormat.d(locale).format(at)),
      leadCaption: profileWeekday(context, at),
      captionFirst: true,
      title: _iso(context, title),
      subtitle: DabblerType.toWesternDigits(meta),
      tag: tag,
      onTap: onTap,
    );
  }
}

/// A "Games I organise" row of the Contributor and the Partner: how full it is
/// (`10/12 filled`), the title, the schedule (weekly, every 2 weeks, or the
/// date of a one-off) with the place, and Open, Full or Ended. An open game
/// takes the success pastel; the others the card. One being played has no tag.
class ProfileOrganisedGameRow extends StatelessWidget {
  const ProfileOrganisedGameRow({
    super.key,
    required this.title,
    required this.game,
    required this.now,
    required this.onTap,
  });

  final String title;
  final GameCountRow game;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String locale = Localizations.localeOf(context).toString();
    final DateTime at = game.startAt.toLocal();
    final String time = _time(context, locale, at);
    final String day = profileWeekday(context, at);
    final String when = switch (game.seriesFrequency) {
      'weekly' => l10n.profile_partner_weekly(day, time),
      'biweekly' => l10n.profile_when_biweekly('$day $time'),
      _ => l10n.profile_partner_on_date(
        day,
        DateFormat('d MMM', locale).format(at),
        time,
      ),
    };
    final String sub = <String>[
      when,
      if (game.venueName != null) _iso(context, game.venueName!),
    ].join(' · ');
    final int? cap = game.capacity;
    final int? inGame = game.rosterCount;
    final bool known = cap != null && inGame != null;
    final bool full = known && inGame >= cap;
    final bool ahead = known && game.startAt.isAfter(now);
    return DabblerProfileRow(
      tone: ahead && !full
          ? DabblerProfileRowTone.success
          : DabblerProfileRowTone.neutral,
      lead: known ? '$inGame/$cap' : null,
      leadCaption: known ? l10n.profile_partner_filled : null,
      title: _iso(context, title),
      subtitle: DabblerType.toWesternDigits(sub),
      tag: game.endedAt(now)
          ? l10n.profile_partner_ended
          : !ahead
          ? null
          : full
          ? l10n.profile_partner_full
          : l10n.profile_partner_open,
      onTap: onTap,
    );
  }
}

/// KAN-1101: a "Needs attention" row, an organised game that starts soon and
/// is short of players (`Profiles.dc.html` lines 696-701): the time left, how
/// many players it is short, what to do about it, and Needs players, on the
/// error pastel.
class ProfileAttentionGameRow extends StatelessWidget {
  const ProfileAttentionGameRow({
    super.key,
    required this.title,
    required this.startAt,
    required this.now,
    required this.playersShort,
    required this.onTap,
    this.sportName,
  });

  /// The game's own title, named when it has no known sport.
  final String title;

  /// The localized sport; the frame names the game "Thursday football".
  final String? sportName;
  final DateTime startAt;
  final DateTime now;
  final int playersShort;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String locale = Localizations.localeOf(context).toString();
    final Duration left = startAt.difference(now);
    final String? sport = sportName;
    final String game = sport == null
        ? _iso(context, title)
        : l10n.profile_attention_game(
            DateFormat.EEEE(locale).format(startAt.toLocal()),
            sport.toLowerCase(),
          );
    return DabblerProfileRow(
      tone: DabblerProfileRowTone.error,
      lead: left.inDays > 0
          ? l10n.profile_attention_days(left.inDays)
          : l10n.profile_attention_hours(left.inHours < 1 ? 1 : left.inHours),
      leadCaption: l10n.profile_attention_left,
      title: l10n.profile_attention_short(playersShort, game),
      subtitle: l10n.profile_attention_invite,
      tag: l10n.profile_attention_tag,
      onTap: onTap,
    );
  }
}
