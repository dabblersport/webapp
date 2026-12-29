// KAN-1086 QA: class times are Asia/Dubai wall times on every device. Run
// with any `TZ` (e.g. `TZ=America/New_York flutter test ...`): nothing here
// depends on the machine's zone.
import 'package:dabbler/features/classes/domain/class_draft.dart';
import 'package:dabbler/features/classes/domain/class_draft_edit.dart';
import 'package:dabbler/features/classes/domain/class_models.dart';
import 'package:dabbler/features/classes/domain/class_zone.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_formatters.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'classes_harness.dart';

void main() {
  const zone = ClassZone.dubai;

  test('wall and UTC convert with the zone offset, not the device', () {
    final utc = DateTime.utc(2030, 1, 7, 14);
    expect(zone.wall(utc), DateTime(2030, 1, 7, 18));
    expect(zone.wall(utc.toLocal()), DateTime(2030, 1, 7, 18));
    expect(zone.toUtc(DateTime(2030, 1, 7, 18)), utc);
    // Past midnight in Dubai is still the previous day in UTC.
    expect(zone.toUtc(DateTime(2030, 1, 8, 1)), DateTime.utc(2030, 1, 7, 21));
  });

  test('a class entered as 6:00 PM is 18:00 Dubai (14:00Z), like a course', () {
    final d = ClassDraft()
      ..sportId = 's1'
      ..title = 'Padel'
      ..pinLat = 25.1
      ..pinLng = 55.2
      ..date = DateTime(2030, 1, 7)
      ..startMinutes = 18 * 60
      ..durationMinutes = 60
      ..priceAed = 50;
    final p = d.classParams('me', 'r1');
    expect(p['p_start_at'], '2030-01-07T14:00:00.000Z');
    expect(p['p_end_at'], '2030-01-07T15:00:00.000Z');
    d
      ..type = ClassDraftType.course
      ..weekdays.add(1);
    expect(d.courseParams('me', 'r1')['p_start_time'], '18:00');
  });

  test('a stored class reads back as 6:00 PM Dubai and edits as such', () {
    final c = ClassDetail.fromJson(classRow(start: DateTime(2030, 1, 7, 18)));
    expect(c.startAt, DateTime(2030, 1, 7, 18));
    final e = ClassEdit.ofClass(c);
    expect(e.draft.date, DateTime(2030, 1, 7));
    expect(e.draft.startMinutes, 18 * 60);
    expect(e.draft.durationMinutes, 60);
    // Unchanged schedule: nothing to send.
    expect(e.params().containsKey('p_start_at'), isFalse);
    e.draft.startMinutes = 19 * 60;
    expect(e.params()['p_start_at'], '2030-01-07T15:00:00.000Z');
  });

  group('formatters', () {
    setUpAll(initializeDateFormatting);

    Future<String> fmt(WidgetTester tester, Locale locale) async {
      late String out;
      await tester.pumpWidget(
        Localizations(
          locale: locale,
          delegates: const <LocalizationsDelegate<dynamic>>[
            DefaultWidgetsLocalizations.delegate,
          ],
          child: Builder(
            builder: (context) {
              final at = DateTime(2030, 12, 29, 18);
              out = '${classShortDay(context, at)} · ${classTime(context, at)}';
              return const SizedBox();
            },
          ),
        ),
      );
      // intl puts a narrow no-break space before AM/PM.
      return out.replaceAll(RegExp('[\u00a0\u202f]'), ' ');
    }

    testWidgets('Western digits in Arabic, whatever the region', (
      tester,
    ) async {
      expect(await fmt(tester, const Locale('en')), '29 Dec · 6:00 PM');
      expect(await fmt(tester, const Locale('ar')), '29 ديسمبر · 6:00 م');
      expect(await fmt(tester, const Locale('ar', 'EG')), '29 ديسمبر · 6:00 م');
    });
  });

  test('classWesternDigits', () {
    expect(classWesternDigits('٢٩ · ٦:٠٠ ۱۲'), '29 · 6:00 12');
  });
}
