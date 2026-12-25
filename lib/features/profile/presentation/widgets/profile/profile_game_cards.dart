import 'package:dabbler/core/utils/clock_format.dart';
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
    this.venueName,
    this.rosterCount,
    this.capacity,
  });

  final String title;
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
        ? l10n.profile_tag_organising_playing
        : isOrganiser
        ? l10n.profile_tag_organising
        : l10n.profile_tag_playing;
    final String meta = <String>[
      _time(context, locale, at),
      if (venueName != null) _iso(context, venueName!),
      if (rosterCount != null && capacity != null) '$rosterCount/$capacity',
    ].join(' · ');
    return DabblerProfileRow(
      tone: DabblerProfileRowTone.outline,
      lead: DabblerType.toWesternDigits(DateFormat.d(locale).format(at)),
      leadCaption: DateFormat.E(locale).format(at),
      captionFirst: true,
      title: _iso(context, title),
      subtitle: DabblerType.toWesternDigits(meta),
      tag: tag,
      onTap: onTap,
    );
  }
}

/// A "Games I organise" row: how full it is (`10/12 filled`), the title, the
/// schedule (weekly, every 2 weeks or one-off) with the place, and Open or
/// Full. An open game takes the success pastel; a full one the card.
class ProfileOrganisedGameRow extends StatelessWidget {
  const ProfileOrganisedGameRow({
    super.key,
    required this.title,
    required this.startAt,
    required this.onTap,
    this.venueName,
    this.rosterCount,
    this.capacity,
    this.seriesFrequency,
    this.isPast = false,
  });

  final String title;
  final DateTime startAt;
  final VoidCallback onTap;
  final String? venueName;
  final int? rosterCount;
  final int? capacity;

  /// A game that has started: no frame defines Open / Full for it, so it
  /// takes the plain card and no pill.
  final bool isPast;

  /// `weekly`, `biweekly`, or null for a one-off.
  final String? seriesFrequency;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String locale = Localizations.localeOf(context).toString();
    final DateTime at = startAt.toLocal();
    final String time = _time(context, locale, at);
    final String when = switch (seriesFrequency) {
      'weekly' => l10n.profile_when_weekly(
        '${DateFormat.E(locale).format(at)} $time',
      ),
      'biweekly' => l10n.profile_when_biweekly(
        '${DateFormat.E(locale).format(at)} $time',
      ),
      _ => l10n.profile_when_one_off(
        '${DateFormat('d MMM', locale).format(at)} · $time',
      ),
    };
    final String sub = <String>[
      when,
      if (venueName != null) _iso(context, venueName!),
    ].join(' · ');
    final int? cap = capacity;
    final int? inGame = rosterCount;
    final bool known = cap != null && inGame != null;
    final bool full = known && inGame >= cap;
    return DabblerProfileRow(
      tone: known && !full && !isPast
          ? DabblerProfileRowTone.success
          : DabblerProfileRowTone.neutral,
      lead: known ? '$inGame/$cap' : null,
      leadCaption: known ? l10n.profile_lead_filled : null,
      title: _iso(context, title),
      subtitle: DabblerType.toWesternDigits(sub),
      tag: !known || isPast
          ? null
          : full
          ? l10n.profile_tag_full
          : l10n.profile_tag_open,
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
