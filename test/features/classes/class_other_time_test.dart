// KAN-1123: "Other time" beside Start time opens the app's time picker, so a
// class or course can start at any quarter of an hour, and the calendar draws
// the early, late and past-midnight ones.
//
// Pass --dart-define=CLASSES_SHOTS_DIR=<dir> to also write the renders.

import 'package:dabbler/features/classes/domain/class_draft.dart';
import 'package:dabbler/features/classes/domain/class_draft_edit.dart';
import 'package:dabbler/features/classes/domain/class_models.dart';
import 'package:dabbler/features/classes/presentation/screens/class_composer_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/class_edit_screen.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_calendar_view.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_outcome_sheets.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';
import 'classes_harness.dart';
import 'classes_render_support.dart';

const _padel = ClassSport(id: 's1', nameEn: 'Padel', nameAr: 'بادل');
const _narrow = Size(360, 800);
final _link = find.byKey(const ValueKey('class-create-other-time'));
final _times = find.byKey(const ValueKey('class-create-times'));
final _chosen = find.byKey(const ValueKey('class-create-chosen-time'));

/// A draft for Mon 7 Jan 2030, two days after [kNow].
ClassDraft _draft({bool course = false}) {
  final d = ClassDraft()
    ..type = course ? ClassDraftType.course : ClassDraftType.single
    ..sportId = 's1'
    ..sport = _padel
    ..title = 'Padel basics'
    ..date = DateTime(2030, 1, 7)
    ..startMinutes = 18 * 60
    ..priceAed = 60
    ..coursePriceAed = 400
    ..placeKind = ClassPlaceKind.venue
    ..venueSpaceId = 'vs1'
    ..placeLabel = 'Padel Pro JLT';
  if (course) d.weekdays.addAll(<int>[1, 3]);
  return d;
}

Future<FakeClassesDataSource> _pump(
  WidgetTester tester,
  ClassDraft d, {
  Locale locale = const Locale('en'),
  int step = ClassStep.schedule,
  DateTime? now,
}) async {
  final ds = FakeClassesDataSource();
  await pumpFrame(
    tester,
    ClassComposerScreen(draft: d, initialStep: step, onPublished: (_, _) {}),
    ds,
    locale,
    partner: true,
    size: _narrow,
    now: now,
  );
  return ds;
}

/// Opens the picker from the link and moves 6:00 PM to 6:30 AM.
Future<void> _pickHalfSixAm(WidgetTester tester, AppLocalizations l) async {
  await tester.tap(_link);
  await settle(tester);
  final picker = tester.widget<DabblerTimePicker>(
    find.byType(DabblerTimePicker),
  );
  expect(picker.minuteStep, 15);
  await tester.tap(find.byKey(DabblerTimePicker.amKey));
  await settle(tester);
  final half = find.descendant(
    of: find.byKey(DabblerTimePicker.minuteColumnKey),
    matching: rich('30'),
  );
  await tester.ensureVisible(half);
  await settle(tester);
  await tester.tap(half);
  await settle(tester);
  await tester.tap(rich(l.composer_confirm));
  await settle(tester);
  expect(find.byType(DabblerTimePicker), findsNothing);
}

DabblerPillChoices _pills(WidgetTester tester, Finder f) =>
    tester.widget<DabblerPillChoices>(f);

DabblerCreationFlowPage _page(WidgetTester tester) => tester
    .widget<DabblerCreationFlowPage>(find.byType(DabblerCreationFlowPage));

/// Every one-line text under [f] is drawn whole.
void _expectWhole(WidgetTester tester, Finder f) {
  final texts = find.descendant(of: f, matching: find.byType(RichText));
  expect(texts, findsWidgets);
  for (final e in texts.evaluate()) {
    final p = e.renderObject! as RenderParagraph;
    expect(
      p.getMaxIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(p.size.width + 0.5),
      reason: p.text.toPlainText(),
    );
  }
}

