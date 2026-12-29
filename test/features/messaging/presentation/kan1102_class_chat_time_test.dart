// KAN-1102 (8, 6): a class chat's session time in Messages is on the class's
// own clock (Asia/Dubai, as Classes shows it), not the device's; meetup
// dates use Western digits even where intl would write Arabic-Indic ones.
import 'package:dabbler/features/meetups/presentation/widgets/meetup_formatters.dart';
import 'package:dabbler/features/messaging/presentation/screens/messages_list_screen.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('ar');
    await initializeDateFormatting('ar_EG');
  });

  test('class chat time is the Dubai wall time of the session', () {
    // 14:00 UTC is 18:00 in Dubai, whatever zone the device is in.
    final s = messagesListClassTime(DateTime.utc(2026, 12, 28, 14), 'en')!;
    expect(s, contains('6:00'));
    expect(s, contains('Dec 28'));
    // Across midnight: 22:30 UTC is 02:30 the next day in Dubai.
    final late = messagesListClassTime(
      DateTime.utc(2026, 12, 28, 22, 30),
      'en',
    )!;
    expect(late, contains('Dec 29'));
    expect(late, contains('2:30'));
    expect(messagesListClassTime(null, 'en'), isNull);
  });

  test('meetup day label keeps Western digits', () {
    final l = lookupAppLocalizations(const Locale('ar'));
    final s = meetupDayLabel(
      l,
      DateTime(2030, 3, 14, 16),
      DateTime(2030, 3, 1),
      'ar_EG',
    );
    expect(s, contains('14'));
    expect(RegExp('[\u0660-\u0669\u06F0-\u06F9]').hasMatch(s), isFalse);
  });
}
