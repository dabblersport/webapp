// KAN-1116: the data of the Upcoming row and Classes history frames
// (1A, 1B, 6A-6D), shared by the behaviour and the render tests.

import 'classes_harness.dart';

/// Mon 5 Jan 2026, 10:00: 8 hours before the first class, as the frames count.
final DateTime kFrameNow = DateTime(2026, 1, 5, 10);

const Map<String, (String, String, String)> kSports =
    <String, (String, String, String)>{
      'football': ('s2', 'Football', 'كرة القدم'),
      'padel': ('s1', 'Padel', 'بادل'),
      'basketball': ('s5', 'Basketball', 'كرة السلة'),
      'swimming': ('s4', 'Swimming', 'سباحة'),
      'volleyball': ('s6', 'Volleyball', 'كرة الطائرة'),
      'tennis': ('s3', 'Tennis', 'تنس'),
    };

/// One frame class, `(en, ar)` texts resolved by [ar]; as every class RPC
/// sends it.
Map<String, dynamic> frameClass(
  String id,
  bool ar, {
  required String sport,
  required (String, String) title,
  required DateTime start,
  String? level,
  required (String, String) host,
  required String avatar,
  required (String, String) place,
  double price = 60,
  String? my,
  int? position,
  String status = 'open',
  int capacity = 12,
  int booked = 9,
  (int, int)? session,
}) {
  final (sid, en, arName) = kSports[sport]!;
  String t((String, String) v) => ar ? v.$2 : v.$1;
  return <String, dynamic>{
    'class_id': id,
    'course_id': session == null ? null : 'co-$id',
    'session_index': session?.$1,
    'session_count': session?.$2,
    'title': t(title),
    'sport_id': sid,
    'sport_name_en': en,
    'sport_name_ar': arName,
    'level': level,
    'partner_name': t(host),
    'partner_avatar_url': 'ds:$avatar',
    'place_label': t(place),
    'start_at': iso(start),
    'end_at': iso(start.add(const Duration(hours: 1))),
    'capacity': capacity,
    'booked_count': booked,
    'spots_left': capacity - booked,
    'price_aed': price,
    'my_status': my,
    'my_waitlist_position': position,
    'status': status,
    'is_cancelled': status == 'cancelled',
  };
}

Map<String, dynamic> junior(
  bool ar,
  DateTime at, {
  String id = 'junior',
  String status = 'open',
  String? my,
  (int, int) session = (3, 8),
  int booked = 9,
}) => frameClass(
  id,
  ar,
  sport: 'football',
  title: ('Junior Football Skills', 'مهارات كرة القدم للناشئين'),
  start: at,
  level: 'beginner',
  host: ('Coach Karim', 'الكابتن كريم'),
  avatar: 'karim',
  place: ('Al Quoz Pitch 3', 'ملعب القوز 3'),
  session: session,
  status: status,
  my: my,
  booked: booked,
);

Map<String, dynamic> padel(
  bool ar,
  DateTime at, {
  String id = 'padel',
  String? my,
  int? position,
  String status = 'full',
}) => frameClass(
  id,
  ar,
  sport: 'padel',
  title: ('Padel Fundamentals', 'أساسيات البادل'),
  start: at,
  level: 'intermediate',
  host: ('Dubai Padel Academy', 'أكاديمية دبي للبادل'),
  avatar: 'dpa',
  place: ('Padel Pro JLT', 'بادل برو أبراج بحيرات جميرا'),
  price: 120,
  my: my,
  position: position,
  booked: 12,
  status: status,
);

Map<String, dynamic> swim(
  bool ar,
  DateTime at, {
  String id = 'swim',
  String? my,
  String status = 'open',
}) => frameClass(
  id,
  ar,
  sport: 'swimming',
  title: ('Adult Learn-to-Swim', 'تعلم السباحة للكبار'),
  start: at,
  level: 'beginner',
  host: ('AquaFit Club', 'نادي أكوا فِت'),
  avatar: 'aqua',
  place: ('Hamdan Sports Complex', 'مجمع حمدان الرياضي'),
  price: 90,
  my: my,
  status: status,
);

Map<String, dynamic> hoops(
  bool ar,
  DateTime at, {
  String id = 'hoops',
  String? my,
  String status = 'open',
  (String, String) place = (
    'Pin · Safa Park Gate 2',
    'دبوس · حديقة الصفا بوابة 2',
  ),
}) => frameClass(
  id,
  ar,
  sport: 'basketball',
  title: ('Basketball Shooting Clinic', 'عيادة التصويب في كرة السلة'),
  start: at,
  host: ('Hoops Lab', 'هوبس لاب'),
  avatar: 'hoops',
  place: place,
  my: my,
  status: status,
);

Map<String, dynamic> tennis(bool ar, DateTime at) => frameClass(
  'tennis',
  ar,
  sport: 'tennis',
  title: ('Tennis Match Play', 'تنس: لعب المباريات'),
  start: at,
  level: 'advanced',
  host: ('Ace Tennis', 'إيس تنس'),
  avatar: 'ace',
  place: ('Kite Beach Courts', 'ملاعب كايت بيتش'),
  price: 80,
  my: 'booked',
  status: 'cancelled',
);

