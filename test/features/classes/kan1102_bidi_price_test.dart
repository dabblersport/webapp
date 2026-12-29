import 'dart:io';

import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_formatters.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_info_cards.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/l10n/app_localizations_ar.dart';
import 'package:dabbler/l10n/app_localizations_en.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('KAN-1102 class prices use the listing currency format', () {
    test('AR shows د.إ, not درهم', () {
      final l = AppLocalizationsAr();
      expect(classPrice(l, 60), l.listing_price_aed('60'));
      expect(classPrice(l, 60), contains('د.إ'));
      expect(classPrice(l, 60), '60 د.إ');
      expect(classPrice(l, 60), isNot(contains('درهم')));
    });
    test('EN shows AED', () {
      expect(classPrice(AppLocalizationsEn(), 62.5), 'AED 62.50');
    });
  });

  testWidgets('KAN-1102 English about text lays out LTR in AR', (t) async {
    const body = 'Bring water and shoes.';
    await t.pumpWidget(
      MaterialApp(
        theme: DabblerDesignSystemTheme.withTokens(ThemeData.light()),
        locale: Locale('ar'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: ClassAboutBlock(text: body)),
      ),
    );
    await t.pumpAndSettle();
    expect(Directionality.of(t.element(find.text(body))), TextDirection.ltr);
    expect(
      Directionality.of(t.element(find.byType(ClassAboutBlock))),
      TextDirection.rtl,
    );
  });

  test('KAN-1102 meetup and venue descriptions are direction-wrapped', () {
    final meetup = File(
      'lib/features/meetups/presentation/screens/meetup_detail_screen.dart',
    ).readAsStringSync();
    expect(
      RegExp(
        r'DabblerContentDirection\(\s*text: c\.description',
      ).hasMatch(meetup),
      isTrue,
    );
    final venue = File(
      'lib/features/venues/presentation/screens/venue_detail_screen.dart',
    ).readAsStringSync();
    expect(
      RegExp(
        r'DabblerContentDirection\(\s*text: venue\.description',
      ).hasMatch(venue),
      isTrue,
    );
  });
}
