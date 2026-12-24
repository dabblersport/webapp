// KAN-1093: the player frames of the Classes & Courses design (1A-1C,
// 2A-2F, 3A-3C, 7A-7E), EN and AR, at 390x844 under the section theme, with
// the frames' own data. Renders: --dart-define=CLASSES_SHOTS_DIR=<dir>.

import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/features/classes/presentation/providers/classes_providers.dart';
import 'package:dabbler/features/classes/presentation/screens/class_detail_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/classes_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/course_detail_screen.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_calendar_view.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_outcome_screens.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_outcome_sheets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';
import 'classes_harness.dart';
import 'classes_render_support.dart';

/// Mon 5 Jan 2032 (the design's Mon 5 Jan; January 2032 has 2026's days).
DateTime _d(int day, [int h = 18, int m = 0]) => DateTime(2032, 1, day, h, m);

final DateTime _now = _d(5, 10);

class _Ds extends FakeClassesDataSource {
  String bookStatus = 'booked';

  @override
  Future<List<Map<String, dynamic>>> sports() async => <Map<String, dynamic>>[
    {'id': 's2', 'name_en': 'Football', 'name_ar': 'كرة القدم'},
    {'id': 's1', 'name_en': 'Padel', 'name_ar': 'بادل'},
    {'id': 's5', 'name_en': 'Basketball', 'name_ar': 'كرة السلة'},
    {'id': 's4', 'name_en': 'Swimming', 'name_ar': 'سباحة'},
    {'id': 's6', 'name_en': 'Volleyball', 'name_ar': 'كرة الطائرة'},
    {'id': 's3', 'name_en': 'Tennis', 'name_ar': 'تنس'},
  ];

  @override
  Future<Map<String, dynamic>> call(
    String fn,
    Map<String, dynamic> params,
  ) async {
    if (fn == SupabaseConfig.rpcBookClassFn) {
      calls.add((fn, params));
      return bookStatus == 'waitlisted'
          ? {'status': 'waitlisted', 'position': 2}
          : {'status': 'booked', 'booking_id': 'b-me'};
    }
    return super.call(fn, params);
  }
}

typedef _Sport = (String id, String en, String ar);
const _Sport _football = ('s2', 'Football', 'كرة القدم');
const _Sport _padel = ('s1', 'Padel', 'بادل');
const _Sport _swim = ('s4', 'Swimming', 'سباحة');
const _Sport _tennis = ('s3', 'Tennis', 'تنس');
const _Sport _basket = ('s5', 'Basketball', 'كرة السلة');

Map<String, dynamic> _cls(
  bool ar, {
  String id = 'c1',
  required String en,
  required String arTitle,
  required DateTime start,
  _Sport sport = _football,
  String level = 'beginner',
  String partnerEn = 'Coach Karim',
  String partnerAr = 'الكابتن كريم',
  String seed = 'karim',
  String placeEn = 'Al Quoz Pitch 3',
  String placeAr = 'ملعب القوز 3',
  String? courseId,
  int? index,
  int? count,
  int capacity = 12,
  int spotsLeft = 2,
  String? myStatus,
  int? position,
  bool cancelled = false,
  double? price = 60,
  int minutes = 60,
}) => <String, dynamic>{
  ...classRow(
    id: id,
    courseId: courseId,
    sessionIndex: index,
    sessionCount: count,
    title: ar ? arTitle : en,
    start: start,
    capacity: capacity,
    spotsLeft: spotsLeft,
    myStatus: myStatus,
    position: position,
    cancelled: cancelled,
    reason: cancelled
        ? (ar ? 'الملعب مغلق للصيانة' : 'Pitch closed for maintenance')
        : null,
    price: price,
    conversationId: 'cv1',
  ),
  'end_at': iso(start.add(Duration(minutes: minutes))),
  'sport_id': sport.$1,
  'sport_name_en': sport.$2,
  'sport_name_ar': sport.$3,
  'level': level,
  'partner_name': ar ? partnerAr : partnerEn,
  'partner_avatar_url': 'ds:$seed',
  'partner_verified': true,
  'place_label': ar ? placeAr : placeEn,
  'description': ar
      ? 'أعمار 10–14. التحكم بالكرة والتمرير ومباريات مصغرة. أحضر واقي الساق.'
      : 'Ages 10–14. Ball control, passing, small-sided games. Bring shin pads.',
  'players': <Map<String, dynamic>>[
    for (var i = 0; i < 6; i++)
      {'profile_id': 'p$i', 'display_name': 'P$i', 'avatar_url': 'ds:p$i'},
  ],
};

/// Junior Football Skills, session 3 of 8 on Mon 5 Jan.
Map<String, dynamic> _jfs(
  bool ar, {
  int spotsLeft = 2,
  String? myStatus,
  int? position,
  bool cancelled = false,
}) => _cls(
  ar,
  en: 'Junior Football Skills',
  arTitle: 'مهارات كرة القدم للناشئين',
  start: _d(5),
  courseId: 'co1',
  index: 3,
  count: 8,
  spotsLeft: spotsLeft,
  myStatus: myStatus,
  position: position,
  cancelled: cancelled,
);

