import 'package:dabbler/core/utils/sport_id_mapping.dart';
import 'package:dabbler/core/utils/sport_background_assets.dart';
import 'package:dabbler/core/utils/sport_keys.dart';
import 'package:dabbler/features/classes/domain/class_models.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_tags.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_parts.dart';
import 'package:dabbler/features/meetups/domain/models/meetup_models.dart';
import 'package:dabbler/features/messaging/presentation/screens/messages_list_screen.dart';
import 'package:dabbler/features/sports/presentation/widgets/sport_artwork.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// KAN-1147: the sport keyed `gym_training` is "Gym & Fitness" /
/// "جيم ولياقة", and "Fitness" / "لياقة" on chips.
void main() {
  const names = [
    'Gym & Fitness',
    'جيم ولياقة',
    'Fitness',
    'لياقة',
    'Gym',
    'جيم',
    'الجيم',
    'gym_training',
  ];
  for (final n in names) {
    test('$n is the gym sport everywhere', () {
      expect(canonicalSportKey(n), 'gym_training');
      expect(designSportKey(n), 'gym');
      expect(SportIdMapping.getSportId(n), SportIdMapping.getSportId('gym'));
      expect(sportEmoji(n), '🏋️');
      expect(isMeetupSport(n), isTrue);
      expect(sportArtworkAsset(n), endsWith('GYM.svg'));
      expect(sportBackgroundAsset(n), endsWith('gym.webp'));
      expect(messagesListSport(n), DabblerSport.gym);
      expect(listingSportFor(n), DabblerSport.gym);
      final sport = ClassSport(id: 's', nameEn: n);
      expect(classDesignSport(sport), DabblerSport.gym);
      expect(classSportKey(sport), 'gym_training');
    });
  }

  test('chips take the short name, every other sport keeps its own', () {
    final en = lookupAppLocalizations(const Locale('en'));
    final ar = lookupAppLocalizations(const Locale('ar'));
    expect(sportLabel(en, 'gym_training'), 'Gym & Fitness');
    expect(sportLabel(ar, 'gym_training'), 'جيم ولياقة');
    expect(sportChipLabel(en, 'Gym & Fitness'), 'Fitness');
    expect(sportChipLabel(ar, 'جيم ولياقة'), 'لياقة');
    expect(sportChipLabel(ar, 'اسم جديد', key: 'gym_training'), 'لياقة');
    for (final key in kActiveSportKeys.where((k) => k != 'gym_training')) {
      final full = sportLabel(ar, key);
      expect(sportChipLabel(ar, full, key: key), full);
    }
  });

  test('a meetup is saved under workout when the sport has it', () {
    MeetupSportVariant v(String id, String? key) =>
        MeetupSportVariant(id: id, sportId: 's', variantKey: key, nameEn: id);
    expect(meetupVariantFor([v('a', 'aerobics'), v('w', 'workout')]).id, 'w');
    expect(meetupVariantFor([v('a', 'aerobics'), v('b', null)]).id, 'a');
    // KAN-1149: not the first by name (10K, Mountain, Open water).
    for (final (first, everyday) in [
      ('running_10k', 'running_5k'),
      ('cycling_mountain', 'cycling_road'),
      ('swimming_open_water', 'swimming_pool_training'),
    ]) {
      expect(meetupVariantFor([v('x', first), v('y', everyday)]).id, 'y');
    }
  });
}
