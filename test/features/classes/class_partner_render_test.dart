// KAN-1093: renders the partner and profile frames of Classes & Courses
// (4A-4E, 5A-5C, 6A, 6B) at 390x844, DPR 2, EN and AR, with the frames' own
// data, for a side-by-side check against the design PNGs. Writes PNGs only
// with `--dart-define=CLASSES_SHOTS_DIR=<dir>`; otherwise it only pumps.

import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/features/classes/domain/class_draft.dart';
import 'package:dabbler/features/classes/domain/class_models.dart';
import 'package:dabbler/features/classes/presentation/screens/class_composer_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/class_manage_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/my_classes_screen.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_cancel_sheet.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';
import 'classes_harness.dart';
import 'classes_render_support.dart';

/// Mon 5 Jan 2032, after the harness clock (5 Jan 2030).
DateTime _d(int day, [int h = 18, int m = 0]) => DateTime(2032, 1, day, h, m);

class _Ds extends FakeClassesDataSource {
  List<Map<String, dynamic>> upcoming = const [];
  List<Map<String, dynamic>> past = const [];

  @override
  Future<List<Map<String, dynamic>>> sports() async => <Map<String, dynamic>>[
    {'id': 's2', 'name_en': 'Football', 'name_ar': 'كرة القدم'},
    {'id': 's1', 'name_en': 'Padel', 'name_ar': 'بادل'},
    {'id': 's3', 'name_en': 'Tennis', 'name_ar': 'تنس'},
    {'id': 's4', 'name_en': 'Swimming', 'name_ar': 'سباحة'},
    {'id': 's5', 'name_en': 'Basketball', 'name_ar': 'كرة السلة'},
  ];

  @override
  Future<List<Map<String, dynamic>>> myClasses(String role, String when) async {
    await super.myClasses(role, when);
    return when == 'past' ? past : upcoming;
  }
}

ClassDraft _draft(bool ar) => ClassDraft()
  ..type = ClassDraftType.course
  ..sportId = 's2'
  ..title = ar ? 'كرة قدم للأطفال، 10–14 سنة' : 'Kids football, ages 10–14'
  ..level = ClassLevel.beginner
  ..placeLabel = ar ? 'ملعب القوز 3' : 'Al Quoz Pitch 3'
  ..pinLat = 25.1
  ..pinLng = 55.2
  ..description = ar
      ? 'أعمار 10–14. التحكم بالكرة والتمرير ومباريات مصغرة. أحضر واقي الساق.'
      : 'Ages 10–14. Ball control, passing, small-sided games. Bring shin pads.'
  ..weekdays.addAll(<int>[1, 3])
  ..startMinutes = 18 * 60
  ..durationMinutes = 60
  ..date = DateTime(2032, 1, 5)
  ..sessionCount = 8
  ..capacity = 12
  ..bookingMode = CourseBookingMode.both
  ..coursePriceAed = 400
  ..dropInPriceAed = 60;

Map<String, dynamic> _person(
  String id,
  String en,
  String ar,
  bool isAr, {
  bool paid = false,
  String? kind,
  int? rank,
}) => <String, dynamic>{
  'booking_id': 'b$id',
  'profile_id': 'p$id',
  'display_name': isAr ? ar : en,
  'paid': paid,
  'kind': kind,
  'rank': rank,
};

