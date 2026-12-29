// KAN-1116: the Classes header and its container, to the frame (1A, 1B): the
// band ends on the tab line with nothing under it, and the content's own 18
// starts there, in every state of the page. Also the location line.

import 'dart:async';

import 'package:dabbler/features/classes/presentation/providers/classes_providers.dart';
import 'package:dabbler/features/classes/presentation/screens/class_history_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/classes_screen.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_calendar_view.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_filter_sheet.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_upcoming_row.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_empty_answer.dart';
import 'package:dabbler/features/location/presentation/widgets/home_location_picker_sheet.dart';
import 'package:dabbler/features/explore/presentation/widgets/manual_location_drawer.dart';
import 'package:dabbler/features/location/providers/active_location_provider.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../home/home_test_harness.dart' show initHomeTestSupabase;
import 'class_history_support.dart';
import 'classes_harness.dart';

final DateTime _now = DateTime(2032, 1, 5, 10);

/// The frame's measures from the header's top (51 in the frame).
const double _tabLine = 112;
const double _content = _tabLine + 18;

Matcher _at(double v) => moreOrLessEquals(v, epsilon: 0.01);

double _top(WidgetTester t, Finder f) => t.getTopLeft(f.first).dy;

ProviderContainer _c(WidgetTester t) =>
    ProviderScope.containerOf(t.element(find.byType(ClassesScreen)));

/// The band: a 52 title row 6 under the top, 22 to a 32 rail, and no bottom
/// padding, so the list's viewport starts on the tab line.
void _expectBand(WidgetTester t) {
  final row = t.getRect(find.byKey(DabblerPageHeader.locationKey));
  final tabs = t.getRect(find.byType(DabblerTabs));
  expect(tabs.top, _at(80));
  expect(tabs.bottom, _at(_tabLine));
  expect(tabs.left, 0);
  expect(tabs.right, _at(393));
  expect(row.bottom, lessThanOrEqualTo(58.01));
  expect(
    t.widget<DabblerListingPage>(find.byType(DabblerListingPage)).bandBottom,
    0,
  );
  expect(_top(t, find.byType(PageView)), _at(_tabLine));
}

Future<void> _pump(
  WidgetTester t,
  FakeClassesDataSource ds,
  Locale locale, {
  ActiveLocationState? location,
  DateTime? now,
}) => pumpClasses(
  t,
  ClassesScreen(onOpen: (_) {}),
  ds,
  locale: locale,
  now: now ?? _now,
  location: location,
);

class _FailingList extends FakeClassesDataSource {
  @override
  Future<List<Map<String, dynamic>>> list({
    List<String>? sportIds,
    required DateTime from,
    DateTime? to,
  }) async => throw Exception('offline');
}

class _PendingList extends FakeClassesDataSource {
  @override
  Future<List<Map<String, dynamic>>> list({
    List<String>? sportIds,
    required DateTime from,
    DateTime? to,
  }) => Completer<List<Map<String, dynamic>>>().future;
}

