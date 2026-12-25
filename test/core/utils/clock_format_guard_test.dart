// KAN-1096: a clock time is formatted only through
// `lib/core/utils/clock_format.dart`, so it follows Settings > Time format.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// A direct intl clock skeleton, or a hand-written clock pattern.
final _direct = RegExp(
  r'DateFormat\.(j|H)[a-z]*\b|\badd_(j|H)[a-z]*\b|\b(h{1,2}|H{1,2}):mm|DateFormat\([^)]*\bjm\b',
);

/// Files that may keep a direct pattern, each with its reason.
const _allowed = <String, String>{
  'lib/core/utils/clock_format.dart': 'the helper itself',
  'lib/features/admin/presentation/screens/safety_overview_screen.dart':
      'admin-only log stamp, 24-hour in every setting',
  'lib/features/admin/presentation/screens/moderation_queue_screen.dart':
      'admin-only log stamp, 24-hour in every setting',
  'lib/features/games/presentation/widgets/game_composer_error.dart':
      'the daily-limit reset, 24-hour in every setting as shipped',
  'lib/utils/constants/app_constants.dart': 'unused constants, no surface',
};

/// The code of [line]: the part before a `//` comment.
String _code(String line) {
  final i = line.indexOf(RegExp(r'(^|\s)//'));
  return i < 0 ? line : line.substring(0, i);
}

void main() {
  test('no direct clock format outside the helper', () {
    final found = <String>[];
    final hit = <String>{};
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (f.path.startsWith('lib/l10n/')) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (!_direct.hasMatch(_code(lines[i]))) continue;
        hit.add(f.path);
        if (_allowed.containsKey(f.path)) continue;
        found.add('${f.path}:${i + 1}: ${lines[i].trim()}');
      }
    }
    expect(
      found,
      isEmpty,
      reason:
          'Use localeClock / clockFormat / clockPattern / addClock from '
          'lib/core/utils/clock_format.dart',
    );
    expect(
      _allowed.keys.toSet().difference(hit),
      isEmpty,
      reason: 'Remove the allow-list entries that no longer need it',
    );
  });

  test('the guard sees each forbidden form', () {
    for (final s in <String>[
      'DateFormat.jm(locale)',
      'DateFormat.Hm()',
      'DateFormat.MMMd(l).add_jm()',
      "DateFormat('h:mm a')",
      "DateFormat('EEE jm', l)",
      "DateFormat('HH:mm')",
    ]) {
      expect(_direct.hasMatch(_code(s)), isTrue, reason: s);
    }
    expect(_direct.hasMatch(_code('final x = 1; // "HH:mm"')), isFalse);
  });
}