void main() {
  setUpAll(loadRenderFonts);

  for (final locale in locales) {
    final lang = locale.languageCode;
    final ar = lang == 'ar';
    final l = lookupAppLocalizations(locale);
    final early = ar ? '6:30 ص' : '6:30 AM';

    for (final course in <bool>[false, true]) {
      final kind = course ? 'course' : 'class';

      testWidgets('a $kind starts at another time, 360 wide ($lang)', (
        tester,
      ) async {
        final d = _draft(course: course);
        final ds = await _pump(tester, d, locale: locale);

        // As designed: the four pills, 6 PM chosen, nothing under them.
        expect(rich(ar ? 'وقت تاني' : 'Other time'), findsOneWidget);
        expect(_pills(tester, _times).labels, hasLength(4));
        expect(_pills(tester, _times).selectedIndex, 1);
        expect(_chosen, findsNothing);
        _expectWhole(tester, _link);
        await shootClasses(tester, 'time_${kind}_default_$lang');

        await _pickHalfSixAm(tester, l);
        expect(d.startMinutes, 6 * 60 + 30);
        // No pill of the four is chosen; the chosen time is, under the first.
        expect(_pills(tester, _times).selectedIndex, isNull);
        expect(_pills(tester, _chosen).labels.single, early);
        expect(_pills(tester, _chosen).selectedIndex, 0);
        _expectWhole(tester, _chosen);
        final first = find
            .descendant(of: _times, matching: find.byType(Expanded))
            .first;
        expect(
          tester.getRect(_chosen).left,
          closeTo(tester.getRect(first).left, 0.5),
        );
        expect(
          tester.getRect(_chosen).width,
          closeTo(tester.getRect(first).width, 0.5),
        );
        // The card over the step says it too.
        expect(find.textContaining(early, findRichText: true), findsWidgets);
        expect(_page(tester).onContinue, isNotNull);
        expect(tester.takeException(), isNull);
        await shootClasses(tester, 'time_${kind}_early_$lang');

        // Through the name (its suggested description) and the review.
        for (var i = ClassStep.schedule; i < ClassStep.review; i++) {
          if (i == ClassStep.name) expect(d.description, contains(early));
          await tester.tap(classContinue());
          await settle(tester);
        }
        expect(find.textContaining(early, findRichText: true), findsWidgets);
        await tester.tap(classContinue());
        await settle(tester);
        final p = ds.calls.single.$2;
        if (course) {
          expect(p['p_start_time'], '06:30');
        } else {
          // 6:30 AM in Dubai, whatever the machine's zone.
          expect(p['p_start_at'], '2030-01-07T02:30:00.000Z');
          expect(p['p_end_at'], '2030-01-07T03:30:00.000Z');
        }
      });
    }

    testWidgets('the calendar draws early, late and past-midnight classes '
        '($lang)', (tester) async {
      ClassListing item(String id, DateTime at, int minutes) =>
          ClassListing.fromJson(<String, dynamic>{
            ...classRow(id: id, start: at),
            'end_at': iso(at.add(Duration(minutes: minutes))),
          });
      final rows = <ClassListing>[
        item('a', DateTime(2030, 1, 5, 6), 60),
        item('b', DateTime(2030, 1, 5, 23, 30), 90),
      ];
      await pumpFrame(
        tester,
        SingleChildScrollView(
          child: Column(
            children: <Widget>[
              ClassMonthCard(
                month: DateTime(2030),
                today: DateTime(2030, 1, 5),
                selected: DateTime(2030, 1, 5),
                rows: rows,
                onSelect: (_) {},
                onMonthChanged: (_) {},
              ),
              for (final r in rows) ClassTimelineRow(item: r),
            ],
          ),
        ),
        FakeClassesDataSource(),
        locale,
        size: _narrow,
      );
      for (final t in <String>['6:00 ص', '7:00 ص', '11:30 م', '1:00 ص']) {
        final text = ar ? t : t.replaceAll('ص', 'AM').replaceAll('م', 'PM');
        expect(rich(text), findsOneWidget, reason: text);
        // On one line in the time column.
        expect(
          tester
              .renderObject<RenderParagraph>(rich(text))
              .getBoxesForSelection(
                TextSelection(baseOffset: 0, extentOffset: text.length),
              )
              .map((b) => b.top.round())
              .toSet(),
          hasLength(1),
          reason: text,
        );
      }
      // Only the day it starts on carries it.
      DabblerCalendarDayCell cell(int day) =>
          tester.widget<DabblerCalendarDayCell>(
            find.byKey(ClassMonthCard.dayKey(DateTime(2030, 1, day))),
          );
      expect(cell(5).marks, isNotEmpty);
      expect(cell(6).marks, isEmpty);
      expect(tester.takeException(), isNull);
      await shootClasses(tester, 'timeline_$lang');
    });
  }

  testWidgets('dismissing the picker keeps the time; a pill replaces it', (
    tester,
  ) async {
    final d = _draft()..startMinutes = 23 * 60 + 30;
    await _pump(tester, d);
    expect(_pills(tester, _chosen).labels.single, '11:30 PM');
    _expectWhole(tester, _chosen);
    // The chosen pill opens the picker on its own time.
    await tester.tap(_chosen);
    await settle(tester);
    expect(
      tester.widget<DabblerTimePicker>(find.byType(DabblerTimePicker)).value,
      isNotNull,
    );
    Navigator.of(tester.element(find.byType(DabblerTimePicker))).pop();
    await settle(tester);
    expect(d.startMinutes, 23 * 60 + 30);
    await tester.tap(rich('8:00 PM'));
    await settle(tester);
    expect(d.startMinutes, 20 * 60);
    expect(_chosen, findsNothing);
    expect(_pills(tester, _times).selectedIndex, 3);
  });

  for (final course in <bool>[false, true]) {
    final kind = course ? 'course' : 'class';
    testWidgets('a $kind today at a time gone by is stopped', (tester) async {
      // 10:00 on Sat 5 Jan 2030.
      final d = _draft(course: course)..date = DateTime(2030, 1, 5);
      if (course) d.weekdays.add(DateTime.saturday);
      final ds = await _pump(tester, d);
      expect(_page(tester).onContinue, isNotNull);
      await _pickHalfSixAm(tester, lookupAppLocalizations(const Locale('en')));
      expect(rich('The start must be in the future.'), findsOneWidget);
      expect(_page(tester).onContinue, isNull);
      expect(ds.calls, isEmpty);
    });

    testWidgets('a $kind whose time passed by Publish goes back to Schedule', (
      tester,
    ) async {
      final d = _draft(course: course)
        ..date = DateTime(2030, 1, 5)
        ..startMinutes = 9 * 60 + 45;
      if (course) d.weekdays.add(DateTime.saturday);
      final ds = await _pump(tester, d, step: ClassStep.review);
      await tester.tap(classContinue());
      await settle(tester);
      expect(rich('The start must be in the future.'), findsOneWidget);
      expect(ds.calls, isEmpty);
    });

    testWidgets('a new $kind after 6 PM opens on tomorrow; today is stopped', (
      tester,
    ) async {
      final d = _draft(course: course)
        ..date = null
        ..startMinutes = null
        ..weekdays.clear();
      await _pump(tester, d, now: DateTime(2030, 1, 5, 18, 5));
      expect(d.startMinutes, 18 * 60);
      expect(d.date, DateTime(2030, 1, 6));
      expect(_page(tester).onContinue, isNotNull);
      if (course) d.weekdays.add(DateTime.saturday);
      final strip = tester.widget<DabblerDateStrip>(
        find.byType(DabblerDateStrip),
      );
      strip.onSelected!(0);
      await settle(tester);
      expect(d.date, DateTime(2030, 1, 5));
      expect(rich('The start must be in the future.'), findsOneWidget);
      expect(_page(tester).onContinue, isNull);
    });
  }

  test('a course starting today on a later weekday is not in the past', () {
    final d = _draft(course: true)
      ..date = DateTime(2030, 1, 5)
      ..startMinutes = 6 * 60;
    expect(d.errorsFor(ClassStep.schedule, kNow), isEmpty);
  });

  testWidgets('edit shows a 6:30 AM class as chosen and saves a new time', (
    tester,
  ) async {
    final ds = FakeClassesDataSource()
      ..classes = {
        'c1': classRow(owner: true, start: DateTime(2030, 1, 7, 6, 30)),
      };
    await pumpFrame(
      tester,
      const ClassEditScreen.ofClass(classId: 'c1'),
      ds,
      const Locale('en'),
      partner: true,
      size: _narrow,
    );
    await tester.tap(classContinue());
    await settle(tester);
    expect(_pills(tester, _times).selectedIndex, isNull);
    expect(_pills(tester, _chosen).labels.single, '6:30 AM');
    expect(_pills(tester, _chosen).selectedIndex, 0);
    // 6:30 AM to 6:30 PM.
    await tester.tap(_link);
    await settle(tester);
    await tester.tap(find.byKey(DabblerTimePicker.pmKey));
    await settle(tester);
    await tester.tap(rich('Confirm'));
    await settle(tester);
    expect(_pills(tester, _chosen).labels.single, '6:30 PM');
    for (var i = ClassStep.schedule; i <= ClassStep.review; i++) {
      await tester.tap(classContinue());
      await settle(tester);
    }
    expect(ds.calls.last.$2, <String, dynamic>{
      'p_class_id': 'c1',
      'p_start_at': '2030-01-07T14:30:00.000Z',
      'p_end_at': '2030-01-07T15:30:00.000Z',
    });
  });

  testWidgets('a course being edited shows its time, locked', (tester) async {
    final ds = FakeClassesDataSource()
      ..courses = {
        'co1': <String, dynamic>{
          ...courseRow(owner: true),
          'start_time': '06:30:00',
        },
      };
    await pumpFrame(
      tester,
      const ClassEditScreen.ofCourse(courseId: 'co1'),
      ds,
      const Locale('en'),
      partner: true,
      size: _narrow,
    );
    await tester.tap(classContinue());
    await settle(tester);
    expect(_pills(tester, _chosen).labels.single, '6:30 AM');
    expect(_pills(tester, _chosen).onSelected, isNull);
    expect(tester.widget<DabblerCreationLink>(_link).onTap, isNull);
    await tester.tap(_link);
    await tester.tap(_chosen);
    await settle(tester);
    expect(find.byType(DabblerTimePicker), findsNothing);
  });

  test('11:30 PM for 60 or 90 minutes ends the next day', () {
    for (final (int minutes, String end, String stamp)
        in <(int, String, String)>[
          (60, '2030-01-07T20:30:00.000Z', '20300108T003000'),
          (90, '2030-01-07T21:00:00.000Z', '20300108T010000'),
        ]) {
      final d = _draft()
        ..startMinutes = 23 * 60 + 30
        ..durationMinutes = minutes;
      final p = d.classParams('me', 'r1');
      expect(p['p_start_at'], '2030-01-07T19:30:00.000Z');
      expect(p['p_end_at'], end);
      // Read back: same day, time and duration in Edit and in the calendar
      // link.
      final c = ClassDetail.fromJson(<String, dynamic>{
        ...classRow(),
        'start_at': p['p_start_at'],
        'end_at': p['p_end_at'],
      });
      final e = ClassEdit.ofClass(c);
      expect(e.draft.date, DateTime(2030, 1, 7));
      expect(e.draft.startMinutes, 23 * 60 + 30);
      expect(e.draft.durationMinutes, minutes);
      expect(e.hasChanges, isFalse);
      expect(
        classCalendarUri(ClassSummary.of(c)).queryParameters['dates'],
        '20300107T233000/$stamp',
      );
    }
  });
}
