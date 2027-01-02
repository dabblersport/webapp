import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/features/classes/domain/class_draft.dart';
import 'package:dabbler/features/classes/domain/class_models.dart';
import 'package:dabbler/features/classes/presentation/screens/class_composer_screen.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'classes_harness.dart';

/// KAN-1093: the creation flow of the Creation design — step order, price
/// maths, the disabled Continue, the course summary, Suggest another and
/// what is sent to the create RPCs.
const padel = ClassSport(id: 's1', nameEn: 'Padel', nameAr: 'بادل');

ClassDraft filledDraft({bool course = false, bool venue = false}) {
  final d = ClassDraft()
    ..type = course ? ClassDraftType.course : ClassDraftType.single
    ..sportId = 's1'
    ..sport = padel
    ..title = 'Padel basics'
    ..date = DateTime(2030, 1, 7)
    ..startMinutes = 18 * 60
    ..priceAed = 120
    ..coursePriceAed = 400;
  if (venue) {
    d
      ..placeKind = ClassPlaceKind.venue
      ..venueSpaceId = 'vs1'
      ..placeLabel = 'Padel Pro JLT';
  } else {
    d
      ..placeKind = ClassPlaceKind.pin
      ..placeLabel = 'Padel Pro JLT'
      ..pinLat = 25.1
      ..pinLng = 55.2;
  }
  if (course) d.weekdays.addAll(<int>[1, 3]);
  return d;
}

Future<void> next(WidgetTester tester) async {
  await tester.tap(classContinue());
  await settle(tester);
}