void main() {
  setUpAll(initHomeTestSupabase);

  for (final locale in locales) {
    final tag = locale.languageCode;
    FakeClassesDataSource oneClass() =>
        FakeClassesDataSource()
          ..listRows = [classRow(start: DateTime(2032, 1, 20, 18))];

    testWidgets('list: the first day heading 18 + 4 under the line ($tag)', (
      t,
    ) async {
      await _pump(t, oneClass(), locale);
      _expectBand(t);
      final heading = find.descendant(
        of: find.byKey(ClassesScreen.listKey),
        matching: find.byType(DabblerText),
      );
      expect(_top(t, heading), _at(_content + 4));
      final box = t.getRect(heading.first);
      expect(
        tag == 'ar' ? 393 - box.right : box.left,
        _at(18),
        reason: 'the page gutter',
      );
      // `padding: 18px 18px 150px`; the last card brings its own 12.
      expect(
        t.widget<ListView>(find.byKey(ClassesScreen.listKey)).padding,
        const EdgeInsetsDirectional.only(top: 18, bottom: 138),
      );
    });

    testWidgets('list with own classes: Upcoming 18 under the line ($tag)', (
      t,
    ) async {
      final ar = tag == 'ar';
      final own = listDs(ar)
        ..my['booked:upcoming'] = <Map<String, dynamic>>[
          junior(ar, DateTime(2026, 1, 5, 18), my: 'booked'),
        ];
      await _pump(t, own, locale, now: kFrameNow);
      _expectBand(t);
      expect(_top(t, find.byType(ClassUpcomingRow)), _at(_content));
    });

    testWidgets('calendar: the month card 18 under the line, 12 above the day '
        '($tag)', (t) async {
      await _pump(t, oneClass(), locale);
      _c(t).read(classesViewProvider.notifier).state = ClassesView.calendar;
      await settle(t);
      _expectBand(t);
      final card = find.byType(ClassMonthCard);
      expect(_top(t, card), _at(_content));
      final row = find
          .ancestor(
            of: find.byKey(ClassesScreen.dayHeaderKey),
            matching: find.byType(Row),
          )
          .first;
      expect(_top(t, row) - t.getRect(card).bottom, _at(12));
    });

    testWidgets('no classes at all: 18 under the line ($tag)', (t) async {
      await _pump(t, FakeClassesDataSource(), locale);
      _expectBand(t);
      expect(_top(t, find.byType(ListingGetReady)), _at(_content));
    });

    testWidgets('filtered to nothing: the chips stay in the band and the '
        'answer sits 18 + 40 under it ($tag)', (t) async {
      await _pump(t, oneClass(), locale);
      _c(t).read(classesDayFilterProvider.notifier).state = <int>{1};
      await settle(t);
      expect(t.getRect(find.byType(DabblerTabs)).bottom, _at(_tabLine));
      final rail = t.getRect(find.byType(DabblerFilterRail));
      expect(rail.top, _at(_tabLine + DabblerListingPage.filtersUnderTabs));
      final band = _top(t, find.byType(PageView));
      expect(band, _at(rail.bottom + DabblerListingPage.filtersBottom));
      expect(_top(t, find.byType(ListingFilteredEmpty)), _at(band + 58));
    });

    testWidgets('filtered with a match: 18 + 4 under the band ($tag)', (
      t,
    ) async {
      await _pump(t, oneClass(), locale);
      // 20 January 2032 is a Tuesday.
      _c(t).read(classesDayFilterProvider.notifier).state = <int>{2};
      await settle(t);
      final heading = find.descendant(
        of: find.byKey(ClassesScreen.listKey),
        matching: find.byType(DabblerText),
      );
      expect(_top(t, heading) - _top(t, find.byType(PageView)), _at(18 + 4));
    });

    testWidgets('a failed read: 18 under the line ($tag)', (t) async {
      await _pump(t, _FailingList(), locale);
      _expectBand(t);
      expect(_top(t, find.byType(DabblerEmptyState)), _at(_content));
    });

    testWidgets('loading: the same band ($tag)', (t) async {
      await _pump(t, _PendingList(), locale);
      _expectBand(t);
      expect(find.byType(DabblerSpinner), findsWidgets);
    });

    testWidgets('the location line opens the picker Play opens ($tag)', (
      t,
    ) async {
      await _pump(t, oneClass(), locale, location: readyLocation('Al Quoz'));
      expect(find.text('Al Quoz'), findsOneWidget);
      final title = t.getRect(
        find.text(
          AppLocalizations.of(
            t.element(find.byType(ClassesScreen)),
          ).classes_title,
        ),
      );
      final line = t.getRect(find.byKey(DabblerPageHeader.locationKey));
      expect(line.top, greaterThanOrEqualTo(title.bottom - 0.01));
      await t.tap(find.text('Al Quoz'));
      await settle(t);
      expect(find.byType(HomeLocationPickerSheet), findsOneWidget);
    });

    testWidgets('a denied location offers the set-location drawer ($tag)', (
      t,
    ) async {
      await _pump(t, oneClass(), locale, location: ActiveLocationDenied());
      final l = AppLocalizations.of(t.element(find.byType(ClassesScreen)));
      final line = find.byKey(DabblerPageHeader.locationKey);
      expect(line, findsOneWidget);
      expect(find.text(l.listing_set_location), findsWidgets);
      await t.tap(line);
      await settle(t);
      expect(find.byType(HomeLocationPickerSheet), findsNothing);
      expect(find.byType(ManualLocationDrawer), findsOneWidget);
    });

    testWidgets('no location line on the history ($tag)', (t) async {
      await pumpClasses(
        t,
        const ClassHistoryScreen(),
        FakeClassesDataSource(),
        locale: locale,
        now: _now,
      );
      expect(find.byKey(DabblerPageHeader.locationKey), findsNothing);
    });
  }
}
