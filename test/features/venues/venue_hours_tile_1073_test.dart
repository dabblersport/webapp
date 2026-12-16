import 'package:dabbler/data/models/games/venue.dart';
import 'package:dabbler/features/venues/domain/venue_open_hours.dart';
import 'package:dabbler/features/venues/presentation/widgets/venue_hours_tile.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Venue _venue({
  String open = '08:00',
  String close = '22:00',
  List<VenueHoursRow> rows = const [],
}) => Venue(
  id: 'v',
  name: 'V',
  description: '',
  addressLine1: '',
  city: 'Dubai',
  state: '',
  country: 'AE',
  postalCode: '',
  latitude: 0,
  longitude: 0,
  openingTime: open,
  closingTime: close,
  timeZone: 'Asia/Dubai',
  openingHours: rows,
  rating: 0,
  totalRatings: 0,
  pricePerHour: 0,
  currency: 'AED',
  supportedSports: const [],
  amenities: const [],
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

/// Dubai wall clock (UTC+4) on Wednesday 2026-12-02 at [h]:[m].
DateTime _dubai(int h, [int m = 0, int day = 2]) =>
    DateTime.utc(2026, 12, day, h, m).subtract(const Duration(hours: 4));

Future<void> _pump(
  WidgetTester tester,
  Locale locale,
  Venue venue,
  DateTime now,
) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: DabblerDesignSystemTheme.withTokens(ThemeData()),
      home: Builder(
        builder: (context) => Center(
          child: SizedBox(
            width: 380,
            child: DabblerStatGrid(
              rowExtent: DabblerStatGrid.detailsRowHeight,
              children: [venueHoursTile(context, venue, now: now)],
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

/// [find.text] that ignores which space intl puts before AM/PM (U+202F).
Finder _text(String s) => find.byWidgetPredicate((w) {
  final data = w is Text ? (w.data ?? w.textSpan?.toPlainText()) : null;
  return data != null && data.replaceAll(RegExp(r'[\u00A0\u202F]'), ' ') == s;
}, description: 'text "$s"');

const _en = Locale('en');
const _ar = Locale('ar');

void main() {
  testWidgets('EN open', (tester) async {
    await _pump(tester, _en, _venue(), _dubai(12));
    expect(_text('Open until 10:00 PM'), findsOneWidget);
    expect(_text('Daily 8:00 AM – 10:00 PM'), findsOneWidget);
  });

  testWidgets('AR open: 12-hour with ص/م, Western digits', (tester) async {
    await _pump(tester, _ar, _venue(), _dubai(12));
    expect(_text('مفتوح حتى 10:00 م'), findsOneWidget);
    expect(_text('يوميًا من 8:00 ص إلى 10:00 م'), findsOneWidget);
  });

  testWidgets('EN closed', (tester) async {
    await _pump(tester, _en, _venue(), _dubai(23));
    expect(_text('Closed'), findsOneWidget);
    expect(_text('Daily 8:00 AM – 10:00 PM'), findsOneWidget);
  });

  testWidgets('AR closed', (tester) async {
    await _pump(tester, _ar, _venue(), _dubai(7));
    expect(_text('مغلق'), findsOneWidget);
  });

  testWidgets('EN closes at 23:59 reads midnight', (tester) async {
    await _pump(
      tester,
      _en,
      _venue(open: '06:00', close: '23:59'),
      _dubai(23, 30),
    );
    expect(_text('Open until midnight'), findsOneWidget);
    expect(_text('Daily 6:00 AM – 11:59 PM'), findsOneWidget);
  });

  testWidgets('AR closes at 23:59 reads midnight', (tester) async {
    await _pump(
      tester,
      _ar,
      _venue(open: '06:00', close: '23:59'),
      _dubai(23, 30),
    );
    expect(_text('مفتوح حتى منتصف الليل'), findsOneWidget);
  });

  testWidgets('EN overnight, after midnight', (tester) async {
    await _pump(tester, _en, _venue(open: '18:00', close: '02:00'), _dubai(1));
    expect(_text('Open until 2:00 AM'), findsOneWidget);
    expect(_text('Daily 6:00 PM – 2:00 AM'), findsOneWidget);
  });

  testWidgets('AR overnight, after midnight', (tester) async {
    await _pump(tester, _ar, _venue(open: '18:00', close: '02:00'), _dubai(1));
    expect(_text('مفتوح حتى 2:00 ص'), findsOneWidget);
  });

  testWidgets('day groups: today\'s row names its group', (tester) async {
    const rows = [
      VenueHoursRow(dayGroup: 'weekdays', open: '08:00', close: '22:00'),
      VenueHoursRow(dayGroup: 'fri', open: '14:00', close: '23:00'),
      VenueHoursRow(dayGroup: 'sat', open: '08:00', close: '22:00'),
      VenueHoursRow(
        dayGroup: 'sun',
        open: '00:00',
        close: '00:00',
        isClosed: true,
      ),
    ];
    // Friday 2026-12-04.
    await _pump(tester, _en, _venue(rows: rows), _dubai(15, 0, 4));
    expect(_text('Friday 2:00 PM – 11:00 PM'), findsOneWidget);
    expect(_text('Open until 11:00 PM'), findsOneWidget);
    // Sunday 2026-12-06, closed.
    await _pump(tester, _ar, _venue(rows: rows), _dubai(15, 0, 6));
    expect(_text('مغلق'), findsOneWidget);
    expect(_text('الأحد: مغلق'), findsOneWidget);
    // Wednesday, weekdays.
    await _pump(tester, _ar, _venue(rows: rows), _dubai(10));
    expect(_text('أيام الأسبوع من 8:00 ص إلى 10:00 م'), findsOneWidget);
  });
}
