// KAN-1141: one rule for display names in sign-up, Edit profile and the use
// case, and sport category headings in the app's language.
import 'package:dabbler/core/utils/validators.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/auth_onboarding/presentation/screens/set_username_screen.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile_edit/profile_edit_models.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_harness.dart';
import 'settings_render_support.dart';

/// KAN-1149: the names the CEO gave; the rest show the server's word.
const _named = <String, (String, String)>{
  'team_ball': ('Ball sports', 'رياضات الكورة'),
  'racket': ('Racket sports', 'رياضات المضرب'),
  'water_sport': ('Water sports', 'رياضات مائية'),
  'endurance': ('Endurance', 'رياضات التحمّل'),
  'fitness': ('Gym & Fitness', 'جيم ولياقة'),
};

const _categories = <String>[
  'combat',
  'endurance',
  'equestrian',
  'esport',
  'fitness',
  'mind',
  'mind_body',
  'mind_sport',
  'motorsport',
  'outdoor',
  'precision_sport',
  'racing',
  'racket',
  'team_ball',
  'team_equestrian',
  'team_water',
  'urban',
  'water_activity',
  'water_sport',
  'western',
];

void main() {
  setUpAll(() async {
    await initHomeTestSupabase();
    await loadSettingsFonts();
  });

  final en = lookupAppLocalizations(const Locale('en'));
  final ar = lookupAppLocalizations(const Locale('ar'));

  test('a name of any script is accepted, 2 to 50 characters', () {
    for (final name in [
      'معتز',
      'مُعتَزّ مصطفى',
      'José',
      'José',
      "O'Neil",
      'Anne-Marie',
      'Sam_99.',
      'Al',
      'أبو عمر 7',
      'ي' * 50,
      '🏀' * 50,
    ]) {
      expect(AppValidators.validateName(en, name), isNull, reason: name);
    }
    expect(
      AppValidators.validateName(en, '  '),
      en.set_username_validate_display_required,
    );
    expect(
      AppValidators.validateName(ar, ' م '),
      ar.set_username_validate_display_min,
    );
    expect(
      AppValidators.validateName(ar, 'ي' * 51),
      ar.profile_edit_name_max(50),
    );
  });

  testWidgets('sign-up refuses a name the database would', (tester) async {
    await pumpSettings(tester, const SetUsernameScreen(), const Locale('en'));
    await tester.enterText(find.byType(EditableText).first, 'a' * 51);
    await settleSettings(tester);
    expect(find.text(en.profile_edit_name_max(50)), findsOneWidget);
  });

  test('a cached racket_paddle sport is grouped with racket', () {
    Sport s(String name, String category) =>
        Sport.fromMap({'id': name, 'name_en': name, 'category': category});
    final groups = ProfileEditSports.groupByCategory([
      s('Padel', 'racket_paddle'),
      s('Tennis', 'racket'),
    ]);
    expect(groups.keys, ['Racket']);
    expect(groups['Racket']!.map((x) => x.nameEn), ['Padel', 'Tennis']);
  });

  testWidgets('category headings', (tester) async {
    for (final locale in const [Locale('en'), Locale('ar')]) {
      late BuildContext context;
      await pumpSettings(
        tester,
        Builder(
          key: ValueKey(locale),
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
        locale,
      );
      String title(String category) => ProfileEditSports.categoryTitle(
        context,
        ProfileEditSports.categoryLabel(category),
      );
      for (final c in _categories) {
        final named = _named[c];
        if (named != null) {
          expect(title(c), locale.languageCode == 'en' ? named.$1 : named.$2);
        } else if (locale.languageCode == 'en') {
          // As before: the server's word, in title case.
          final words = c
              .split('_')
              .map((w) => w[0].toUpperCase() + w.substring(1));
          expect(title(c), words.join(' '));
        } else {
          expect(title(c), isNot(matches(RegExp('[A-Za-z]'))), reason: c);
        }
      }
      expect(title('team_moon'), 'Team Moon');
      // Padel's old category, still in a cached row, is racket.
      expect(title('racket_paddle'), title('racket'));
    }
  });
}