Map<String, dynamic> _course(bool ar, String mode) {
  final starts = <DateTime>[
    _d(5),
    _d(7),
    _d(12),
    _d(14),
    _d(19),
    _d(21),
    _d(26),
    _d(28),
  ];
  return <String, dynamic>{
    ...courseRow(mode: mode),
    'title': ar ? 'مهارات كرة القدم للناشئين' : 'Junior Football Skills',
    'partner_name': ar ? 'الكابتن كريم' : 'Coach Karim',
    'partner_avatar_url': 'ds:karim',
    'place_label': ar ? 'ملعب القوز 3' : 'Al Quoz Pitch 3',
    'capacity': 16,
    'session_count': 8,
    'course_price_aed': mode == 'drop_in_only' ? null : 400,
    'drop_in_price_aed': mode == 'course_only' ? null : 60,
    'sessions': <Map<String, dynamic>>[
      for (var i = 0; i < starts.length; i++)
        _cls(
          ar,
          id: 'k${i + 1}',
          en: 'Junior Football Skills',
          arTitle: 'مهارات كرة القدم للناشئين',
          start: starts[i],
          courseId: 'co1',
          index: i + 1,
          count: 8,
          capacity: 16,
          spotsLeft: 4,
          price: null,
        ),
    ],
  };
}

List<Map<String, dynamic>> _list(bool ar) => <Map<String, dynamic>>[
  _jfs(ar),
  _cls(
    ar,
    id: 'c2',
    en: 'Padel Fundamentals',
    arTitle: 'أساسيات البادل',
    start: _d(5, 19, 30),
    sport: _padel,
    level: 'intermediate',
    partnerEn: 'Dubai Padel Academy',
    partnerAr: 'أكاديمية دبي للبادل',
    seed: 'dpa',
    placeEn: 'Padel Pro JLT',
    placeAr: 'بادل برو أبراج بحيرات جميرا',
    spotsLeft: 0,
    myStatus: 'waitlisted',
    position: 2,
    price: 120,
  ),
  _cls(
    ar,
    id: 'c3',
    en: 'Adult Learn-to-Swim',
    arTitle: 'تعلم السباحة للكبار',
    start: _d(6, 8),
    sport: _swim,
    partnerEn: 'AquaFit Club',
    partnerAr: 'نادي أكوا فِت',
    seed: 'aqua',
    placeEn: 'Hamdan Sports Complex',
    placeAr: 'مجمع حمدان الرياضي',
    spotsLeft: 3,
    price: 90,
  ),
  _cls(
    ar,
    id: 'c4',
    en: 'Tennis Match Play',
    arTitle: 'تنس: لعب المباريات',
    start: _d(6, 21),
    sport: _tennis,
    level: 'advanced',
    partnerEn: 'Ace Tennis',
    partnerAr: 'إيس تنس',
    seed: 'ace',
    placeEn: 'Kite Beach Courts',
    placeAr: 'ملاعب كايت بيتش',
    cancelled: true,
    price: 80,
  ),
];

List<Map<String, dynamic>> _calendarDay(bool ar) => <Map<String, dynamic>>[
  _cls(
    ar,
    id: 'd1',
    en: 'Junior Football Skills',
    arTitle: 'مهارات كرة القدم للناشئين',
    start: _d(7),
    courseId: 'co1',
    index: 4,
    count: 8,
    myStatus: 'booked',
  ),
  _cls(
    ar,
    id: 'd2',
    en: 'Basketball Shooting Clinic',
    arTitle: 'عيادة التصويب في كرة السلة',
    start: _d(7, 19, 30),
    sport: _basket,
    partnerEn: 'Hoops Lab',
    partnerAr: 'هوبس لاب',
    seed: 'hoops',
    placeEn: 'Pin · Safa Park Gate 2',
    placeAr: 'دبوس · حديقة الصفا بوابة 2',
    spotsLeft: 1,
  ),
  _cls(
    ar,
    id: 'd3',
    en: 'Padel Fundamentals',
    arTitle: 'أساسيات البادل',
    start: _d(7, 21),
    sport: _padel,
    partnerEn: 'Dubai Padel Academy',
    partnerAr: 'أكاديمية دبي للبادل',
    seed: 'dpa',
    placeEn: 'Padel Pro JLT',
    placeAr: 'بادل برو أبراج بحيرات جميرا',
    spotsLeft: 3,
    minutes: 90,
  ),
];

Future<void> _pump(
  WidgetTester tester,
  Widget home,
  _Ds ds,
  Locale locale, {
  DateTime? now,
}) => pumpFrame(tester, home, ds, locale, now: now ?? _now);

Finder _action(String text) => find.descendant(
  of: find.byKey(ClassDetailScreen.actionKey),
  matching: find.text(text),
);

