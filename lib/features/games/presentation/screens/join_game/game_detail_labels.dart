// KAN-1074 D3: the game detail screen's words, times and dates in the app's
// language. Times follow the device's 12/24-hour setting in the locale
// (`DateFormat.jm`/`Hm`), always with Western digits (the check-in and venue
// hours convention).

import 'package:dabbler/features/games/presentation/controllers/game_view_controller.dart';
import 'package:dabbler/features/games/presentation/providers/nearby_games_provider.dart'
    show gamesSkillTierFor, gamesSkillTierLabel;
import 'package:dabbler/features/social/providers/post_providers.dart'
    show sportsProvider;
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' hide TextDirection;

String _locale(BuildContext context) =>
    Localizations.localeOf(context).toLanguageTag();

/// `4:00 PM` / `4:00 م`, Western digits.
String gameClock(BuildContext context, DateTime t) {
  final f = MediaQuery.alwaysUse24HourFormatOf(context)
      ? DateFormat.Hm(_locale(context))
      : DateFormat.jm(_locale(context));
  return DabblerType.toWesternDigits(f.format(t));
}

/// `Thursday, 17 Dec` / `الخميس، 17 ديسمبر`, Western digits.
String gameDay(BuildContext context, DateTime t) => DabblerType.toWesternDigits(
  DateFormat('EEEE, d MMM', _locale(context)).format(t),
);

/// `1h 30m` / `1 س 30 د` for a length in minutes.
String gameDuration(AppLocalizations l, int m) {
  if (m <= 0) return '—';
  if (m < 60) return l.gd_duration_m(m);
  final h = m ~/ 60;
  final r = m % 60;
  return r == 0 ? l.gd_duration_h(h) : l.gd_duration_hm(h, r);
}

/// Upcoming / Live / Ended / Cancelled.
String gameStatusLabel(AppLocalizations l, GameView g) =>
    switch (g.statusLabel) {
      'Cancelled' => l.gd_status_cancelled,
      'Upcoming' => l.gd_status_upcoming,
      'Live' => l.gd_status_live,
      _ => l.gd_status_ended,
    };

/// What the entry costs: Free, or Paid.
String gameEntryText(AppLocalizations l, GameView g) =>
    g.isFree ? l.gd_free : l.gd_paid;

/// The sport's name in the app's language, from the sports list by id; the
/// view's English name until that list is loaded.
String? gameSportName(BuildContext context, WidgetRef ref, GameView g) {
  if (g.sportId != null) {
    for (final s in ref.watch(sportsProvider).valueOrNull ?? const []) {
      if (s.id == g.sportId) return s.localizedName(context);
    }
  }
  return g.sportNameEn;
}

/// KAN-1077: the game's title, else its sport's name, else "Game" in the
/// app's language (never the English "Untitled Game").
String gameTitle(BuildContext context, WidgetRef ref, GameView g) {
  final t = g.title.trim();
  if (t.isNotEmpty) return t;
  return gameSportName(context, ref, g) ??
      AppLocalizations.of(context).gd_untitled_game;
}

/// The format (`Doubles` / `زوجي`), Arabic when the view carries it.
String? gameVariantName(BuildContext context, GameView g) {
  final ar = g.variantNameAr?.trim();
  if (Localizations.localeOf(context).languageCode == 'ar' &&
      ar != null &&
      ar.isNotEmpty) {
    return ar;
  }
  return g.variantNameEn;
}

/// The join call to action.
String gameJoinText(AppLocalizations l, GameView g) {
  if (g.isFull && g.allowsWaitlist) return l.gd_join_waitlist;
  return switch (g.joinPolicy) {
    'request' => l.gd_request_join,
    'invite' => l.gd_join_invited,
    _ => l.gd_join_game,
  };
}

String gameJoiningText(AppLocalizations l, String policy) =>
    policy == 'request' ? l.gd_requesting : l.gd_joining;

/// The skill tier as the header's last chip (`Details.dc.html:68`). Moved
/// out of game_detail_screen.dart (file-size rule 013).
String? gameSkillChip(AppLocalizations l, GameView g) {
  final tier = gamesSkillTierFor(g.minSkill, g.maxSkill);
  return tier == null ? null : gamesSkillTierLabel(l, tier);
}
