import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/features/classes/data/class_failures.dart';
import 'package:dabbler/features/classes/domain/class_draft.dart';
import 'package:dabbler/features/classes/domain/class_draft_edit.dart';
import 'package:dabbler/features/classes/domain/class_models.dart';
import 'package:dabbler/features/classes/presentation/screens/class_composer_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/class_detail_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/course_detail_screen.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_formatters.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_min_age_controller.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'classes_harness.dart';

const _refusal = PostgrestException(
  message: 'under_min_age',
  code: 'P0001',
  details: '16',
);

void main() {
  test('rows with and without min_age', () {
    expect(ClassDetail.fromJson(classRow()).extras.minAge, isNull);
    expect(CourseDetail.fromJson(courseRow()).extras.minAge, isNull);
    expect(
      ClassDetail.fromJson({...classRow(), 'min_age': 16}).extras.minAge,
      16,
    );
    expect(
      CourseDetail.fromJson({...courseRow(), 'min_age': 16}).extras.minAge,
      16,
    );
  });

  test('the field keeps digits only, 1 to 99, Arabic digits too', () {
    for (final (typed, kept) in [
      ('16', '16'),
      ('١٦', '16'),
      ('۱۶', '16'),
      ('16+', '16'),
      ('a7b', '7'),
      ('0', ''),
      ('07', '7'),
      ('100', '10'),
      ('', ''),
    ]) {
      final c = ClassMinAgeController(null)
        ..value = TextEditingValue(
          text: typed,
          selection: TextSelection.collapsed(offset: typed.length),
        );
      expect(c.text, kept, reason: typed);
      expect(c.selection.baseOffset, kept.length, reason: typed);
      c.dispose();
    }
  });

  for (final course in [false, true]) {
    ClassEdit edit(int? age) => course
        ? ClassEdit.ofCourse(
            CourseDetail.fromJson({...courseRow(), 'min_age': age}),
          )
        : ClassEdit.ofClass(
            ClassDetail.fromJson({...classRow(), 'min_age': age}),
          );
    test('edit ${course ? 'course' : 'class'}: set, clear, untouched', () {
      final set = edit(null)..draft.minAge = 16;
      expect(set.params()['p_min_age'], 16);
      expect(set.params().containsKey('p_clear_min_age'), isFalse);
      final clear = edit(16)..draft.minAge = null;
      expect(clear.params()['p_clear_min_age'], isTrue);
      expect(clear.params().containsKey('p_min_age'), isFalse);
      expect(edit(16).hasChanges, isFalse);
      expect(set.params().containsKey('p_ages'), isFalse);
    });
  }

  for (final (lang, label, cls, crs) in [
    (
      'en',
      'Minimum age',
      'This class is for ages 16 and over.',
      'This course is for ages 16 and over.',
    ),
    ('ar', 'أقل سن', 'الحصة دي من سن 16 وطالع.', 'الكورس ده من سن 16 وطالع.'),
  ]) {
    testWidgets('$lang: the create step takes a number', (t) async {
      final draft = ClassDraft()
        ..sportId = 's1'
        ..sport = const ClassSport(id: 's1', nameEn: 'Padel', nameAr: 'بادل')
        ..date = DateTime(2030, 1, 7)
        ..startMinutes = 18 * 60;
      await pumpClasses(
        t,
        ClassComposerScreen(
          draft: draft,
          initialStep: ClassStep.name,
          onPublished: (_, _) {},
        ),
        FakeClassesDataSource(),
        locale: Locale(lang),
        partner: true,
      );
      await t.tap(find.byKey(const ValueKey('class-create-add-ages')));
      await settle(t);
      expect(find.text(label), findsOneWidget);
      final field = find.byKey(const ValueKey('class-create-detail-ages'));
      expect(t.widget(field), isA<DabblerCreationTextArea>());
      await t.enterText(field, '١٦ سنة');
      await t.pump();
      expect(draft.minAge, 16);
      expect(
        find.descendant(of: field, matching: find.text('16')),
        findsOneWidget,
      );
      await t.enterText(field, '');
      await t.pump();
      expect(draft.minAge, isNull);
    });

    testWidgets('$lang: a refused class booking says the age', (t) async {
      final ds = FakeClassesDataSource()
        ..classes = {'c1': classRow()}
        ..failWith = _refusal;
      await pumpClasses(
        t,
        const ClassDetailScreen(classId: 'c1'),
        ds,
        locale: Locale(lang),
      );
      await t.tap(find.byKey(ClassDetailScreen.actionKey));
      await settle(t);
      expect(ds.fns, contains(SupabaseConfig.rpcBookClassFn));
      expect(find.text(cls), findsOneWidget);
      await t.pump(const Duration(seconds: 10));
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('$lang: a refused course booking says the age', (t) async {
      final ds = FakeClassesDataSource()
        ..courses = {'co1': courseRow()}
        ..failWith = _refusal;
      await pumpClasses(
        t,
        const CourseDetailScreen(courseId: 'co1'),
        ds,
        locale: Locale(lang),
      );
      await t.tap(find.byKey(CourseDetailScreen.bookCourseKey));
      await settle(t);
      expect(find.text(crs), findsOneWidget);
      await t.pump(const Duration(seconds: 10));
      await t.pumpWidget(const SizedBox());
    });

    test('$lang: no age in the answer', () {
      final l = lookupAppLocalizations(Locale(lang));
      final f = ClassFailures.from(
        const PostgrestException(message: 'under_min_age'),
      );
      expect(classErrorText(l, f), l.classes_err_under_min_age);
    });
  }
}
