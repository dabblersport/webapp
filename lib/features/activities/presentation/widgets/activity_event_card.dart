import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import 'package:dabbler/features/activities/domain/activity_log_time.dart';
import 'package:dabbler/features/activities/domain/activity_title.dart';
import 'package:dabbler/features/notifications/presentation/widgets/activity_row.dart'
    show activityClockOf;
import 'package:dabbler/l10n/app_localizations.dart';

import '../../data/models/activity_feed_event.dart';

/// Reusable widget for rendering an activity event card.
///
/// This widget handles different subject types and verbs gracefully,
/// with a fallback for unknown combinations. Drawn as a
/// [DabblerActivityRow]: a system tile for the subject type, the title as the
/// actor line, the payload title as the subject line, the timestamp as the
/// meta line and the role as the end badge.
class ActivityEventCard extends StatelessWidget {
  final ActivityFeedEvent event;
  final VoidCallback? onTap;

  const ActivityEventCard({super.key, required this.event, this.onTap});

  @override
  Widget build(BuildContext context) {
    final role = event.payload?['role'] as String?;
    final l10n = AppLocalizations.of(context);

    return DabblerActivityRow(
      leading: DabblerActivitySystemTile(_iconName()),
      actor: _getTitleText(l10n),
      subject: _getSubtitleText(),
      when: _formatDate(context, event.happenedAt),
      sportLabel: switch (role) {
        'host' => l10n.activities_role_host,
        'player' => l10n.activities_role_player,
        _ => role?.toUpperCase(),
      },
      onTap: onTap,
    );
  }

  /// Design-system glyph for the subject type; a calendar for unknown types.
  String _iconName() {
    switch (event.subjectType) {
      case 'game':
        return 'game';
      case 'payment':
        return 'card';
      case 'reward':
        return 'medal-star';
      case 'social':
        return 'people';
      default:
        return 'calendar';
    }
  }

  /// The title for the event's type; the one the log uses for the others.
  String _getTitleText(AppLocalizations l) =>
      switch ((event.subjectType, event.verb)) {
        ('game', 'created') => l.activity_card_game_created,
        ('game', 'joined') => l.activity_card_game_joined,
        ('game', 'left') => l.activity_card_game_left,
        ('payment', 'payment_succeeded') => l.activity_card_payment_succeeded,
        ('reward', 'earned') => l.activity_card_reward_earned,
        _ => activityTitle(l, event),
      };

  /// Generates the subtitle text based on event data.
  String? _getSubtitleText() {
    // For now, we don't have much context in the payload
    // This can be extended when backend adds more fields like title, sport, etc.
    if (event.payload?['title'] != null) {
      return event.payload!['title'] as String;
    }

    // Return null if no subtitle available
    return null;
  }

  /// KAN-990: the date in the app locale and the clock time in the device's
  /// 12/24-hour setting, in local time.
  String _formatDate(BuildContext context, DateTime date) {
    final DateTime now = DateTime.now();
    final int ago = activityDaysAgo(date, now);
    final AppLocalizations l10n = AppLocalizations.of(context);
    final String locale = Localizations.localeOf(context).toLanguageTag();
    final String clock = activityClockOf(context, date);
    final DateTime local = date.toLocal();
    if (ago == 0) return '${l10n.notif_section_today} • $clock';
    if (ago == 1) return '${l10n.notif_section_yesterday} • $clock';
    final String day = ago > 0 && ago < 7
        ? DateFormat.EEEE(locale).format(local)
        : DateFormat.yMMMd(locale).format(local);
    return '${DabblerType.toWesternDigits(day)} • $clock';
  }
}
