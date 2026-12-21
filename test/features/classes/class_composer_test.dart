import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/features/classes/domain/class_draft.dart';
import 'package:dabbler/features/classes/domain/class_models.dart';
import 'package:dabbler/features/classes/presentation/screens/class_composer_screen.dart';
import 'package:flutter_test/flutter_test.dart';

import 'classes_harness.dart';

ClassDraft _filled({bool course = false}) {
  final d = ClassDraft()
    ..type = course ? ClassDraftType.course : ClassDraftType.single
    ..sportId = 's1'
    ..title = 'Padel basics'
    ..placeLabel = 'Padel Pro JLT'
    ..pinLat = 25.1
    ..pinLng = 55.2
    ..date = DateTime(2030, 1, 7)
    ..startMinutes = 18 * 60
    ..priceAed = 120
    ..coursePriceAed = 400
    ..dropInPriceAed = 60;
  if (course) d.weekdays.addAll(<int>[1, 3]);
  return d;
}

void main() {
  group('ClassDraft', () {
    test('step errors', () {
      final d = ClassDraft();
      expect(
        d.errorsFor(2, kNow),
        containsAll(<ClassDraftError>[
          ClassDraftError.sport,
          ClassDraftError.title,
          ClassDraftError.location,
        ]),
      );
      d
        ..date = DateTime(2030, 1, 5)
        ..startMinutes = 9 * 60;
      expect(d.errorsFor(3, kNow), contains(ClassDraftError.startInPast));
      d.type = ClassDraftType.course;
      expect(d.errorsFor(3, kNow), contains(ClassDraftError.weekdays));
      d.bookingMode = CourseBookingMode.both;
      expect(
        d.errorsFor(4, kNow),
        containsAll(<ClassDraftError>[
          ClassDraftError.coursePrice,
          ClassDraftError.dropInPrice,
        ]),
      );
      expect(_filled(course: true).errorsFor(4, kNow), isEmpty);
    });

    test('last session walks the weekdays', () {
      final d = _filled(course: true)..sessionCount = 8;
      // Mon 7 Jan 2030 start, Mon & Wed, 8 sessions: last is Wed 30 Jan.
      expect(d.lastSession(), DateTime(2030, 1, 30));
    });

    test('course params', () {
      final p = _filled(course: true).courseParams('me', 'r1');
      expect(p['p_days_of_week'], <int>[1, 3]);
      expect(p['p_start_time'], '18:00');
      expect(p['p_start_date'], '2030-01-07');
      expect(p['p_booking_mode'], 'both');
      expect(p['p_request_id'], 'r1');
      expect(p['p_level'], isNull);
    });
  });

  for (final locale in locales) {
    final ar = locale.languageCode == 'ar';
    testWidgets('steps with validation (${locale.languageCode})', (
      tester,
    ) async {
      final ds = FakeClassesDataSource();
      await pumpClasses(
        tester,
        ClassComposerScreen(onPublished: (_, __) {}),
        ds,
        locale: locale,
        partner: true,
      );
      expect(find.text(ar ? 'الخطوة 1 من 5' : 'Step 1 of 5'), findsOneWidget);
      expect(
        find.text(ar ? 'ماذا ستقدم؟' : 'What are you running?'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(ClassComposerScreen.continueKey));
      await settle(tester);
      expect(find.text(ar ? 'الخطوة 2 من 5' : 'Step 2 of 5'), findsOneWidget);
      // Continue with nothing filled names what is missing.
      await tester.tap(find.byKey(ClassComposerScreen.continueKey));
      await settle(tester);
      expect(find.text(ar ? 'اختر رياضة' : 'Choose a sport'), findsOneWidget);
      expect(
        find.text(ar ? 'اختر الموقع' : 'Choose a location'),
        findsOneWidget,
      );
      expect(find.text(ar ? 'الخطوة 2 من 5' : 'Step 2 of 5'), findsOneWidget);
    });
  }

  testWidgets('a filled course publishes through rpc_create_course', (
    tester,
  ) async {
    final ds = FakeClassesDataSource();
    String? published;
    await pumpClasses(
      tester,
      ClassComposerScreen(
        draft: _filled(course: true),
        onPublished: (id, isCourse) => published = '$id:$isCourse',
      ),
      ds,
      partner: true,
    );
    for (var i = 0; i < 4; i++) {
      await tester.tap(find.byKey(ClassComposerScreen.continueKey));
      await settle(tester);
    }
    expect(find.text('Step 5 of 5'), findsOneWidget);
    expect(find.text('Publish course'), findsOneWidget);
    await tester.tap(find.byKey(ClassComposerScreen.continueKey));
    await settle(tester);
    expect(ds.fns, <String>[SupabaseConfig.rpcCreateCourseFn]);
    expect(ds.calls.single.$2['p_request_id'], isA<String>());
    expect(published, 'new-id:true');
  });

  testWidgets('a single class publishes through rpc_create_class', (
    tester,
  ) async {
    final ds = FakeClassesDataSource();
    await pumpClasses(
      tester,
      ClassComposerScreen(draft: _filled(), onPublished: (_, __) {}),
      ds,
      partner: true,
    );
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.byKey(ClassComposerScreen.continueKey));
      await settle(tester);
    }
    expect(ds.fns, <String>[SupabaseConfig.rpcCreateClassFn]);
    expect(ds.calls.single.$2['p_price_aed'], 120);
  });

  testWidgets('a server refusal shows its copy and keeps the form', (
    tester,
  ) async {
    final ds = FakeClassesDataSource()..failWith = Exception('not_partner');
    await pumpClasses(
      tester,
      ClassComposerScreen(draft: _filled(), onPublished: (_, __) {}),
      ds,
    );
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.byKey(ClassComposerScreen.continueKey));
      await settle(tester);
    }
    expect(find.text('Only partners can create classes.'), findsOneWidget);
    expect(find.text('Step 5 of 5'), findsOneWidget);
  });
}
