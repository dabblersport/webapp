import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Fails when a caught error is put into text a person reads. Use `errorText`
/// / `errorDetail` / `authErrorText` (lib/core/errors/error_text.dart), or
/// carry the error itself in the state and let the screen pick the words.

/// `path` or `path:fragment of the line` -> why it is safe.
const Map<String, String> _allowed = <String, String>{
  'lib/features/social/providers/post_composer_providers.dart:'
          's.copyWith(error: err.message)':
      'Validation built three lines above from the app\'s own sentence.',
  'lib/features/social/providers/post_composer_providers.dart:'
          'isSubmitting: false, error: err.message':
      'Same: the circle rule, written in the composer.',
  'lib/features/auth_onboarding/presentation/onboarding_scenarios/profile/'
          'onboarding_welcome_screen.dart:error: f.error.message(':
      'UnifiedOnboardingError.message(l10n) is a localized map, not raw text.',
  'lib/features/profile/presentation/screens/settings/'
          'account_management_screen.dart:Failed to delete account':
      'Thrown to the sheet, which shows errorText(). The delete flow itself '
      'is not touched.',
  'lib/features/games/presentation/screens/game_composer_screen.dart:'
          'raw: e.toString()':
      'GameComposerError.raw is for the log; the screen shows .text(l10n).',
  'lib/features/games/presentation/screens/game_composer_screen.dart:'
          'GameComposerError.fromServer(e.message)':
      'Turns the server code into a GameComposerError with its own words.',
  'lib/features/games/presentation/controllers/game_view_controller.dart:'
          "final msg = e.message.replaceAll('P0001: '":
      'Only switched on; an unknown code becomes kGameActionFailed.',
  'lib/features/moderation/presentation/widgets/report_dialog.dart:'
          'final msg = e.message':
      'Only searched for known refusals; the dialog shows its own sentence.',
};

const String _err = r'(?:e|ex|err|error|failure|f|exception)';

/// An interpolated, stringified or `.message` read of a caught error.
const String _raw =
    '(?:'
    r'\$' // $e
    '$_err'
    r"(?![A-Za-z0-9_])(?!\s*\()"
    '|'
    r'\$\{' // ${e}, ${e.message}, ${e.toString()}
    '$_err'
    r'(?:\.message|\.toString\(\))?\}'
    '|'
    r'(?<![\w.])' // e.toString(), failure.message
    '$_err'
    r'[!?]?\.(?:toString\(\)|message(?!\())'
    ')';

/// Parameters that end up on screen, and the state fields a screen reads.
final RegExp _namedText = RegExp(
  r'\b(?:message|title|text|subtitle|errorText|errorMessage|avatarUploadError|'
  r'label|body|hint|description|fallback|error|feedError|socialError)\s*:\s*'
  "(?:[^,;(){}]|\\([^(),;]*\\)|\\{[^{}]*\\}){0,80}?$_raw",
);

/// Toast helpers, a text widget, an async error state, a message rethrown.
final RegExp _call = RegExp(
  r'(?:\b_?(?:toast|showToast|toastError|errorToast|showOnboardingError|'
  r'showError|handleError)|DabblerText|\bText|\bAsyncError|\bAsyncValue\.error|'
  r'\bthrow Exception)\('
  '[^;{}]{0,120}?$_raw',
);

/// An error handed to a localized string, `l10n.some_key('\$e')`.
final RegExp _l10nArg = RegExp(
  r'\b(?:l|l10n|_l10n|AppLocalizations\.of\(\w+\))\s*\.\w+\(\s*'
  "['\"]?$_raw",
);

/// `_error = e.toString()`, `= failure.message`, and the classic trim.
final RegExp _assigned = RegExp(
  "\\b(?:message|msg|_?\\w*[eE]rror\\w*)\\s*=(?!=)\\s*['\"]?[^;=]{0,60}?$_raw",
);
final RegExp _trim = RegExp(r'''\.replace(?:All|First)\(\s*['"]Exception: ''');

