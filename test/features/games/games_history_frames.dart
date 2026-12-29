// KAN-1119: the events of the Games history frames (`HIST_EVENTS`,
// `Listings.dc.html`): the same games, on the same days, so the boxes read the
// frames' own numbers.

import 'package:dabbler/features/games/data/models/nearby_game_model.dart';

/// Mon 5 Jan 2026, before the first coming game.
final DateTime kGamesFrameNow = DateTime(2026, 1, 5, 10);

/// Name in English and Arabic, format, sport, skill range, venue, metres,
/// capacity and price.
typedef _Base = ({
  (String, String) title,
  String sport,
  (String, String) format,
  (int, int) skill,
  (String, String) venue,
  double metres,
  int cap,
  double price,
});

const Map<String, _Base> _bases = <String, _Base>{
  'foot6': (
    title: ('6-a-side football', 'كورة 6 ضد 6'),
    sport: 'Football',
    format: ('6-a-side', '6 ضد 6'),
    skill: (4, 6),
    venue: ('Al Quoz Pitches', 'ملاعب القوز'),
    metres: 4200,
    cap: 12,
    price: 40,
  ),
  'mixin': (
    title: ('Saturday padel mix-in', 'بادل السبت'),
    sport: 'Padel',
    format: ('Doubles', 'زوجي'),
    skill: (1, 3),
    venue: ('Reform Padel Club', 'ريفورم بادل'),
    metres: 4800,
    cap: 8,
    price: 65,
  ),
  'doubles': (
    title: ('Padel doubles', 'بادل زوجي'),
    sport: 'Padel',
    format: ('Doubles', 'زوجي'),
    skill: (7, 10),
    venue: ('Reform Padel Club', 'ريفورم بادل'),
    metres: 4800,
    cap: 4,
    price: 65,
  ),
};

/// One game of the frames. [ar] writes its texts in Arabic.
NearbyGameModel frameGame(
  String id,
  String base,
  DateTime at, {
  bool ar = false,
  required int joined,
  bool mine = false,
  bool took = false,
  bool cancelled = false,
}) {
  final b = _bases[base]!;
  String t((String, String) v) => ar ? v.$2 : v.$1;
  return NearbyGameModel(
    id: id,
    title: t(b.title),
    sportName: b.sport,
    sportId: const {'Football': 's1', 'Padel': 's2'}[b.sport],
    scheduledAt: at,
    endAt: at.add(const Duration(minutes: 90)),
    status: cancelled ? 'cancelled' : 'ended',
    venueName: t(b.venue),
    distanceMeters: b.metres,
    playerCount: joined,
    spotsRemaining: b.cap - joined,
    isPublic: true,
    isCreated: mine,
    isJoined: took,
    minSkill: b.skill.$1,
    maxSkill: b.skill.$2,
    variantNameEn: b.format.$1,
    variantNameAr: b.format.$2,
    priceAed: b.price,
  );
}

/// The past slots `(days back, hour, base, every n weeks)`, from the week of
/// Sat 3 Jan 2026 back.
List<(String, DateTime)> _slots(
  List<(int, int, String, int)> slots,
  int total,
) {
  final out = <(String, DateTime)>[];
  for (var w = 0; out.length < total; w++) {
    for (final (back, hour, base, every) in slots) {
      if (w % every == 0 && out.length < total) {
        out.add((base, DateTime(2026, 1, 3 - w * 7 - back, hour)));
      }
    }
  }
  return out;
}

int _full(String base, int i, bool cancelled) {
  final cap = _bases[base]!.cap;
  return cancelled ? (cap / 3).ceil() : cap - (cap > 4 && i % 3 == 1 ? 1 : 0);
}

/// The Contributor's 89 games, and the ids of the three they missed.
({List<NearbyGameModel> games, Set<String> missed}) contributorGames(bool ar) {
  final games = <NearbyGameModel>[
    frameGame(
      'u0',
      'doubles',
      DateTime(2026, 1, 6, 19),
      ar: ar,
      joined: 3,
      took: true,
    ),
    frameGame(
      'u1',
      'foot6',
      DateTime(2026, 1, 8, 20),
      ar: ar,
      joined: 10,
      mine: true,
    ),
    frameGame(
      'u2',
      'mixin',
      DateTime(2026, 1, 10, 9),
      ar: ar,
      joined: 7,
      mine: true,
    ),
  ];
  final missed = <String>{};
  var org = 0, other = 0;
  final slots = _slots(const <(int, int, String, int)>[
    (0, 20, 'doubles', 2),
    (0, 9, 'mixin', 1),
    (2, 20, 'foot6', 1),
    (5, 19, 'doubles', 1),
  ], 86);
  for (final (i, (base, at)) in slots.indexed) {
    final mine = base != 'doubles' && org < 36;
    final n = mine ? ++org : ++other;
    final cancelled = mine ? n == 4 : const <int>{6, 21, 40}.contains(n);
    final onlyOrganised = mine && (n % 5 == 2 || n % 5 == 0 || n == 36);
    if (!mine && const <int>{3, 17, 33}.contains(n)) missed.add('g$i');
    games.add(
      frameGame(
        'g$i',
        base,
        at,
        ar: ar,
        joined: _full(base, i, cancelled),
        mine: mine,
        took: !onlyOrganised,
        cancelled: cancelled,
      ),
    );
  }
  return (games: games, missed: missed);
}

/// The Partner's 12 games.
List<NearbyGameModel> partnerGames(bool ar) => <NearbyGameModel>[
  frameGame(
    'u0',
    'foot6',
    DateTime(2026, 1, 8, 20),
    ar: ar,
    joined: 10,
    mine: true,
  ),
  frameGame(
    'u1',
    'mixin',
    DateTime(2026, 1, 10, 9),
    ar: ar,
    joined: 7,
    mine: true,
  ),
  for (final (i, (base, at)) in _slots(const <(int, int, String, int)>[
    (2, 20, 'foot6', 1),
  ], 10).indexed)
    frameGame(
      'p$i',
      base,
      at,
      ar: ar,
      joined: _full(base, i, i == 3),
      mine: true,
      cancelled: i == 3,
    ),
];
