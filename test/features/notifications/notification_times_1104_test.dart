// KAN-1104: the times inside a notice follow Settings > Time format when the
// row carries the raw times; an older row keeps the server's text.
import 'package:dabbler/features/notifications/domain/notification_times.dart';
import 'package:dabbler/features/notifications/presentation/widgets/notif_visual.dart';
import 'package:dabbler/features/notifications/data/models/notification_model.dart';
import 'package:dabbler/l10n/app_localizations_ar.dart';
import 'package:dabbler/l10n/app_localizations_en.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'notif_row_support.dart';

const _reminder = <String, dynamic>{
  'title_en': 'Coffee run',
  'title_ar': 'قهوة وجري',
  'time_en': '7:00 PM',
  'time_ar': '7:00 م',
  'when_en': 'tomorrow at 7:00 PM',
  'when_ar': 'بكرة الساعة 7:00 م',
  'starts_at': '2027-01-05T15:00:00+00:00',
  'tz': 'Asia/Dubai',
};

const _moved = <String, dynamic>{
  'title': 'Padel night',
  'old_en': 'Fri 20 Nov, 09:00–12:30 · Al Quoz',
  'new_en': 'Fri 20 Nov, 15:00–17:00 · Marina',
  'old_ar': 'الجمعة 20 نوفمبر، 09:00–12:30',
  'new_ar': 'الجمعة 20 نوفمبر، 15:00–17:00',
  'old_at': '2026-11-20T05:00:00+00:00',
  'old_end_at': '2026-11-20T08:30:00+00:00',
  'new_at': '2026-11-20T11:00:00+00:00',
  'new_end_at': '2026-11-20T13:00:00+00:00',
  'tz': 'Asia/Dubai',
};

const _rescheduled = <String, dynamic>{
  'title': 'Yoga',
  'when_en': 'Wed 6 Jan, 8:30 PM',
  'when_ar': 'الأربع 6 يناير الساعة 8:30 م',
  'old_when_en': 'Tue 5 Jan, 7:00 AM',
  'old_when_ar': 'التلات 5 يناير الساعة 7:00 ص',
  'leave_line_en': "Can't make it? Leave up to 12 hours before it starts.",
  'leave_line_ar': 'مش هتقدر تحضر؟ تقدر تنسحب لحد 12 ساعة قبل البداية.',
  'when_at': '2027-01-06T16:30:00+00:00',
  'old_when_at': '2027-01-05T03:00:00+00:00',
  'tz': 'Asia/Dubai',
};

AppNotification _v2(String kind, Map<String, dynamic> args) => AppNotification(
  id: '1',
  toUserId: 'me',
  kindKey: kind,
  title: 'server title',
  body: 'server body',
  args: args,
  schemaVersion: 2,
  createdAt: DateTime(2027),
);

void main() {
  setUpAll(initializeDateFormatting);
  final en = AppLocalizationsEn();
  final ar = AppLocalizationsAr();

  Map<String, String> clocks(
    Map<String, dynamic> args, {
    String locale = 'en',
    bool use24h = true,
  }) => notificationClockArgs(args, locale: locale, use24h: use24h);

  test('a reminder reads in the 24-hour clock, both languages', () {
    expect(clocks(_reminder), {
      'time_en': '19:00',
      'when_en': 'tomorrow at 19:00',
    });
    expect(clocks(_reminder, locale: 'ar'), {
      'time_ar': '19:00',
      'when_ar': 'بكرة الساعة 19:00',
    });
    // Already the reader's format: nothing to change.
    expect(clocks(_reminder, use24h: false), isEmpty);
  });

  test('a time change reads in the 12-hour clock, both ends', () {
    expect(clocks(_moved, use24h: false), {
      'old_en': 'Fri 20 Nov, 9:00 AM–12:30 PM · Al Quoz',
      'new_en': 'Fri 20 Nov, 3:00 PM–5:00 PM · Marina',
    });
    expect(clocks(_moved, locale: 'ar', use24h: false), {
      'old_ar': 'الجمعة 20 نوفمبر، 9:00 ص–12:30 م',
      'new_ar': 'الجمعة 20 نوفمبر، 3:00 م–5:00 م',
    });
  });

  test('without the raw time, the zone or a clock the text stays', () {
    Map<String, dynamic> without(String k) => {..._reminder}..remove(k);
    expect(clocks(without('starts_at')), isEmpty);
    expect(clocks(without('tz')), isEmpty);
    expect(clocks({..._reminder, 'tz': 'Europe/London'}), isEmpty);
    expect(clocks({..._reminder, 'tz': 'Africa/Cairo'}), isEmpty);
    expect(
      clocks({..._reminder, 'time_en': null, 'when_en': 'in 2 hours'}),
      isEmpty,
    );
  });

  test('the inbox card uses them: title, change and body', () {
    String head(Map<String, dynamic> args) {
      final h = NotifCardView.of(
        en,
        _v2('meetup.reminder', args),
        use24h: true,
      ).head();
      return '${h.actor} ${h.verb}'.trim();
    }

    expect(head(_reminder), contains('19:00'));
    // A row from before KAN-1104.
    expect(head({..._reminder}..remove('tz')), contains('7:00 PM'));

    final change = NotifCardView.of(
      en,
      _v2('game.time_changed', _moved),
      use24h: false,
    ).change!;
    expect(change.to, 'Fri 20 Nov, 3:00 PM–5:00 PM · Marina');

    expect(
      NotifCardView.of(
        ar,
        _v2('class.rescheduled', _rescheduled),
        use24h: true,
      ).sub,
      'الميعاد الجديد: الأربع 6 يناير الساعة 20:30 '
      '(كان التلات 5 يناير الساعة 07:00). '
      'مش هتقدر تحضر؟ تقدر تنسحب لحد 12 ساعة قبل البداية.',
    );
    // No arguments at all: the server's body.
    expect(
      NotifCardView.of(
        en,
        _v2('class.rescheduled', const {'title': 'Yoga'}),
        use24h: true,
      ).sub,
      'server body',
    );
  });

  testWidgets('the row follows the phone or app setting', (tester) async {
    await pumpRows(tester, [_v2('game.time_changed', _moved)], use24h: false);
    expect(
      find.textContaining('3:00 PM–5:00 PM', findRichText: true),
      findsWidgets,
    );
  });
}
