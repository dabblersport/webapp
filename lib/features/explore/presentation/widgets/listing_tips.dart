// KAN-1092 / KAN-1103: the five "get ready to play" cards of the empty Play
// and Classes tabs. Each of the 11 active sports has its own first four; the
// fifth, "First time with new people", is shared.

import 'package:dabbler/core/utils/sport_keys.dart';
import 'package:dabbler/l10n/app_localizations.dart';

/// One "get ready to play" card.
typedef ListingTip = ({String icon, String title, String text});

/// The five cards for [sportKey] (any spelling): the sport's own, or the
/// generic set for the All tab (null) and a sport outside the active 11.
///
/// [startText] replaces the generic "Start something" line where nothing on
/// the page itself can be created by the viewer (Classes); without
/// [startSomething] the generic set leaves that card out (a history, KAN-1119).
List<ListingTip> listingTipsFor(
  AppLocalizations l,
  String? sportKey, {
  String? startText,
  bool startSomething = true,
}) {
  final ListingTip first = (
    icon: 'people',
    title: l.play_tip_first_title,
    text: l.play_tip_first_text,
  );
  List<ListingTip> sport({
    String? rulesTitle,
    required String rules,
    required String bring,
    required String warmup,
    required String mistake,
  }) => <ListingTip>[
    (
      icon: 'book',
      title: rulesTitle ?? l.play_tip_padel_rules_title,
      text: rules,
    ),
    (icon: 'bag-2', title: l.play_tip_bring_title, text: bring),
    (icon: 'flash', title: l.play_tip_warmup_title, text: warmup),
    (icon: 'warning-2', title: l.play_tip_mistake_title, text: mistake),
    first,
  ];
  return switch (designSportKey(sportKey)) {
    'football' => sport(
      rules: l.play_tip_football_rules_text,
      bring: l.play_tip_football_bring_text,
      warmup: l.play_tip_football_warmup_text,
      mistake: l.play_tip_football_mistake_text,
    ),
    'padel' => sport(
      rules: l.play_tip_padel_rules_text,
      bring: l.play_tip_padel_bring_text,
      warmup: l.play_tip_padel_warmup_text,
      mistake: l.play_tip_padel_mistake_text,
    ),
    'basketball' => sport(
      rules: l.play_tip_basketball_rules_text,
      bring: l.play_tip_basketball_bring_text,
      warmup: l.play_tip_basketball_warmup_text,
      mistake: l.play_tip_basketball_mistake_text,
    ),
    'volleyball' => sport(
      rules: l.play_tip_volleyball_rules_text,
      bring: l.play_tip_volleyball_bring_text,
      warmup: l.play_tip_volleyball_warmup_text,
      mistake: l.play_tip_volleyball_mistake_text,
    ),
    'cricket' => sport(
      rules: l.play_tip_cricket_rules_text,
      bring: l.play_tip_cricket_bring_text,
      warmup: l.play_tip_cricket_warmup_text,
      mistake: l.play_tip_cricket_mistake_text,
    ),
    'tennis' => sport(
      rules: l.play_tip_tennis_rules_text,
      bring: l.play_tip_tennis_bring_text,
      warmup: l.play_tip_tennis_warmup_text,
      mistake: l.play_tip_tennis_mistake_text,
    ),
    'badminton' => sport(
      rules: l.play_tip_badminton_rules_text,
      bring: l.play_tip_badminton_bring_text,
      warmup: l.play_tip_badminton_warmup_text,
      mistake: l.play_tip_badminton_mistake_text,
    ),
    'running' => sport(
      rulesTitle: l.play_tip_running_rules_title,
      rules: l.play_tip_running_rules_text,
      bring: l.play_tip_running_bring_text,
      warmup: l.play_tip_running_warmup_text,
      mistake: l.play_tip_running_mistake_text,
    ),
    'swimming' => sport(
      rulesTitle: l.play_tip_swim_rules_title,
      rules: l.play_tip_swim_rules_text,
      bring: l.play_tip_swim_bring_text,
      warmup: l.play_tip_swim_warmup_text,
      mistake: l.play_tip_swim_mistake_text,
    ),
    'cycling' => sport(
      rulesTitle: l.play_tip_cycling_rules_title,
      rules: l.play_tip_cycling_rules_text,
      bring: l.play_tip_cycling_bring_text,
      warmup: l.play_tip_cycling_warmup_text,
      mistake: l.play_tip_cycling_mistake_text,
    ),
    'gym' => sport(
      rulesTitle: l.play_tip_gym_rules_title,
      rules: l.play_tip_gym_rules_text,
      bring: l.play_tip_gym_bring_text,
      warmup: l.play_tip_gym_warmup_text,
      mistake: l.play_tip_gym_mistake_text,
    ),
    _ => <ListingTip>[
      (
        icon: 'ranking',
        title: l.play_tip_level_title,
        text: l.play_tip_level_text,
      ),
      (
        icon: 'bag-2',
        title: l.play_tip_bring_title,
        text: l.play_tip_bring_text,
      ),
      (
        icon: 'flash',
        title: l.play_tip_warmup_title,
        text: l.play_tip_warmup_text,
      ),
      if (startSomething)
        (
          icon: 'add-circle',
          title: l.play_tip_start_title,
          text: startText ?? l.play_tip_start_text,
        ),
      first,
    ],
  };
}