Map<String, dynamic> _roster(bool ar, {String? courseId}) => <String, dynamic>{
  'class_id': 'c1',
  'course_id': courseId,
  'title': ar ? 'مهارات كرة القدم للناشئين' : 'Junior Football Skills',
  'start_at': iso(_d(5)),
  'capacity': 12,
  'booked_count': 10,
  'paid_count': 7,
  'waitlist_count': courseId == null ? 2 : 0,
  'is_cancelled': false,
  'booked': courseId == null
      ? <Map<String, dynamic>>[
          _person('1', 'Sara M.', 'سارة م.', ar, paid: true),
          _person('2', 'Omar K.', 'عمر ك.', ar, paid: true),
          _person('3', 'Lina H.', 'لينا ح.', ar),
          _person('4', 'Youssef A.', 'يوسف أ.', ar, paid: true),
          _person('5', 'Maya R.', 'مايا ر.', ar),
        ]
      : <Map<String, dynamic>>[
          _person('1', 'Sara M.', 'سارة م.', ar, paid: true, kind: 'course'),
          _person('2', 'Omar K.', 'عمر ك.', ar, paid: true, kind: 'course'),
          _person('3', 'Lina H.', 'لينا ح.', ar, kind: 'course'),
          _person('6', 'Adam S.', 'آدم س.', ar, kind: 'drop_in'),
          _person('7', 'Noor T.', 'نور ت.', ar, paid: true, kind: 'drop_in'),
        ],
  'waitlist': courseId == null
      ? <Map<String, dynamic>>[
          _person('6', 'Adam S.', 'آدم س.', ar, rank: 1),
          _person('7', 'Noor T.', 'نور ت.', ar, rank: 2),
        ]
      : <Map<String, dynamic>>[],
};

Map<String, dynamic> _mine(
  bool ar, {
  required String title,
  required DateTime start,
  String? courseId,
  int? index,
  int? count,
  String status = 'open',
  int booked = 10,
  int capacity = 12,
  int? paid,
  String? my,
  int? pos,
  String place = 'Al Quoz Pitch 3',
  String sport = 'Football',
  String? level = 'beginner',
  double? price = 60,
  String partner = 'Coach Karim',
  String seed = 'karim',
}) => <String, dynamic>{
  'level': level,
  'price_aed': price,
  'partner_name': partner,
  'partner_avatar_url': 'ds:$seed',
  'class_id': 'm-$title',
  'course_id': courseId,
  'title': title,
  'sport_id': 's2',
  'sport_name_en': sport,
  'start_at': iso(start),
  'end_at': iso(start.add(const Duration(hours: 1))),
  'place_label': place,
  'capacity': capacity,
  'booked_count': booked,
  'paid_count': paid,
  'my_status': my,
  'my_waitlist_position': pos,
  'status': status,
  'session_index': index,
  'session_count': count,
};

Future<void> _pump(
  WidgetTester tester,
  Widget home,
  FakeClassesDataSource ds,
  Locale locale,
) => pumpFrame(tester, home, ds, locale, partner: true);

Future<void> _next(WidgetTester tester) async {
  await tester.tap(find.byKey(ClassComposerScreen.continueKey));
  await settle(tester);
}

