// KAN-1096: the clock helper's output for each time format, EN and AR, and one
// widget per area following it.
import 'package:dabbler/core/providers/time_format_provider.dart';
import 'package:dabbler/core/utils/calendar_labels.dart';
import 'package:dabbler/core/utils/clock_format.dart';
import 'package:dabbler/data/models/search/meetup_search_result.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_formatters.dart';
import 'package:dabbler/features/games/data/models/nearby_game_model.dart';
import 'package:dabbler/features/games/presentation/screens/game_composer_screen.dart'
    show ComposerTimeSheet;
import 'package:dabbler/features/games/presentation/widgets/games_listing_card.dart';
import 'package:dabbler/features/home/presentation/widgets/active_event_card.dart';
import 'package:dabbler/features/meetups/domain/models/meetup_models.dart';
import 'package:dabbler/features/meetups/domain/models/meetup_enums.dart';
import 'package:dabbler/features/meetups/presentation/widgets/meetup_upcoming.dart';
import 'package:dabbler/features/messaging/presentation/screens/messages_list_screen.dart';
import 'package:dabbler/features/messaging/presentation/view_models/game_chat_view_state.dart';
import 'package:dabbler/features/messaging/presentation/widgets/game_chat_thread_items.dart';
import 'package:dabbler/features/profile/presentation/screens/settings/notification_settings_rows.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/profile_game_cards.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile_edit/profile_edit_models.dart';
import 'package:dabbler/features/social/presentation/widgets/search_cards.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart' hide HourFormat;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../features/home/home_test_harness.dart';
import '../../features/notifications/notif_row_support.dart';

const _en = Locale('en');
const _ar = Locale('ar');

late BuildContext _ctx;

