import 'package:dabbler/features/classes/domain/class_draft.dart';
import 'package:dabbler/features/classes/domain/class_models.dart';
import 'package:dabbler/features/classes/presentation/screens/class_detail_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/class_manage_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/course_detail_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/my_classes_screen.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_card.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_create_copy.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_formatters.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_roster_view.dart';
import 'package:dabbler/l10n/app_localizations_ar.dart';
import 'package:dabbler/l10n/app_localizations_en.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'classes_harness.dart';

const _arabic = Locale('ar');

void main() {
  final en = AppLocalizationsEn();
  final ar = AppLocalizationsAr();

  test('a price of 0 is Free, any other keeps its amount', () {
    expect(classPrice(en, 0), 'Free');
    expect(classPrice(ar, 0), 'مجاني');
    expect(classPrice(en, 60), 'AED 60');
    expect(classPrice(ar, 60), '60 د.إ');
  });

  test('the review reads Free only when every offered price is 0', () {
    final single = ClassDraft();
    expect(classCreatePriceValue(en, single), '');
    single.priceAed = 0;
    expect(classCreatePriceValue(en, single), 'Free');
    expect(classCreatePriceValue(ar, single), 'مجاني');
    single.priceAed = 60;
    expect(classCreatePriceValue(en, single), 'AED 60 per player');

    final course = ClassDraft()..type = ClassDraftType.course;
    for (final mode in CourseBookingMode.values) {
      course
        ..bookingMode = mode
        ..coursePriceAed = null;
      expect(classCreatePriceValue(en, course), '', reason: '$mode');
      course.coursePriceAed = 0;
      expect(classCreatePriceValue(en, course), 'Free', reason: '$mode');
    }
  });

  testWidgets('a free class card in AR shows مجاني', (tester) async {
    Future<void> card(double? price) => pumpClasses(
      tester,
      ClassCard(
        item: ClassListing.fromJson(classRow(price: price)),
        onTap: () {},
      ),
      FakeClassesDataSource(),
      locale: _arabic,
    );
    await card(0);
    expect(find.text('مجاني'), findsOneWidget);
    expect(find.textContaining('د.إ'), findsNothing);
    await card(null);
    expect(find.text('مجاني'), findsNothing);
  });

  testWidgets('class detail: Free has no "per session"', (tester) async {
    Future<void> detail(double price) => pumpClasses(
      tester,
      ClassDetailScreen(key: ValueKey(price), classId: 'c1'),
      FakeClassesDataSource()..classes = {'c1': classRow(price: price)},
      locale: _arabic,
    );
    await detail(0);
    expect(find.text('مجاني'), findsOneWidget);
    expect(find.text(ar.classes_per_session), findsNothing);
    await detail(60);
    expect(find.text('60 د.إ'), findsOneWidget);
    expect(find.text(ar.classes_per_session), findsOneWidget);
  });

  testWidgets('course detail: both prices read مجاني', (tester) async {
    await pumpClasses(
      tester,
      const CourseDetailScreen(courseId: 'co1'),
      FakeClassesDataSource()
        ..courses = {
          'co1': {
            ...courseRow(),
            'course_price_aed': 0,
            'drop_in_price_aed': 0,
          },
        },
      locale: _arabic,
    );
    expect(find.text('مجاني'), findsNWidgets(2));
  });

  testWidgets('My classes: a free hosted class has no paid count', (
    tester,
  ) async {
    Future<void> mine(double price) => pumpClasses(
      tester,
      MyClassesScreen(key: ValueKey(price)),
      FakeClassesDataSource()
        ..mine = [
          {
            ...classRow(price: price),
            'booked_count': 7,
            'paid_count': 0,
            'status': 'open',
          },
        ],
      partner: true,
    );
    await mine(0);
    expect(find.text('7/12'), findsWidgets);
    expect(find.text('0/7 paid'), findsNothing);
    await mine(60);
    expect(find.text('0/7 paid'), findsWidgets);
  });

  testWidgets('manage: a free class has no paid tile, count or toggles', (
    tester,
  ) async {
    await pumpClasses(
      tester,
      const ClassManageScreen(classId: 'c1'),
      FakeClassesDataSource()
        ..classes = {'c1': classRow(owner: true, price: 0)},
      partner: true,
      size: const Size(800, 1400),
    );
    expect(find.text('Sara M.'), findsOneWidget);
    expect(find.text('2/3'), findsOneWidget);
    expect(find.text('1 of 2 paid'), findsNothing);
    expect(find.text(en.classes_stat_paid), findsNothing);
    expect(find.byKey(ClassRosterView.paidKey('b1')), findsNothing);
    expect(find.byKey(ClassRosterView.promoteKey('p3')), findsOneWidget);
  });

  test('a course is free only when every offered price is 0', () {
    CourseDetail c(String mode, double? course, double? drop) =>
        CourseDetail.fromJson({
          ...courseRow(mode: mode),
          'course_price_aed': course,
          'drop_in_price_aed': drop,
        });
    expect(c('both', 0, 0).isFree, isTrue);
    expect(c('both', 0, 60).isFree, isFalse);
    expect(c('both', 0, null).isFree, isFalse);
    expect(c('course_only', 0, null).isFree, isTrue);
    expect(c('drop_in_only', null, 0).isFree, isTrue);
  });
}
