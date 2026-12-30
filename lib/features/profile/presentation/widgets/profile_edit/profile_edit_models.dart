import 'package:dabbler/core/utils/clock_format.dart';
import 'package:dabbler/data/models/profile/sports_profile.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';

/// One weekly availability slot on the edit-profile screen.
class ProfileEditTimeSlot {
  const ProfileEditTimeSlot({
    required this.dayOfWeek,
    required this.startHour,
    required this.endHour,
  });

  final int dayOfWeek;
  final int startHour;
  final int endHour;
}

/// The three-part sport helpers the edit screen and its sections share.
/// Pure: they were private methods of the screen before KAN-418 and keep the
/// exact same behaviour.
abstract final class ProfileEditSports {
  /// The group of sports with no category; [categoryTitle] translates it.
  static const String _other = 'Other Sports';

  static String categoryLabel(String? category) {
    final normalized = category?.trim();
    if (normalized == null || normalized.isEmpty) {
      return _other;
    }

    return normalized
        .split(RegExp(r'[_\s]+'))
        .where((part) => part.isNotEmpty)
        .map((part) => part[0].toUpperCase() + part.substring(1))
        .join(' ');
  }

  /// The heading for a [categoryLabel]. Categories come from the server in
  /// English only.
  static String categoryTitle(BuildContext context, String label) =>
      label == _other
      ? AppLocalizations.of(context).profile_edit_other_sports
      : label;

  static List<Sport> sortByCategory(Iterable<Sport> sports) {
    final sortedSports = sports.toList();
    sortedSports.sort((a, b) {
      final categoryCompare = categoryLabel(
        a.category,
      ).compareTo(categoryLabel(b.category));
      if (categoryCompare != 0) {
        return categoryCompare;
      }

      return a.nameEn.compareTo(b.nameEn);
    });
    return sortedSports;
  }

  static Map<String, List<Sport>> groupByCategory(Iterable<Sport> sports) {
    final groupedSports = <String, List<Sport>>{};

    for (final sport in sortByCategory(sports)) {
      final category = categoryLabel(sport.category);
      groupedSports.putIfAbsent(category, () => <Sport>[]).add(sport);
    }

    return groupedSports;
  }

  static String keyOf(Sport sport) =>
      sport.sportKey ?? sport.nameEn.toLowerCase().replaceAll(' ', '_');

  /// The sport's display label. The emoji the old label led with is dropped
  /// (CEO rule: no emoji); the localized name is unchanged.
  static String label(BuildContext context, Sport sport) =>
      sport.localizedName(context).trim();

  static String formatSportKey(String sport) {
    return sport
        .split('_')
        .map((word) => word[0].toUpperCase() + word.substring(1))
        .join(' ');
  }

  static String skillLevelName(BuildContext context, SkillLevel level) {
    final l10n = AppLocalizations.of(context);
    return switch (level) {
      SkillLevel.beginner => l10n.listing_skill_beginner,
      SkillLevel.intermediate => l10n.listing_skill_intermediate,
      SkillLevel.advanced => l10n.listing_skill_advanced,
      SkillLevel.expert => l10n.profile_edit_skill_expert,
    };
  }

  static String formatHour(
    int hour, {
    required bool use24h,
    String locale = 'en',
  }) => clockFromHm(
    toHm(DateTime(2000, 1, 1, hour)),
    locale: locale,
    use24h: use24h,
  );
}
