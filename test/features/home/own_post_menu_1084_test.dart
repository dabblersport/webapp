import 'package:dabbler/data/models/social/post.dart';
import 'package:dabbler/data/models/social/post_enums.dart';
import 'package:dabbler/features/home/presentation/widgets/home_post_row.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/social/providers/post_providers.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'home_test_harness.dart';
import '../../support/render_mode.dart';

/// KAN-1084: "More options" on your own post offers Delete (with a
/// confirmation) and never Report; someone else's post keeps Report/Block.
final Post _post = Post(
  id: 'p1',
  authorProfileId: 'me',
  authorUserId: 'user1',
  authorDisplayName: 'Suraj Mehta',
  kind: PostKind.original,
  visibility: PostVisibility.public,
  postType: PostType.dab,
  personaTypeSnapshot: 'player',
  body: 'Anyone playing cricket?',
  likeCount: 0,
  commentCount: 0,
  createdAt: DateTime.now().subtract(const Duration(hours: 2)),
  updatedAt: DateTime.now(),
);

Future<void> _pump(WidgetTester tester, Locale locale, String me) async {
  tester.view.physicalSize = const Size(393, 852);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        hasLikedProvider.overrideWith((ref, id) async => false),
        hasRepostedProvider.overrideWith((ref, id) async => false),
        myReactionsProvider.overrideWith((ref, id) async => <String>{}),
        myProfileIdProvider.overrideWith((ref) async => me),
        sportsProvider.overrideWith((ref) async => []),
        vibesProvider.overrideWith((ref) async => []),
      ],
      child: MaterialApp(
        builder: (context, child) => DabblerToastProvider(child: child!),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: DabblerDesignSystemTheme.withFonts(
          DabblerDesignSystemTheme.withTokens(renderThemeBase()),
          locale: locale,
        ),
        home: Material(
          child: SingleChildScrollView(child: HomePostRow(post: _post)),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> _openMore(WidgetTester tester, AppLocalizations l10n) async {
  await tester.tap(find.bySemanticsLabel(l10n.home_post_action_more).first);
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(initHomeTestSupabase);

  for (final Locale locale in const <Locale>[Locale('en'), Locale('ar')]) {
    final AppLocalizations l10n = lookupAppLocalizations(locale);
    final String tag = locale.languageCode;

    testWidgets('own post: Delete with confirmation, no Report — $tag', (
      tester,
    ) async {
      await _pump(tester, locale, 'me');
      // The feed card labels the author Contributor, never Player.
      expect(find.text(l10n.persona_label_contributor), findsWidgets);
      await _openMore(tester, l10n);
      expect(find.text(l10n.post_detail_delete_post), findsOneWidget);
      expect(find.text(l10n.home_post_report), findsNothing);
      expect(find.text(l10n.home_post_block), findsNothing);
      await tester.tap(find.text(l10n.post_detail_delete_post));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text(l10n.post_delete_confirm_title), findsOneWidget);
      expect(find.text(l10n.post_delete_confirm_action), findsOneWidget);
    });

    testWidgets("someone else's post: Report and Block, no Delete — $tag", (
      tester,
    ) async {
      await _pump(tester, locale, 'someone-else');
      await _openMore(tester, l10n);
      expect(find.text(l10n.home_post_report), findsOneWidget);
      expect(find.text(l10n.home_post_block), findsOneWidget);
      expect(find.text(l10n.post_detail_delete_post), findsNothing);
    });
  }
}