/// Files that hold no text for the screen: they build or log failures.
bool _skipped(String path) =>
    path.contains('/l10n/') ||
    path.endsWith('.g.dart') ||
    path.endsWith('.freezed.dart') ||
    path.contains('/data/') ||
    path.contains('/domain/') ||
    path.contains('/services/') ||
    path.contains('/application/') ||
    path.startsWith('lib/core/fp/') ||
    path == 'lib/main.dart' ||
    path == 'lib/utils/logger.dart';

/// Blank comments, keep offsets and lines.
String _withoutComments(String source) => source.replaceAllMapped(
  RegExp(r'^\s*//.*$', multiLine: true),
  (m) => ' ' * m[0]!.length,
);

final RegExp _logCall = RegExp(
  r'(?:debugPrint|print|log|logRoute|Logger\.\w+|_log\w*)\($',
);

/// The error is inside the log call's own string.
final RegExp _logLine = RegExp(r'^(?:debugPrint|Logger\.\w+)\(');

List<String> findRawErrorText(String path, String source) {
  final code = _withoutComments(source);
  final found = <String>{};
  for (final pattern in [_namedText, _call, _l10nArg, _assigned, _trim]) {
    for (final match in pattern.allMatches(code)) {
      final before = code.substring(0, match.start).trimRight();
      if (_logCall.hasMatch(before)) continue;
      final start = code.lastIndexOf('\n', match.start) + 1;
      final endOf = code.indexOf('\n', match.end);
      final text = code
          .substring(start, endOf < 0 ? code.length : endOf)
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      if (_logLine.hasMatch(text)) continue;
      final line = '\n'.allMatches(code.substring(0, match.start)).length + 1;
      final ok = _allowed.keys.any((entry) {
        final cut = entry.indexOf('.dart') + 5;
        final file = entry.substring(0, cut);
        if (file != path) return false;
        return entry.length == cut || text.contains(entry.substring(cut + 1));
      });
      if (!ok) found.add('$path:$line  $text');
    }
  }
  return found.toList();
}

void main() {
  test('no caught error is put into text a person reads', () {
    final found = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final path = entity.path.replaceAll(r'\', '/');
      if (_skipped(path)) continue;
      found.addAll(findRawErrorText(path, entity.readAsStringSync()));
    }
    expect(
      found,
      isEmpty,
      reason:
          'Use errorText/errorDetail from lib/core/errors/error_text.dart:\n'
          '${found.join('\n')}',
    );
  });

  test('the guard sees the shapes that leaked', () {
    const leaks = <String>[
      "_toast('Failed to resolve report: \$e', DabblerToastTone.error);",
      'text: error.toString(),',
      'title: failure.message,',
      'state = FeedState(error: e.toString());',
      'state = state.copyWith(isLoading: false, error: failure.message);',
      'errorMessage: failure.message,',
      '_toast(failure.message);',
      'setState(() => _error = e.toString());',
      "message: e.toString().replaceFirst('Exception: ', ''),",
      'l10n.acct_email_failed(e.toString())',
      "AppLocalizations.of(context).sports_prefs_load_failed('\$e')",
      "DabblerText('Failed to load vibes: \$e')",
      '(err) => throw Exception(err.message),',
      'AsyncError(f.message, StackTrace.current)',
      "message: 'Error: \${err.message}',",
    ];
    for (final leak in leaks) {
      expect(findRawErrorText('lib/x.dart', leak), isNotEmpty, reason: leak);
    }
    const fine = <String>[
      'text: errorDetail(l, error),',
      'message: errorText(l, e, fallback: l.acct_load_failed),',
      "debugPrint('failed: \$e');",
      "Logger.error('failed', e, st);",
      'state = state.copyWith(error: failure);',
      'throw failure;',
    ];
    for (final ok in fine) {
      expect(findRawErrorText('lib/x.dart', ok), isEmpty, reason: ok);
    }
  });
}