void main() {
  setUpAll(loadRenderFonts);

  for (final locale in locales) {
    final ar = locale.languageCode == 'ar';
    final tag = ar ? 'AR' : 'EN';

    testWidgets('4A-4E create ($tag)', (tester) async {
      await _pump(
        tester,
        ClassComposerScreen(draft: _draft(ar), onPublished: (_, __) {}),
        _Ds(),
        locale,
      );
      await shootClasses(tester, '4A_$tag');
      for (final f in <String>['4B', '4C', '4D', '4E']) {
        await _next(tester);
        await shootClasses(tester, '${f}_$tag');
      }
    });

    testWidgets('5A 5B manage class ($tag)', (tester) async {
      final ds = _Ds()
        ..roster = _roster(ar)
        ..classes = <String, Map<String, dynamic>>{
          'c1': classRow(owner: true, conversationId: 'cv1'),
        };
      await _pump(tester, const ClassManageScreen(classId: 'c1'), ds, locale);
      await shootClasses(tester, '5A_$tag');
      await tester.tap(find.byKey(ClassManageScreen.cancelKey));
      await settle(tester);
      await tester.enterText(
        find.descendant(
          of: find.byKey(ClassCancelSheet.reasonKey),
          matching: find.byType(EditableText),
        ),
        ar ? 'الملعب مغلق للصيانة' : 'Pitch closed for maintenance',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await settle(tester);
      await shootClasses(tester, '5B_$tag');
    });

    testWidgets('5C manage course ($tag)', (tester) async {
      final course = courseRow(owner: true);
      course['title'] = ar
          ? 'مهارات كرة القدم للناشئين'
          : 'Junior Football Skills';
      course['conversation_id'] = 'cv1';
      course['sessions'] = <Map<String, dynamic>>[
        for (final (i, day) in <(int, int)>[
          (1, 5),
          (2, 7),
          (3, 12),
          (4, 14),
          (5, 19),
        ])
          classRow(
            id: 'k$i',
            courseId: 'co1',
            sessionIndex: i,
            start: _d(day),
            price: null,
            capacity: 16,
            spotsLeft: 4,
          ),
      ];
      final ds = _Ds()
        ..courses = <String, Map<String, dynamic>>{'co1': course}
        ..roster = _roster(ar, courseId: 'co1');
      await _pump(
        tester,
        const CourseManageScreen(courseId: 'co1'),
        ds,
        locale,
      );
      await tester.tap(find.byKey(CourseManageScreen.sessionKey('k3')));
      await settle(tester);
      await shootClasses(tester, '5C_$tag');
    });

    testWidgets('6A 6B my classes ($tag)', (tester) async {
      final jfs = ar ? 'مهارات كرة القدم للناشئين' : 'Junior Football Skills';
      final karim = ar ? 'الكابتن كريم' : 'Coach Karim';
      final quoz = ar ? 'ملعب القوز 3' : 'Al Quoz Pitch 3';
      final ds = _Ds()
        ..upcoming = <Map<String, dynamic>>[
          _mine(
            ar,
            title: jfs,
            start: _d(12),
            courseId: 'co1',
            index: 3,
            count: 8,
            paid: 7,
            place: quoz,
            partner: karim,
          ),
          _mine(
            ar,
            title: ar
                ? 'كرة قدم للأطفال، 10–14 سنة'
                : 'Kids football, ages 10–14',
            start: _d(13, 17),
            status: 'full',
            booked: 12,
            paid: 9,
            level: null,
            place: ar ? 'دبوس · حديقة الصفا بوابة 2' : 'Pin · Safa Park Gate 2',
            partner: karim,
          ),
        ]
        ..past = <Map<String, dynamic>>[
          _mine(
            ar,
            title: jfs,
            start: DateTime(2032, 1, 3, 18),
            status: 'cancelled',
            place: quoz,
            partner: karim,
          ),
        ];
      await _pump(tester, const MyClassesScreen(), ds, locale);
      await shootClasses(tester, '6A_$tag');
      ds
        ..upcoming = <Map<String, dynamic>>[
          _mine(
            ar,
            title: jfs,
            start: _d(12),
            courseId: 'co1',
            index: 3,
            count: 8,
            my: 'booked',
            place: quoz,
            partner: karim,
          ),
          _mine(
            ar,
            title: ar ? 'أساسيات البادل' : 'Padel Fundamentals',
            start: _d(13, 19, 30),
            status: 'full',
            booked: 12,
            my: 'waitlisted',
            pos: 2,
            level: 'intermediate',
            price: 120,
            place: ar ? 'بادل برو أبراج بحيرات جميرا' : 'Padel Pro JLT',
            partner: ar ? 'أكاديمية دبي للبادل' : 'Dubai Padel Academy',
            seed: 'dpa',
            sport: 'Padel',
          ),
        ]
        ..past = <Map<String, dynamic>>[
          _mine(
            ar,
            title: ar ? 'تعلم السباحة للكبار' : 'Adult Learn-to-Swim',
            start: DateTime(2032, 1, 3, 8),
            status: 'cancelled',
            my: 'booked',
            price: 90,
            place: ar ? 'مجمع حمدان الرياضي' : 'Hamdan Sports Complex',
            partner: ar ? 'نادي أكوا فِت' : 'AquaFit Club',
            seed: 'aqua',
            sport: 'Swimming',
          ),
        ];
      await tester.tap(find.text(ar ? 'محجوز' : 'Booked').first);
      await settle(tester);
      await shootClasses(tester, '6B_$tag');
      expect(ds.fns, contains(SupabaseConfig.rpcMyClassesFn));
    });
  }
}
