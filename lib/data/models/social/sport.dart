import 'package:dabbler/core/utils/sport_short_names.dart';
import 'package:dabbler/core/utils/sport_keys.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';

/// Lightweight model for a sport from the `sports` table.
///
/// Used by the sport picker in post creation.
class Sport {
  const Sport({
    required this.id,
    required this.nameEn,
    this.nameAr,
    this.shortNameEn,
    this.shortNameAr,
    this.sportKey,
    this.emoji,
    this.category,
    this.colorCode,
    this.isChallengeSport = false,
    this.canSolo = false,
  });

  final String id;
  final String nameEn;
  final String? nameAr;

  /// `sports.short_name_en` and `short_name_ar`: the name on a chip.
  final String? shortNameEn;
  final String? shortNameAr;
  final String? sportKey; // text key used in sport_profiles.sport_key
  final String? emoji;
  final String? category;
  final String? colorCode;

  /// `sports.is_challenge_sport`: played as a game (Games section).
  final bool isChallengeSport;

  /// `sports.can_solo`: done on your own (Meetups section).
  final bool canSolo;

  /// Returns the locale-appropriate display name. Falls back to English when
  /// the Arabic translation is missing.
  String localizedName(BuildContext context) => localizedSportName(
    AppLocalizations.of(context),
    languageCode: Localizations.localeOf(context).languageCode,
    key: sportKey,
    nameEn: nameEn,
    nameAr: nameAr,
  );

  /// [localizedName] as a chip, tab or tag shows it ([sportChipLabel]).
  String chipName(BuildContext context) => sportChipLabel(
    context,
    localizedName(context),
    key: sportKey,
    shortEn: shortNameEn,
    shortAr: shortNameAr,
  );

  factory Sport.fromMap(Map<String, dynamic> map) {
    return Sport(
      id: map['id'] as String,
      nameEn: (map['name_en'] as String?) ?? '',
      nameAr: map['name_ar'] as String?,
      shortNameEn: map['short_name_en'] as String?,
      shortNameAr: map['short_name_ar'] as String?,
      sportKey: map['sport_key'] as String?,
      emoji: map['emoji'] as String?,
      category: map['category'] as String?,
      colorCode: map['color_code'] as String?,
      isChallengeSport: map['is_challenge_sport'] == true,
      canSolo: map['can_solo'] == true,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'name_en': nameEn,
    'name_ar': nameAr,
    'short_name_en': shortNameEn,
    'short_name_ar': shortNameAr,
    'sport_key': sportKey,
    'emoji': emoji,
    'category': category,
    'color_code': colorCode,
    'is_challenge_sport': isChallengeSport,
    'can_solo': canSolo,
  };

  @override
  String toString() => 'Sport(id: $id, nameEn: $nameEn, emoji: $emoji)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is Sport && other.id == id);

  @override
  int get hashCode => id.hashCode;
}
