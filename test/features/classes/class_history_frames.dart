// KAN-1119: the events of the Classes history frames (`HIST_EVENTS`,
// `Classes & Courses.dc.html`): the same classes, on the same days, so the
// boxes read the frames' own numbers.

import 'class_history_support.dart';

typedef _Base = ({
  (String, String) title,
  String sport,
  String? level,
  (String, String) host,
  String avatar,
  (String, String) place,
  double price,
  int cap,
});

const _coach = ('Moataz', 'معتز');
const _pin = ('Pin · Safa Park Gate 2', 'دبوس · حديقة الصفا بوابة 2');
const _jlt = ('Padel Pro JLT', 'بادل برو أبراج بحيرات جميرا');
const _academy = ('Dubai Padel Academy', 'أكاديمية دبي للبادل');
const _quoz = ('Al Quoz Pitch 3', 'ملعب القوز 3');

const Map<String, _Base> _bases = <String, _Base>{
  'swim': (
    title: ('Adult Learn-to-Swim', 'تعلم السباحة للكبار'),
    sport: 'swimming',
    level: 'beginner',
    host: ('AquaFit Club', 'نادي أكوا فِت'),
    avatar: 'aqua',
    place: ('Hamdan Sports Complex', 'مجمع حمدان الرياضي'),
    price: 90,
    cap: 12,
  ),
  'padel': (
    title: ('Padel Fundamentals', 'أساسيات البادل'),
    sport: 'padel',
    level: 'intermediate',
    host: _academy,
    avatar: 'dpa',
    place: _jlt,
    price: 120,
    cap: 12,
  ),
  'hoops': (
    title: ('Basketball Shooting Clinic', 'عيادة التصويب في كرة السلة'),
    sport: 'basketball',
    level: null,
    host: ('Hoops Lab', 'هوبس لاب'),
    avatar: 'hoops',
    place: _pin,
    price: 60,
    cap: 12,
  ),
  'taster': (
    title: ('Padel taster', 'تجربة بادل'),
    sport: 'padel',
    level: 'beginner',
    host: _academy,
    avatar: 'dpa',
    place: _jlt,
    price: 0,
    cap: 12,
  ),
  'kids': (
    title: ('Kids football, ages 10–14', 'كورة للأطفال، 10–14 سنة'),
    sport: 'football',
    level: null,
    host: _coach,
    avatar: 'Moataz',
    place: _pin,
    price: 60,
    cap: 12,
  ),
  'basics': (
    title: ('Padel basics', 'أساسيات البادل'),
    sport: 'padel',
    level: 'beginner',
    host: _coach,
    avatar: 'Moataz',
    place: ('Reform Padel Club', 'ريفورم بادل'),
    price: 80,
    cap: 8,
  ),
  'open': (
    title: ('Open football session', 'حصة كورة مفتوحة'),
    sport: 'football',
    level: null,
    host: _coach,
    avatar: 'Moataz',
    place: _quoz,
    price: 0,
    cap: 12,
  ),
  'junior': (
    title: ('Junior Football Skills', 'كورة للناشئين'),
    sport: 'football',
    level: 'beginner',
    host: _coach,
    avatar: 'Moataz',
    place: _quoz,
    price: 60,
    cap: 12,
  ),
};

/// One class of the frames, as `rpc_my_classes` sends it: [paid] for the
/// viewer's own booking, [paidCount] of [booked] for its host.
Map<String, dynamic> frameHistoryClass(
  String id,
  String base,
  DateTime at, {
  bool ar = false,
  bool? paid,
  int booked = 9,
  int? paidCount,
  String status = 'ended',
  String? my,
}) {
  final b = _bases[base]!;
  return frameClass(
    id,
    ar,
    sport: b.sport,
    title: b.title,
    start: at,
    level: b.level,
    host: b.host,
    avatar: b.avatar,
    place: b.place,
    price: b.price,
    capacity: b.cap,
    booked: booked,
    status: status,
    my: my,
    session: base == 'junior' ? (3, 8) : null,
  )..addAll(<String, dynamic>{'my_paid': paid, 'paid_count': paidCount});
}

/// The past slots `(days back, hour, minute, base, every n weeks)`, from the
/// week of Sat 3 Jan 2026 back, newest first.
List<(String, DateTime)> _slots(
  List<(int, int, int, String, int)> slots,
  int total,
) {
  final out = <(String, DateTime)>[];
  for (var w = 0; out.length < total; w++) {
    for (final (back, h, m, base, every) in slots) {
      if (w % every == 0 && out.length < total) {
        out.add((base, DateTime(2026, 1, 3 - w * 7 - back, h, m)));
      }
    }
  }
  return out;
}

/// The Contributor's 14 classes and the Partner's 46.
HistoryDs classHistoryDs({bool ar = false}) {
  Map<String, dynamic> mine(
    String id,
    String base,
    DateTime at,
    String status, {
    required bool? paid,
  }) => frameHistoryClass(
    id,
    base,
    at,
    ar: ar,
    status: status,
    paid: paid,
    my: 'booked',
  );
  final attended = _slots(const <(int, int, int, String, int)>[
    (0, 8, 0, 'swim', 1),
    (2, 19, 30, 'padel', 1),
    (5, 19, 30, 'hoops', 2),
    (6, 18, 0, 'taster', 6),
  ], 12);
  final hosted = _slots(const <(int, int, int, String, int)>[
    (0, 17, 0, 'kids', 1),
    (2, 18, 0, 'basics', 1),
    (5, 18, 0, 'junior', 3),
    (6, 10, 0, 'open', 8),
  ], 44);
  return HistoryDs(ar)
    ..my['booked:upcoming'] = <Map<String, dynamic>>[
      mine('u0', 'swim', DateTime(2026, 1, 6, 8), 'open', paid: true),
      mine('u1', 'padel', DateTime(2026, 1, 8, 19, 30), 'open', paid: false),
    ]
    ..my['booked:past'] = <Map<String, dynamic>>[
      for (final (i, (base, at)) in attended.indexed)
        mine(
          'c$i',
          base,
          at,
          i == 5 || i == 9 ? 'cancelled' : 'ended',
          paid: i != 1 && i != 7,
        ),
    ]
    ..my['hosting:upcoming'] = <Map<String, dynamic>>[
      frameHistoryClass(
        'u0',
        'junior',
        DateTime(2026, 1, 5, 18),
        ar: ar,
        status: 'open',
        booked: 10,
        paidCount: 10,
      ),
      frameHistoryClass(
        'u1',
        'kids',
        DateTime(2026, 1, 6, 17),
        ar: ar,
        status: 'open',
        booked: 8,
        paidCount: 6,
      ),
    ]
    ..my['hosting:past'] = <Map<String, dynamic>>[
      for (final (i, (base, at)) in hosted.indexed)
        () {
          final cap = _bases[base]!.cap;
          final booked = cap - (i % 4 == 0 ? 2 : (i % 4 == 2 ? 1 : 0));
          final short = const <int>{1, 6, 11, 18, 29}.contains(i);
          return frameHistoryClass(
            'p$i',
            base,
            at,
            ar: ar,
            booked: booked,
            paidCount: short ? booked - 1 - (i % 2) : booked,
            status: const <int>{4, 15, 24, 37}.contains(i)
                ? 'cancelled'
                : 'ended',
          );
        }(),
    ];
}
