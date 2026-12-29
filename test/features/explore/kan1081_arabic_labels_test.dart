/// KAN-1081 QA rework: Arabic labels that showed English.
/// D2 Explore chips/title/filter sheet, D5 format sheet title, D6 sheet Close,
/// D3 the composer sport tile fits its Arabic name.
library;

import 'package:dabbler/core/utils/sport_keys.dart';
import 'package:dabbler/core/widgets/fitted_emoji_tile.dart';
import 'package:dabbler/features/explore/presentation/widgets/explore_filter_labels.dart';
import 'package:dabbler/features/explore/presentation/widgets/sport_specific_filters.dart';
import 'package:dabbler/features/games/presentation/screens/game_composer_screen.dart'
    show composerSportName;
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler/utils/transitions/app_sheet_route.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

late BuildContext _ctx;

Future<void> _pumpAr(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: DabblerDesignSystemTheme.withTokens(ThemeData()),
      home: Scaffold(
        body: Builder(
          builder: (context) {
            _ctx = context;
            return SingleChildScrollView(child: child);
          },
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final ar = lookupAppLocalizations(const Locale('ar'));

  group('D2 Explore', () {
    test('title, chip and sheet strings are Arabic', () {
      expect(ar.explore_title, 'الرياضات');
      expect(ar.explore_filter_title, 'تصفية النتائج');
      expect(ar.explore_filter_apply, 'تطبيق الفلاتر');
      expect(ar.explore_sport_all, 'الكل');
      for (final key in kActiveSportKeys) {
        expect(sportLabel(ar, key), isNot(ar.venue_sport_other), reason: key);
        expect(
          RegExp('[A-Za-z]').hasMatch(sportLabel(ar, key)),
          isFalse,
          reason: key,
        );
      }
      expect(sportLabel(ar, 'Cycling'), ar.venue_sport_cycling);
    });

    test('filter option labels are Arabic, values stay English', () {
      expect(exploreFilterOptionLabel(ar, 'Singles'), 'فردي');
      expect(exploreFilterOptionLabel(ar, 'All'), 'الكل');
      expect(exploreFilterOptionLabel(ar, 'Parking'), 'موقف سيارات');
      expect(exploreFilterOptionLabel(ar, '6 Overs'), '6 أوفر');
      expect(exploreFilterOptionLabel(ar, 'T20'), 'T20');
    });

    testWidgets('sport filter sheet renders Arabic titles and chips', (
      tester,
    ) async {
      await _pumpAr(
        tester,
        SportSpecificFiltersFactory.create(
          sport: 'Padel',
          selectedFilters: const {},
          onFilterChanged: (_, _) {},
        )!,
      );
      expect(find.text('نوع المباراة'), findsOneWidget);
      expect(find.text('فردي'), findsOneWidget);
      expect(find.text('Game Type'), findsNothing);
      expect(find.text('Singles'), findsNothing);
    });
  });

  group('D5 format sheet title', () {
    testWidgets('names the sport in Arabic', (tester) async {
      await _pumpAr(tester, const SizedBox());
      final noAr = composerSportName(_ctx, {
        'sport_key': 'swimming',
        'name_en': 'Swimming',
      });
      expect(noAr, ar.venue_sport_swimming);
      expect(ar.composer_format_title(noAr), isNot(contains('Swimming')));
      expect(
        composerSportName(_ctx, {'name_en': 'Swimming', 'name_ar': 'سباحة'}),
        'سباحة',
      );
    });
  });

  group('D6 sheet Close', () {
    testWidgets('showAppSheet close button reads Arabic', (tester) async {
      await _pumpAr(tester, const SizedBox());
      showAppSheet<void>(
        context: _ctx,
        title: 'x',
        detent: DabblerSheetDetent.content,
        builder: (_) => const Text('body'),
      );
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('إغلاق'), findsOneWidget);
      expect(find.bySemanticsLabel('Close'), findsNothing);
    });
  });

  group('D3 sport tile', () {
    testWidgets('a long Arabic name is scaled to fit, short names untouched', (
      tester,
    ) async {
      final long = FittedEmojiTile.fitScaler(
        'ركوب الدراجات',
        TextDirection.rtl,
        TextScaler.noScaling,
      );
      expect(long, isNot(TextScaler.noScaling));
      final measure = TextPainter(
        text: TextSpan(
          text: 'ركوب الدراجات',
          style: DabblerType.footnote.resolveForDirection(TextDirection.rtl),
        ),
        textDirection: TextDirection.rtl,
        textScaler: long,
      )..layout();
      expect(measure.width, lessThanOrEqualTo(FittedEmojiTile.labelWidth + 1));
      measure.dispose();
      expect(
        FittedEmojiTile.fitScaler(
          'جري',
          TextDirection.rtl,
          TextScaler.noScaling,
        ),
        TextScaler.noScaling,
      );
    });
  });
}
