// KAN-1101: Messages prints its dates in Western digits in Arabic, the clock
// and the calendar part alike.
import 'package:dabbler/features/messaging/presentation/screens/messages_list_screen.dart';
import 'package:dabbler/features/messaging/presentation/view_models/game_chat_view_state.dart';
import 'package:dabbler/features/messaging/presentation/widgets/game_chat_thread_items.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart' show DateFormat;

void main() {
  final RegExp arabicIndic = RegExp('[\u0660-\u0669\u06F0-\u06F9]');

  testWidgets('class and game rows in Arabic', (tester) async {
    // The app's localizations bring the `ar` symbols with Arabic-Indic digits.
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: SizedBox.shrink(),
      ),
    );
    await tester.pump();
    final DateTime at = DateTime.utc(2026, 12, 28, 14);
    expect(DateFormat.MMMEd('ar').format(at), matches(arabicIndic));
    for (final bool h24 in <bool>[false, true]) {
      for (final String s in <String>[
        messagesListClassTime(at, 'ar', use24h: h24)!,
        messagesListGameTime(at, 'ar', use24h: h24)!,
      ]) {
        expect(s, isNot(matches(arabicIndic)));
        expect(s, contains('28'));
      }
    }
  });

  testWidgets('the thread\'s date line in Arabic', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: SizedBox.shrink(),
      ),
    );
    await tester.pump();
    final List<DabblerThreadDate> dates = gameChatThreadItems(
      items: const <ChatItem>[
        ChatItem(body: 'a', state: OutgoingState.sending, clientKey: 'k'),
      ],
      l10n: lookupAppLocalizations(const Locale('ar')),
      locale: 'ar',
      now: DateTime(2026, 12, 28),
      gameEndAt: DateTime(2026, 11, 23, 20),
      onRetry: (_) {},
    ).whereType<DabblerThreadDate>().toList();
    expect(dates, isNotEmpty);
    expect(dates.first.label, contains('23'));
    expect(dates.first.label, isNot(matches(arabicIndic)));
  });
}