Map<String, dynamic> kids(
  bool ar,
  DateTime at, {
  required String id,
  String status = 'ended',
}) => frameClass(
  id,
  ar,
  sport: 'football',
  title: ('Kids football, ages 10–14', 'كرة قدم للأطفال، 10–14 سنة'),
  start: at,
  host: ('Coach Karim', 'الكابتن كريم'),
  avatar: 'karim',
  place: ('Pin · Safa Park Gate 2', 'دبوس · حديقة الصفا بوابة 2'),
  booked: 10,
  status: status,
);

/// Answers `rpc_my_classes` by role and time, paged as the server does.
class HistoryDs extends FakeClassesDataSource {
  HistoryDs(this.ar);

  final bool ar;
  final Map<String, List<Map<String, dynamic>>> my =
      <String, List<Map<String, dynamic>>>{};

  /// Every read: role, when, before.
  final List<(String, String, DateTime?)> reads =
      <(String, String, DateTime?)>[];

  /// Throws on the reads it answers true for.
  bool Function(String role, String when, DateTime? before) fails =
      (_, __, ___) => false;

  @override
  Future<List<Map<String, dynamic>>> sports() async => <Map<String, dynamic>>[
    for (final (id, en, arName) in kSports.values)
      {'id': id, 'name_en': en, 'name_ar': arName},
  ];

  @override
  Future<List<Map<String, dynamic>>> myClasses(
    String role,
    String when, {
    int limit = 50,
    DateTime? before,
  }) async {
    reads.add((role, when, before));
    if (fails(role, when, before)) throw Exception('offline');
    return <Map<String, dynamic>>[
      for (final r in my['$role:$when'] ?? const <Map<String, dynamic>>[])
        if (before == null ||
            (r['start_at'] as String).compareTo(iso(before)) < 0)
          r,
    ].take(limit).toList();
  }
}

/// The list of 1A: today, tomorrow, and the cancelled tennis class.
HistoryDs listDs(bool ar) => HistoryDs(ar)
  ..listRows = <Map<String, dynamic>>[
    junior(ar, DateTime(2026, 1, 5, 18)),
    padel(ar, DateTime(2026, 1, 5, 19, 30), my: 'waitlisted', position: 2),
    swim(ar, DateTime(2026, 1, 6, 8)),
  ]
  ..my['booked:upcoming'] = <Map<String, dynamic>>[
    padel(ar, DateTime(2026, 1, 5, 19, 30), my: 'waitlisted', position: 2),
    tennis(ar, DateTime(2026, 1, 6, 21)),
  ];

/// The month of 1B: each day's sports, the booked days, and the three classes
/// of the picked day, Wed 7 Jan.
HistoryDs calendarDs(bool ar) {
  const days = <int, List<String>>{
    1: <String>['football'],
    3: <String>['padel'],
    5: <String>['football', 'padel'],
    6: <String>['swimming'],
    8: <String>['tennis'],
    10: <String>['padel', 'swimming'],
    12: <String>['football'],
    13: <String>['padel'],
    14: <String>['football', 'basketball'],
    15: <String>['tennis'],
    17: <String>['swimming', 'padel'],
    19: <String>['football'],
    20: <String>['padel'],
    21: <String>['football'],
    24: <String>['padel', 'tennis'],
    26: <String>['football'],
    27: <String>['swimming'],
    28: <String>['football', 'padel'],
    31: <String>['basketball'],
  };
  const booked = <int>{5, 12, 14, 19, 21, 26, 28};
  final seven = <Map<String, dynamic>>[
    junior(ar, DateTime(2026, 1, 7, 18), my: 'booked'),
    hoops(ar, DateTime(2026, 1, 7, 19, 30))
      ..['spots_left'] = 1
      ..['booked_count'] = 11,
    padel(ar, DateTime(2026, 1, 7, 21), status: 'open')
      ..['end_at'] = iso(DateTime(2026, 1, 7, 22, 30))
      ..['spots_left'] = 3
      ..['booked_count'] = 9,
  ];
  return HistoryDs(ar)
    ..listRows = <Map<String, dynamic>>[
      ...seven,
      for (final e in days.entries)
        for (final (i, sport) in e.value.indexed)
          frameClass(
            'd${e.key}-$sport',
            ar,
            sport: sport,
            title: ('A class', 'حصة'),
            start: DateTime(2026, 1, e.key, 18 + i),
            host: ('Coach Karim', 'الكابتن كريم'),
            avatar: 'karim',
            place: ('Al Quoz Pitch 3', 'ملعب القوز 3'),
            my: i == 0 && booked.contains(e.key) ? 'booked' : null,
          ),
    ];
}

/// The histories of 6A-6C.
HistoryDs historyDs(bool ar) => HistoryDs(ar)
  ..my['hosting:past'] = <Map<String, dynamic>>[
    kids(ar, DateTime(2026, 1, 3, 17), id: 'k1'),
    junior(
      ar,
      DateTime(2026, 1, 1, 18),
      status: 'ended',
      session: (2, 8),
      booked: 12,
    ),
    kids(ar, DateTime(2025, 12, 29, 17), id: 'k2', status: 'cancelled'),
  ]
  ..my['booked:past'] = <Map<String, dynamic>>[
    swim(ar, DateTime(2026, 1, 3, 8), my: 'booked', status: 'ended'),
    padel(ar, DateTime(2026, 1, 1, 19, 30), my: 'booked', status: 'ended'),
    hoops(ar, DateTime(2025, 12, 29, 19, 30), my: 'booked', status: 'ended'),
  ];
