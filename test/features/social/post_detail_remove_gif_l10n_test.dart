// The attached GIF's remove label is translated (it was fixed English).
import 'dart:io';
import 'dart:ui';

import 'package:dabbler/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Remove GIF follows the language', () {
    String label(String code) =>
        lookupAppLocalizations(Locale(code)).post_detail_remove_gif;
    expect(label('en'), 'Remove GIF');
    expect(label('ar'), 'شيل الـ GIF');
    expect(
      File(
        'lib/features/social/presentation/screens/post_detail_screen.dart',
      ).readAsStringSync(),
      isNot(contains("'Remove GIF'")),
    );
  });
}
