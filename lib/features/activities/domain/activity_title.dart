import 'package:dabbler/features/activities/data/models/activity_feed_event.dart';
import 'package:dabbler/l10n/app_localizations.dart';

/// What an Activity log row is called (KAN-1137): the title stored with it, or
/// the app's words for its type. A type the app has no words for reads as it
/// is stored.
String activityTitle(AppLocalizations l, ActivityFeedEvent e) {
  final Object? stored = e.payload?['title'];
  if (stored is String) return stored;
  final String? known = switch ((e.subjectType, e.verb)) {
    ('game', 'created') => l.activity_title_game_created,
    ('game', 'joined') => l.activity_title_game_joined,
    ('game', 'left') => l.activity_title_game_left,
    ('post', 'posted') => l.activity_title_post_posted,
    ('post', 'reposted') => l.activity_title_post_reposted,
    ('post', 'commented') => l.activity_title_post_commented,
    ('social', 'liked') => l.activity_title_social_liked,
    ('social', 'followed') => l.activity_title_social_followed,
    ('social', 'created_meetup') => l.activity_title_meetup_created,
    ('social', 'joined_meetup') => l.activity_title_meetup_joined,
    ('social', 'active') => l.activity_title_social_active,
    ('reward', 'earned') => l.activity_title_reward_earned,
    ('payment', 'payment_succeeded') => l.activity_title_payment_succeeded,
    _ => null,
  };
  if (known != null) return known;
  final String verb = e.verb.replaceAll('_', ' ');
  if (verb.isEmpty) return e.subjectType;
  return '${verb[0].toUpperCase()}${verb.substring(1)} ${e.subjectType}';
}