void main() {
  setUpAll(loadRenderFonts);

  for (final locale in locales) {
    final ar = locale.languageCode == 'ar';
    final tag = ar ? 'AR' : 'EN';

    testWidgets('1A 1B 1C list, calendar, empty ($tag)', (tester) async {
      final ds = _Ds()..listRows = _list(ar);
      await _pump(tester, ClassesScreen(onOpen: (_) {}), ds, locale);
      await shootClasses(tester, '1A_$tag');

      ds.listRows = <Map<String, dynamic>>[..._list(ar), ..._calendarDay(ar)];
      final container = ProviderScope.containerOf(
        tester.element(find.byType(ClassesScreen)),
      );
      container.read(classesMonthProvider.notifier).state = DateTime(2032, 1);
      container.read(classesViewProvider.notifier).state = ClassesView.calendar;
      await settle(tester);
      await tester.tap(find.byKey(ClassMonthCard.dayKey(_d(7, 0))));
      await settle(tester);
      await shootClasses(tester, '1B_$tag');
    });

    testWidgets('1C empty ($tag)', (tester) async {
      await _pump(tester, ClassesScreen(onOpen: (_) {}), _Ds(), locale);
      await shootClasses(tester, '1C_$tag');
    });

    testWidgets('2A 7A book, booked screen ($tag)', (tester) async {
      final ds = _Ds()
        ..classes = {'c1': _jfs(ar)}
        ..courses = {'co1': _course(ar, 'both')};
      await _pump(
        tester,
        const ClassDetailScreen(classId: 'c1'),
        ds,
        locale,
        now: _d(5, 3),
      );
      await shootClasses(tester, '2A_$tag');
      await tester.tap(_action(ar ? 'احجز' : 'Book'));
      await settle(tester);
      expect(find.byType(ClassBookedScreen), findsOneWidget);
      await shootClasses(tester, '7A_$tag');
    });

    testWidgets('2B 7B full, waitlist screen ($tag)', (tester) async {
      final ds = _Ds()
        ..bookStatus = 'waitlisted'
        ..classes = {'c1': _jfs(ar, spotsLeft: 0)}
        ..courses = {'co1': _course(ar, 'both')};
      await _pump(tester, const ClassDetailScreen(classId: 'c1'), ds, locale);
      await shootClasses(tester, '2B_$tag');
      await tester.tap(_action(ar ? 'انضم لقائمة الانتظار' : 'Join waitlist'));
      await settle(tester);
      expect(find.byType(ClassWaitlistScreen), findsOneWidget);
      await shootClasses(tester, '7B_$tag');
    });

    testWidgets('2C waitlisted ($tag)', (tester) async {
      final ds = _Ds()
        ..classes = {
          'c1': _jfs(ar, spotsLeft: 0, myStatus: 'waitlisted', position: 2),
        }
        ..courses = {'co1': _course(ar, 'both')};
      await _pump(tester, const ClassDetailScreen(classId: 'c1'), ds, locale);
      await shootClasses(tester, '2C_$tag');
    });

    testWidgets('2D 7C 7D booked, leave ($tag)', (tester) async {
      final ds = _Ds()
        ..classes = {'c1': _jfs(ar, myStatus: 'booked')}
        ..courses = {'co1': _course(ar, 'both')};
      await _pump(
        tester,
        const ClassDetailScreen(classId: 'c1'),
        ds,
        locale,
        now: _d(4, 18),
      );
      await shootClasses(tester, '2D_$tag');
      await tester.tap(find.byKey(ClassDetailScreen.actionKey));
      await settle(tester);
      expect(find.byType(ClassLeaveSheet), findsOneWidget);
      await shootClasses(tester, '7C_$tag');
      await tester.tap(find.byKey(ClassLeaveSheet.leaveKey));
      await settle(tester);
      await shootClasses(tester, '7D_$tag');
    });

    testWidgets('2E leave locked ($tag)', (tester) async {
      final ds = _Ds()
        ..classes = {'c1': _jfs(ar, myStatus: 'booked')}
        ..courses = {'co1': _course(ar, 'both')};
      await _pump(tester, const ClassDetailScreen(classId: 'c1'), ds, locale);
      await shootClasses(tester, '2E_$tag');
    });

    testWidgets('7E 2F cancelled ($tag)', (tester) async {
      final ds = _Ds()
        ..classes = {'c1': _jfs(ar, myStatus: 'booked', cancelled: true)}
        ..courses = {'co1': _course(ar, 'both')};
      await _pump(tester, const ClassDetailScreen(classId: 'c1'), ds, locale);
      await settle(tester);
      await shootClasses(tester, '7E_$tag');
      await tester.tapAt(const Offset(195, 100));
      await settle(tester);
      await shootClasses(tester, '2F_$tag');
    });

    for (final (code, mode) in <(String, String)>[
      ('3A', 'both'),
      ('3B', 'course_only'),
      ('3C', 'drop_in_only'),
    ]) {
      testWidgets('$code course $mode ($tag)', (tester) async {
        final ds = _Ds()..courses = {'co1': _course(ar, mode)};
        await _pump(
          tester,
          const CourseDetailScreen(courseId: 'co1'),
          ds,
          locale,
          now: _d(9, 10),
        );
        await shootClasses(tester, '${code}_$tag');
      });
    }
  }
}