void main() {
  test('the partner + menu copies the design (EN and AR)', () {
    final en = lookupAppLocalizations(const Locale('en'));
    final ar = lookupAppLocalizations(const Locale('ar'));
    expect(en.nav_create_post, 'Create post');
    expect(en.nav_create_class, 'Create class');
    expect(ar.nav_create_post, 'اعمل بوست');
    expect(ar.nav_create_play, 'أنشئ ماتش أو لقاء');
    expect(ar.nav_create_class, 'أنشئ حصة');
  });

  group('ClassDraft', () {
    test('step errors', () {
      final d = ClassDraft();
      expect(d.errorsFor(ClassStep.sport, kNow), [ClassDraftError.sport]);
      expect(d.errorsFor(ClassStep.place, kNow), [ClassDraftError.location]);
      d
        ..date = DateTime(2030, 1, 5)
        ..startMinutes = 9 * 60;
      expect(
        d.errorsFor(ClassStep.schedule, kNow),
        contains(ClassDraftError.startInPast),
      );
      expect(d.errorsFor(ClassStep.price, kNow), [ClassDraftError.price]);
      d.type = ClassDraftType.course;
      expect(
        d.errorsFor(ClassStep.schedule, kNow),
        contains(ClassDraftError.weekdays),
      );
      expect(d.errorsFor(ClassStep.price, kNow), [ClassDraftError.coursePrice]);
      expect(d.errorsFor(ClassStep.name, kNow), [ClassDraftError.title]);
      expect(
        filledDraft(course: true).errorsFor(ClassStep.price, kNow),
        isEmpty,
      );
    });

    test('session price is course ÷ sessions, editable and resettable', () {
      final d = filledDraft(course: true)..sessionCount = 8;
      expect(d.suggestedSessionPrice, 50);
      expect(d.dropInPriceAed, 50);
      expect(d.sessionPriceChanged, isFalse);
      d.stepSessionPrice(ClassDraft.sessionPriceStep);
      d.stepSessionPrice(ClassDraft.sessionPriceStep);
      expect(d.dropInPriceAed, 60);
      expect(d.sessionPriceChanged, isTrue);
      // The course price moves; the partner's own session price stays.
      d.coursePriceAed = 480;
      expect(d.dropInPriceAed, 60);
      d.resetSessionPrice();
      expect(d.dropInPriceAed, 60);
      expect(d.sessionPriceChanged, isFalse);
      d.sessionCount = 10;
      expect(d.dropInPriceAed, 48);
    });

    test('last session walks the weekdays', () {
      final d = filledDraft(course: true)..sessionCount = 8;
      // Mon 7 Jan 2030 start, Mon & Wed, 8 sessions: last is Wed 30 Jan.
      expect(d.lastSession(), DateTime(2030, 1, 30));
    });

    test('course params', () {
      final d = filledDraft(course: true, venue: true)
        ..level = ClassLevel.beginner
        ..waitlistWhenFull = true
        ..minAge = 8
        ..whatToBring = 'Racket'
        ..coachBio = '  ';
      final p = d.courseParams('me', 'r1');
      expect(p['p_days_of_week'], <int>[1, 3]);
      expect(p['p_start_time'], '18:00');
      expect(p['p_start_date'], '2030-01-07');
      expect(p['p_booking_mode'], 'both');
      expect(p['p_course_price_aed'], 400);
      expect(p['p_drop_in_price_aed'], 50);
      expect(p['p_request_id'], 'r1');
      expect(p['p_level'], 'beginner');
      expect(p['p_venue_space_id'], 'vs1');
      expect(p['p_pin_lat'], isNull);
      expect(p['p_waitlist_when_full'], isTrue);
      expect(p['p_min_age'], 8);
      expect(p.containsKey('p_ages'), isFalse);
      expect(p['p_what_to_bring'], 'Racket');
      expect(p['p_coach_bio'], isNull);
    });

    test('class params with a pin', () {
      final p = filledDraft().classParams('me', 'r2');
      expect(p['p_price_aed'], 120);
      // An older server has no such parameter: unset, it is not sent.
      expect(p.containsKey('p_min_age'), isFalse);
      expect(p['p_venue_space_id'], isNull);
      expect(p['p_pin_lat'], 25.1);
      expect(p['p_pin_lng'], 55.2);
      expect(p['p_level'], isNull);
      expect(p['p_waitlist_when_full'], isTrue);
    });
  });

  for (final locale in locales) {
    final ar = locale.languageCode == 'ar';
    testWidgets('steps run in the design order (${locale.languageCode})', (
      tester,
    ) async {
      final ds = FakeClassesDataSource();
      await pumpClasses(
        tester,
        ClassComposerScreen(onPublished: (_, _) {}),
        ds,
        locale: locale,
        partner: true,
      );
      expect(rich(ar ? 'اختار الرياضة' : 'Choose sport'), findsOneWidget);
      await next(tester);
      expect(rich(ar ? 'اختر النوع' : 'Choose type'), findsOneWidget);
      await next(tester);
      expect(rich(ar ? 'المكان والمستوى' : 'Place and level'), findsOneWidget);
      // No place yet: Continue is disabled and says why.
      expect(rich(ar ? 'اختار المكان' : 'Choose a location'), findsOneWidget);
      await tester.tap(classContinue());
      await settle(tester);
      expect(rich(ar ? 'المكان والمستوى' : 'Place and level'), findsOneWidget);
    });
  }

  testWidgets('a class without a price cannot continue', (tester) async {
    final ds = FakeClassesDataSource();
    final d = filledDraft()..priceAed = null;
    await pumpClasses(
      tester,
      ClassComposerScreen(
        draft: d,
        initialStep: ClassStep.price,
        onPublished: (_, _) {},
      ),
      ds,
      partner: true,
    );
    expect(rich('Spots and price'), findsOneWidget);
    expect(rich('Enter a price to continue'), findsOneWidget);
    final page = tester.widget<DabblerCreationFlowPage>(
      find.byType(DabblerCreationFlowPage),
    );
    expect(page.onContinue, isNull);
    await tester.enterText(
      find.byKey(const ValueKey('class-create-price')),
      '60',
    );
    await settle(tester);
    expect(rich('Enter a price to continue'), findsNothing);
    expect(
      tester
          .widget<DabblerCreationFlowPage>(find.byType(DabblerCreationFlowPage))
          .onContinue,
      isNotNull,
    );
  });

  testWidgets('session price shows Was … Reset after an edit', (tester) async {
    final ds = FakeClassesDataSource();
    final d = filledDraft(course: true)..sessionCount = 8;
    await pumpClasses(
      tester,
      ClassComposerScreen(
        draft: d,
        initialStep: ClassStep.price,
        onPublished: (_, _) {},
      ),
      ds,
      partner: true,
    );
    expect(rich('AED 400 ÷ 8 sessions'), findsOneWidget);
    final more = find.descendant(
      of: find.byKey(const ValueKey('class-create-session-price')),
      matching: find.bySemanticsLabel('More'),
    );
    await tester.tap(more);
    await settle(tester);
    expect(d.dropInPriceAed, 55);
    expect(rich('Was AED 50.'), findsOneWidget);
    await tester.tap(rich('Reset'));
    await settle(tester);
    expect(d.dropInPriceAed, 50);
    expect(rich('Was AED 50.'), findsNothing);
  });

  testWidgets('the course schedule card sums the course up', (tester) async {
    final ds = FakeClassesDataSource();
    await pumpClasses(
      tester,
      ClassComposerScreen(
        draft: filledDraft(course: true)..sessionCount = 8,
        initialStep: ClassStep.schedule,
        onPublished: (_, _) {},
      ),
      ds,
      partner: true,
    );
    expect(rich('Mon and Wed, 6:00 PM'), findsOneWidget);
    expect(rich('8 sessions, 7 to 30 Jan'), findsOneWidget);
  });

  testWidgets('Suggest another walks the suggested names', (tester) async {
    final ds = FakeClassesDataSource();
    final d = filledDraft(venue: true)
      ..title = ''
      ..level = ClassLevel.beginner;
    await pumpClasses(
      tester,
      ClassComposerScreen(
        draft: d,
        initialStep: ClassStep.name,
        onPublished: (_, _) {},
      ),
      ds,
      partner: true,
    );
    await settle(tester);
    expect(d.title, 'Padel class for beginners');
    expect(d.description, isNotEmpty);
    await tester.tap(rich('Suggest another'));
    await settle(tester);
    expect(d.title, 'Padel class at Padel Pro JLT');
  });

  testWidgets('a filled course publishes through rpc_create_course', (
    tester,
  ) async {
    final ds = FakeClassesDataSource();
    String? published;
    await pumpClasses(
      tester,
      ClassComposerScreen(
        draft: filledDraft(course: true, venue: true),
        initialStep: ClassStep.place,
        onPublished: (id, isCourse) => published = '$id:$isCourse',
      ),
      ds,
      partner: true,
    );
    for (var i = ClassStep.place; i < ClassStep.review; i++) {
      await next(tester);
    }
    expect(rich('Publish course'), findsOneWidget);
    await next(tester);
    expect(ds.fns, <String>[SupabaseConfig.rpcCreateCourseFn]);
    final p = ds.calls.single.$2;
    expect(p['p_request_id'], isA<String>());
    expect(p['p_venue_space_id'], 'vs1');
    expect(p['p_drop_in_price_aed'], 50);
    expect(published, 'new-id:true');
  });

  testWidgets('a single class publishes through rpc_create_class', (
    tester,
  ) async {
    final ds = FakeClassesDataSource();
    await pumpClasses(
      tester,
      ClassComposerScreen(
        draft: filledDraft(),
        initialStep: ClassStep.review,
        onPublished: (_, _) {},
      ),
      ds,
      partner: true,
    );
    expect(rich('Publish class'), findsOneWidget);
    await next(tester);
    expect(ds.fns, <String>[SupabaseConfig.rpcCreateClassFn]);
    final p = ds.calls.single.$2;
    expect(p['p_price_aed'], 120);
    expect(p['p_pin_lat'], 25.1);
    expect(p['p_waitlist_when_full'], isTrue);
  });

  testWidgets('a server refusal shows its copy and keeps the form', (
    tester,
  ) async {
    final ds = FakeClassesDataSource()..failWith = Exception('not_partner');
    await pumpClasses(
      tester,
      ClassComposerScreen(
        draft: filledDraft(),
        initialStep: ClassStep.review,
        onPublished: (_, _) {},
      ),
      ds,
    );
    await next(tester);
    expect(rich('Only partners can create classes.'), findsOneWidget);
    expect(rich('Review'), findsOneWidget);
  });
}
