// KAN-1101: a filter chip's remove glyph is named in the app's language.
import 'dart:io';

import 'package:dabbler/features/explore/presentation/widgets/listing_filter_item.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../profile/profile_render_support.dart';

void main() {
  setUpAll(loadProfileFonts);

  for (final (String locale, String label, String spoken)
      in const <(String, String, String)>[
        ('en', 'Advanced', 'Remove Advanced'),
        ('ar', 'متقدم', 'إزالة متقدم'),
      ]) {
    testWidgets('remove label in $locale', (tester) async {
      final SemanticsHandle handle = tester.ensureSemantics();
      int removed = 0;
      await pumpProfileScreen(
        tester,
        Builder(
          builder: (context) => DabblerFilterRail(
            clearAllLabel: 'x',
            items: <DabblerFilterRailItem>[
              listingFilterItem(
                AppLocalizations.of(context),
                label: label,
                onRemove: () => removed++,
              ),
            ],
          ),
        ),
        Locale(locale),
      );
      expect(find.bySemanticsLabel(spoken), findsOneWidget);
      await tester.tap(find.bySemanticsLabel(spoken));
      expect(removed, 1);
      handle.dispose();
    });
  }

  test('no rail item in lib/ falls back to the English default', () {
    final List<String> bare = <String>[
      for (final FileSystemEntity f in Directory(
        'lib',
      ).listSync(recursive: true))
        if (f is File && f.path.endsWith('.dart'))
          for (final Match m in RegExp(
            r'\bDabblerFilterRailItem\((?!\{)([\s\S]{0,400}?)onRemove:',
          ).allMatches(f.readAsStringSync()))
            if (!m.group(1)!.contains('removeSemanticLabel:')) f.path,
    ];
    expect(bare, isEmpty);
  });
}