/// Pumps [child] under the app root's own override for [format].
Future<void> _pump(
  WidgetTester tester,
  Locale locale,
  HourFormat format, [
  Widget child = const SizedBox(),
]) async {
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: DabblerDesignSystemTheme.withTokens(ThemeData.light()),
        builder: (context, child) => MediaQuery(
          data: applyHourFormat(MediaQuery.of(context), format),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) {
              _ctx = context;
              return SingleChildScrollView(child: child);
            },
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

/// Every text on screen, with intl's narrow space read as a plain one.
String _texts(WidgetTester tester) => <String>[
  for (final w in tester.widgetList<RichText>(find.byType(RichText)))
    w.text.toPlainText(),
].join('\n').replaceAll('\u202F', ' ');

String _plain(String s) => s.replaceAll('\u202F', ' ');

void main() {
  // The plain tests format before any widget has loaded the locale data.
  setUpAll(initializeDateFormatting);

  setUpAll(initHomeTestSupabase);

  final at = DateTime(2026, 1, 3, 18, 5);
  final morning = DateTime(2026, 1, 3, 6, 5);

  group('helper output', () {
    for (final (locale, format, pm, am)
        in const <(Locale, HourFormat, String, String)>[
          (_en, HourFormat.h12, '6:05 PM', '6:05 AM'),
          (_en, HourFormat.h24, '18:05', '06:05'),
          (_en, HourFormat.system, '6:05 PM', '6:05 AM'),
          (_ar, HourFormat.h12, '6:05 م', '6:05 ص'),
          (_ar, HourFormat.h24, '18:05', '06:05'),
          (_ar, HourFormat.system, '6:05 م', '6:05 ص'),
        ]) {
      testWidgets('${locale.languageCode} ${format.name}', (tester) async {
        await _pump(tester, locale, format);
        for (final (t, want) in [(at, pm), (morning, am)]) {
          expect(_plain(localeClock(_ctx, t)), want);
          expect(classTime(_ctx, t), want);
          expect(localeTimeChip(_ctx, TimeOfDay.fromDateTime(t)), want);
          expect(
            _plain(notifSettingsClock(_ctx, t.hour * 60 + t.minute)),
            want,
          );
          expect(
            clockFromHm(
              toHm(t),
              locale: locale.languageCode,
              use24h: use24HourClock(_ctx),
            ),
            want,
          );
        }
      });
    }

    test('a stored time that does not parse is shown as it is', () {
      expect(clockFromHm('', use24h: true), '');
      expect(clockFromHm('soon', use24h: false), 'soon');
    });

    test('profile availability hours', () {
      expect(
        [
          for (final h in [0, 9, 12, 17])
            ProfileEditSports.formatHour(h, use24h: false),
        ],
        ['12:00 AM', '9:00 AM', '12:00 PM', '5:00 PM'],
      );
      expect(ProfileEditSports.formatHour(9, use24h: true), '09:00');
    });

    test('messages rows and active card label', () {
      final l = lookupAppLocalizations(_en);
      expect(_plain(messagesListGameTime(at, 'en')!), 'Sat, Jan 3 6:05 PM');
      expect(messagesListGameTime(at, 'en', use24h: true), 'Sat, Jan 3 18:05');
      expect(
        ActiveEventCard.timeLabel(
          l,
          at,
          at.add(const Duration(hours: 3)),
          use24h: true,
        ),
        '18:05',
      );
    });

    test('chat timestamps', () {
      List<DabblerThreadMessage> items(bool use24h) => gameChatThreadItems(
        items: const [
          ChatItem(body: 'a', state: OutgoingState.sending, clientKey: 'k'),
        ],
        l10n: lookupAppLocalizations(_en),
        locale: 'en',
        now: at,
        onRetry: (_) {},
        use24h: use24h,
      ).whereType<DabblerThreadMessage>().toList();
      expect(_plain(items(false).single.timestamp!), '6:05 PM');
      expect(items(true).single.timestamp, '18:05');
    });
  });

  group('widgets follow the choice', () {
    final now = DateTime.now();
    final soon = DateTime(now.year, now.month, now.day + 1, 18, 5);
    final areas = <String, Widget Function()>{
      'game card': () => GamesListingCard(
        game: NearbyGameModel(
          id: 'g1',
          title: 'Padel',
          sportName: 'padel',
          scheduledAt: soon,
          distanceMeters: 0,
          isPublic: true,
        ),
      ),
      'meetups upcoming': () => MeetupUpcoming(
        meetups: [
          MeetupListItem(
            id: 'm1',
            title: 'Run',
            startAt: soon,
            goingCount: 1,
            rsvpPolicy: RsvpPolicy.open,
          ),
        ],
        onOpen: (_) {},
      ),
      'profile game': () => ProfileUpcomingGameCard(
        title: 'Padel',
        startAt: soon,
        isOrganiser: true,
        takesPart: true,
        onTap: () {},
      ),
      'search card': () => SearchMeetupEventCard(
        meetup: MeetupSearchResult(id: 'm1', title: 'Run', startAt: soon),
        query: 'r',
      ),
      'time picker': () => ComposerTimeSheet(
        pending: ValueNotifier(const TimeOfDay(hour: 18, minute: 5)),
      ),
    };
    for (final e in areas.entries) {
      for (final locale in const [_en, _ar]) {
        testWidgets('${e.key} ${locale.languageCode}', (tester) async {
          await _pump(tester, locale, HourFormat.h12, e.value());
          expect(_texts(tester), contains('6:05 '));
          expect(_texts(tester), isNot(contains('18:05')));
          expect(_texts(tester), isNot(matches(RegExp('[٠-٩]'))));
          await _pump(tester, locale, HourFormat.h24, e.value());
          expect(_texts(tester), contains('18:05'));
          expect(_texts(tester), isNot(contains('6:05 ')));
          expect(_texts(tester), isNot(matches(RegExp('[٠-٩]'))));
        });
      }
    }

    for (final (use24h, want) in [(false, '6:05 PM'), (true, '18:05')]) {
      testWidgets('notification meta, 24h $use24h', (tester) async {
        await pumpRows(tester, [
          notif(
            'game.reminder',
            payload: {'start_at': soon.toUtc().toIso8601String()},
          ),
        ], use24h: use24h);
        expect(_texts(tester), contains(want));
      });
    }
  });
}
