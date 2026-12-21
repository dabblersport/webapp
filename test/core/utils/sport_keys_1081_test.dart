import 'dart:io';

import 'package:dabbler/core/config/sport_filters_config.dart';
import 'package:dabbler/core/utils/sport_background_assets.dart';
import 'package:dabbler/core/utils/sport_id_mapping.dart';
import 'package:dabbler/core/utils/sport_keys.dart';
import 'package:dabbler/data/models/core/match_model.dart';
import 'package:dabbler/features/auth_onboarding/presentation/widgets/onboarding_step_frame.dart';
import 'package:dabbler/features/social/presentation/composer_emoji.dart';
import 'package:dabbler/features/sports/presentation/widgets/sport_artwork.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// KAN-1081: every active sport resolves everywhere, by every spelling.
void main() {
  const labelsEn = <String, String>{
    'football': 'Football',
    'padel': 'Padel',
    'cricket': 'Cricket',
    'gym_training': 'Gym',
    'badminton': 'Badminton',
    'basketball': 'Basketball',
    'road_cycling': 'Cycling',
    'running': 'Running',
    'swimming': 'Swimming',
    'tennis': 'Tennis',
    'volleyball': 'Volleyball',
  };
  const labelsAr = <String, String>{
    'gym_training': 'الجيم',
    'badminton': 'الريشة الطائرة',
    'basketball': 'كرة السلة',
    'road_cycling': 'ركوب الدراجات',
    'running': 'الجري',
    'swimming': 'السباحة',
    'tennis': 'التنس',
    'volleyball': 'الكرة الطائرة',
  };

  test('eleven active sports', () {
    expect(kActiveSportKeys.toSet(), labelsEn.keys.toSet());
  });

  test('aliases resolve to the database key', () {
    expect(canonicalSportKey('Cycling'), 'road_cycling');
    expect(canonicalSportKey('cycling'), 'road_cycling');
    expect(canonicalSportKey('Cycling (Road)'), 'road_cycling');
    expect(canonicalSportKey('gym'), 'gym_training');
    expect(canonicalSportKey('GYM'), 'gym_training');
    expect(canonicalSportKey('soccer'), 'football');
    expect(canonicalSportKey(''), isNull);
    expect(designSportKey('road_cycling'), 'cycling');
    expect(designSportKey('gym_training'), 'gym');
  });

  for (final key in kActiveSportKeys) {
    test('$key resolves label, icon, background, card, emoji, format', () {
      final en = lookupAppLocalizations(const Locale('en'));
      final ar = lookupAppLocalizations(const Locale('ar'));
      expect(sportLabel(en, key), labelsEn[key], reason: key);
      expect(sportLabel(en, key), isNot(en.venue_sport_other));
      expect(sportLabel(ar, key), isNot(ar.venue_sport_other));
      if (labelsAr[key] != null) expect(sportLabel(ar, key), labelsAr[key]);

      final art = sportArtworkAsset(key);
      expect(art, isNotNull, reason: key);
      expect(File(art!).existsSync(), isTrue, reason: art);

      final bg = sportBackgroundAsset(key);
      expect(bg, isNotNull, reason: key);
      expect(File(bg!).existsSync(), isTrue, reason: bg);
      final card = sportCardAsset(key);
      expect(card, isNotNull, reason: key);
      expect(File(card!).existsSync(), isTrue, reason: card);

      expect(DabblerSport.fromKey(designSportKey(key)!), isNotNull);
      expect(dsSportFromKeys(key, null), isNotNull, reason: key);

      expect(sportEmoji(key), isNotNull, reason: key);
      expect(composerSportEmoji(key), sportEmoji(key));

      expect(GameFormats.getFormatsForSport(key), isNotEmpty, reason: key);
      expect(SportFiltersConfig.hasSportSpecificFilters(key), isTrue);
      expect(SportIdMapping.getSportId(key), isNotNull, reason: key);
    });
  }

  test('each active sport has its own emoji; padel shares tennis', () {
    final emojis = [
      for (final k in kActiveSportKeys)
        if (k != 'padel') sportEmoji(k),
    ];
    expect(emojis.toSet().length, kActiveSportKeys.length - 1);
    expect(sportEmoji('tennis'), '🎾');
    expect(sportEmoji('padel'), sportEmoji('tennis'));
    expect(sportEmoji('badminton'), '🏸');
    expect(sportEmoji('basketball'), '🏀');
    expect(sportEmoji('cycling'), '🚴');
    expect(sportEmoji('running'), '🏃');
    expect(sportEmoji('swimming'), '🏊');
    expect(sportEmoji('volleyball'), '🏐');
  });

  test('meetups only for solo sports; games for all', () {
    for (final k in ['running', 'road_cycling', 'swimming', 'gym_training']) {
      expect(isMeetupSport(k), isTrue, reason: k);
    }
    for (final k in [
      'badminton',
      'basketball',
      'tennis',
      'volleyball',
      'football',
      'padel',
      'cricket',
    ]) {
      expect(isMeetupSport(k), isFalse, reason: k);
    }
    expect(isMeetupSport('Cycling'), isTrue);
  });
}
