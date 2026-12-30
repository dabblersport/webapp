// KAN-1142: a toast with a button leaves in time and with its page, and the
// English and formal Arabic that was left.
import 'dart:io';

import 'package:dabbler/core/feedback/page_toast.dart';
import 'package:dabbler/features/auth_onboarding/presentation/service_region_labels.dart';
import 'package:dabbler/features/profile/presentation/screens/settings/settings_sheets.dart';
import 'package:dabbler/features/profile/presentation/screens/theme_settings_screen.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile_edit/profile_edit_fields.dart';
import 'package:dabbler/features/social/presentation/widgets/composer_posted_from_sheet.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../web_layout_4/app_support.dart' as app;
import 'settings_render_support.dart';

const _ar = Locale('ar');

void main() {
  setUpAll(() async {
    await app.initApp();
    await loadSettingsFonts();
  });

  final ar = lookupAppLocalizations(_ar);

  group('a toast whose button acts on a page', () {
    late NavigatorState nav;
    int retried = 0;

    Future<void> open(WidgetTester tester) async {
      retried = 0;
      await pumpSettings(tester, const SizedBox(), const Locale('en'));
      nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      late BuildContext page;
      nav.push(
        MaterialPageRoute<void>(
          builder: (c) {
            page = c;
            return const SizedBox();
          },
        ),
      );
      await tester.pumpAndSettle();
      showPageToast(
        page,
        DabblerToastSpec(
          message: 'failed',
          tone: DabblerToastTone.error,
          action: DabblerToastAction(
            label: 'Retry',
            onPressed: () => retried++,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('failed'), findsOneWidget);
    }

    testWidgets('goes with the page, and its button is then safe', (
      tester,
    ) async {
      await open(tester);
      final press = tester
          .widget<DabblerToast>(find.byType(DabblerToast))
          .action!
          .onPressed!;
      nav.pop();
      await tester.pumpAndSettle();
      expect(find.text('failed'), findsNothing);
      press();
      expect(retried, 0);
    });

    testWidgets('works while the page is there', (tester) async {
      await open(tester);
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(retried, 1);
    });
  });

  for (final size in [app.phone, app.wide]) {
    testWidgets('the hashtag Retry toast leaves in time and with its page '
        '${size.width}', (tester) async {
      Future<void> fail() async {
        app.router.push('/hashtag/padel');
        await app.settle(tester);
        await tester.tap(find.text('Follow'));
        await app.settle(tester);
        expect(find.text('Retry'), findsOneWidget);
      }

      await app.openApp(tester, size: size, at: '/settings');
      await fail();
      app.router.go('/about/terms');
      await app.settle(tester);
      expect(find.text('Retry'), findsNothing);
      await fail();
      await tester.pump(DabblerToastSpec.actionDuration);
      await app.settle(tester);
      expect(find.text('Retry'), findsNothing);
      await app.closeApp(tester);
    });
  }

  testWidgets('the date of birth button is named in Arabic', (tester) async {
    await pumpSettings(
      tester,
      Material(
        child: ProfileEditDobField(
          value: DateTime(1990),
          minimum: DateTime(1950),
          maximum: DateTime(2010),
          onOpenPicker: () {},
          onChanged: (_) {},
        ),
      ),
      _ar,
    );
    expect(find.bySemanticsLabel(ar.date_field_open), findsOneWidget);
    expect(find.bySemanticsLabel('Open picker'), findsNothing);
  });

  testWidgets('Appearance names the colours in Arabic', (tester) async {
    await pumpSettings(tester, const ThemeSettingsScreen(), _ar);
    for (final name in ['Main', 'Social', 'Sports', 'Activity', 'Profile']) {
      expect(find.textContaining(name), findsNothing, reason: name);
    }
    expect(find.text(ar.appr_color_use(ar.appr_color_main)), findsOneWidget);
  });

  testWidgets('the language sheet has no English above العربية', (
    tester,
  ) async {
    late BuildContext context;
    late WidgetRef ref;
    await pumpSettings(
      tester,
      Consumer(
        builder: (c, r, _) {
          context = c;
          ref = r;
          return const SizedBox();
        },
      ),
      _ar,
    );
    showSettingsLanguageRegionSheet(context, ref);
    await tester.pumpAndSettle();
    expect(find.text('Arabic'), findsNothing);
    expect(find.text('العربية'), findsWidgets);
  });

  test('cities in the composer are found in Arabic', () {
    expect(composerPostedFromCities('dubai'), ['Dubai']);
    expect(composerPostedFromCities('دبي'), isEmpty);
    expect(
      composerPostedFromCities('دبي', shown: (c) => c == 'Dubai' ? 'دبي' : c),
      ['Dubai'],
    );
  });

  test('a country is shown in Arabic and stored as it was', () {
    const uae = 'United Arab Emirates';
    expect(countryName(ar, uae), 'الإمارات');
    expect(storedCountryName(ar, countryName(ar, uae)), uae);
    expect(countryName(ar, 'France'), 'France');
    expect(storedCountryName(ar, 'France'), 'France');
    expect(countryName(ar, ''), '');
  });

  test('every search and date field names its button in the app language', () {
    final bare = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final source = f.readAsStringSync();
      for (final (use, label) in const [
        (r'DabblerSearchField\(', 'clearLabel:'),
        (r'variant: DabblerTextFieldVariant\.search', 'clearLabel:'),
        (r'Dabbler(Date|Time)Field\(', 'openLabel:'),
      ]) {
        final uses = RegExp(use).allMatches(source).length;
        if (uses > label.allMatches(source).length) bare.add(f.path);
      }
    }
    expect(bare, isEmpty);
  });

  test('Egyptian words', () {
    expect(ar.listing_this_week, 'الأسبوع ده');
    expect(ar.sfx_this_week, 'الأسبوع ده');
    expect(ar.listing_badge_open_now, 'مفتوح دلوقتي');
    expect(ar.settings_section_about, 'عن دابلر');
  });
}
