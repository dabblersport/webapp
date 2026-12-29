// KAN-1103: every active sport has five "get ready" cards of its own, in
// English and Arabic, and each fits its card.

import 'package:dabbler/core/utils/sport_background_assets.dart';
import 'package:dabbler/core/utils/sport_keys.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_empty_answer.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_tips.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/l10n/app_localizations_ar.dart';
import 'package:dabbler/l10n/app_localizations_en.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';

void main() {
  setUpAll(loadRenderFonts);
  final arabic = RegExp(r'[\u0600-\u06FF]');

  test('the database keys resolve to the design-system keys', () {
    expect(designSportKey('road_cycling'), 'cycling');
    expect(designSportKey('gym_training'), 'gym');
    expect(designSportKey('Cycling'), 'cycling');
    expect(kActiveSportKeys, hasLength(11));
  });

  for (final AppLocalizations l in <AppLocalizations>[
    AppLocalizationsEn(),
    AppLocalizationsAr(),
  ]) {
    final tag = l.localeName;

    test('11 sports, five cards, the first four their own ($tag)', () {
      final generic = listingTipsFor(l, null);
      final seen = <String>{for (final t in generic) t.text};
      for (final key in kActiveSportKeys) {
        final tips = listingTipsFor(l, key);
        expect(tips, hasLength(5), reason: key);
        expect(tips[1].title, l.play_tip_bring_title);
        expect(tips[2].title, l.play_tip_warmup_title);
        expect(tips[3].title, l.play_tip_mistake_title);
        expect(tips[4], generic.last, reason: 'card 5 is shared');
        for (final t in tips.take(4)) {
          expect(seen.add(t.text), isTrue, reason: '$key reuses "${t.text}"');
          expect(arabic.hasMatch(t.text), tag == 'ar', reason: t.text);
        }
        expect(sportBackgroundAsset(key), isNotNull, reason: key);
      }
      expect(listingTipsFor(l, 'table_tennis'), generic);
    });

    testWidgets('every card shows its whole text at 393 ($tag)', (t) async {
      t.view.physicalSize = const Size(393, 852);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      for (final key in <String?>[null, ...kActiveSportKeys]) {
        final tips = listingTipsFor(l, key);
        for (var i = 0; i < 4; i++) {
          await t.pumpWidget(
            MaterialApp(
              key: ValueKey('$key$i'),
              locale: Locale(tag),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: DabblerDesignSystemTheme.withTokens(renderThemeBase()),
              home: ListingEmptyPage(
                child: ListingGetReady.all(title: 'x', tips: [tips[i]]),
              ),
            ),
          );
          await t.pump();
          final p = t.renderObject<RenderParagraph>(
            find.descendant(
              of: find.text(tips[i].text),
              matching: find.byType(RichText),
              matchRoot: true,
            ),
          );
          expect(
            p.getMaxIntrinsicHeight(p.size.width),
            lessThanOrEqualTo(p.size.height + 0.5),
            reason: '$key card ${i + 1} is cut: ${tips[i].text}',
          );
          expect(find.byType(DabblerCard), findsOneWidget);
        }
      }
    });
  }
}
