import 'package:dabbler/data/models/profile/user_profile.dart';
import 'package:dabbler/data/models/social/post.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/profile/presentation/models/contributor_profile_data.dart';
import 'package:dabbler/features/profile/presentation/models/partner_profile_data.dart';
import 'package:dabbler/features/profile/presentation/providers/partner_profile_provider.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/social/providers/post_providers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'profile_followups_1101_support.dart' show kSports1101;
import 'profile_frames_1113_support.dart';

/// KAN-1115: the Partner frames of `Profiles.dc.html`, as the real screens
/// draw them from an `rpc_partner_profile` payload.

/// The instant of the frame's [day] at [hour] in the class zone (UTC+4).
String _at(int day, int hour) {
  final DateTime tue = frameTuesday();
  return DateTime.utc(tue.year, tue.month, day, hour - 4).toIso8601String();
}

Map<String, dynamic> _sport(String key, String en, String ar) =>
    <String, dynamic>{
      'sport_id': 'sport-$key',
      'sport_key': key,
      'name_en': en,
      'name_ar': ar,
    };
final Map<String, dynamic> _football = _sport(
  'football',
  'Football',
  'كرة القدم',
);
final Map<String, dynamic> _padel = _sport('padel', 'Padel', 'بادل');
final Map<String, dynamic> _tennis = _sport('tennis', 'Tennis', 'تنس');

Map<String, dynamic> _venue(
  String id,
  String en,
  String ar,
  String area,
  List<Map<String, dynamic>> sports, {
  double? rating,
  bool inReview = false,
}) => <String, dynamic>{
  'id': id,
  'in_review': inReview,
  'name_en': en,
  'name_ar': ar,
  'area': area,
  'sports': sports,
  'rating': rating,
  'rating_count': rating == null ? 0 : 9,
  // Never drawn: the row's rating is Dabbler's own.
  'google_rating': 3.3,
};

final Map<String, dynamic> kReviewVenue = _venue(
  'v4',
  'Marina Padel Courts',
  'ملاعب مارينا بادل',
  'Dubai Marina',
  <Map<String, dynamic>>[_padel],
  inReview: true,
);

List<Map<String, dynamic>> frameVenues() => <Map<String, dynamic>>[
  _venue(
    'v1',
    'Al Quoz Pitches',
    'ملاعب القوز',
    'Al Quoz',
    <Map<String, dynamic>>[_football],
    rating: 4.7,
  ),
  _venue(
    'v2',
    'Reform Padel Club',
    'ريفورم بادل',
    'Al Quoz',
    <Map<String, dynamic>>[_padel],
    rating: 4.5,
  ),
  _venue('v3', 'Safa Courts', 'ملاعب الصفا', 'Al Safa', <Map<String, dynamic>>[
    _padel,
    _tennis,
  ]),
  kReviewVenue,
];

Map<String, dynamic> classRow(
  String id,
  String title,
  int day,
  int hour,
  String place,
  String placeAr,
  int n,
  int cap, {
  List<int>? days,
  String status = 'open',
  bool published = true,
}) => <String, dynamic>{
  'kind': days == null ? 'class' : 'course',
  'id': days == null ? id : 'course-$id',
  'class_id': id,
  'course_id': days == null ? null : 'course-$id',
  'title': title,
  'sport_id': 'sport-football',
  'start_at': _at(day, hour),
  'end_at': _at(day, hour + 1),
  'timezone': 'Asia/Dubai',
  'days_of_week': days,
  'start_time': days == null ? null : '${'$hour'.padLeft(2, '0')}:00',
  'place_label': place,
  'place_label_ar': placeAr,
  'capacity': cap,
  'booked_count': n,
  'status': status,
  'is_published': published,
};

List<Map<String, dynamic>> frameClasses(bool ar) {
  String t(String en, String a) => ar ? a : en;
  final String junior = t('Junior Football Skills', 'كورة للناشئين');
  final String kids = t('Kids football, ages 10–14', 'كورة للأطفال، 10–14 سنة');
  return <Map<String, dynamic>>[
    classRow(
      'c1',
      junior,
      18,
      18,
      'Al Quoz Pitch 3',
      'ملعب القوز 3',
      10,
      12,
      days: <int>[1],
    ),
    classRow(
      'c2',
      kids,
      19,
      17,
      'Safa Park Gate 2',
      'حديقة الصفا بوابة 2',
      8,
      12,
    ),
    classRow(
      'c3',
      t('Padel basics', 'أساسيات البادل'),
      9,
      9,
      'Reform Padel Club',
      'ريفورم بادل',
      6,
      8,
      status: 'ended',
    ),
    classRow(
      'c4',
      t('Summer football', 'كورة الصيف'),
      6,
      18,
      'Al Quoz Pitch 3',
      'ملعب القوز 3',
      12,
      12,
      days: <int>[3],
      status: 'ended',
    ),
  ];
}

Map<String, dynamic> partnerJson({
  int venues = 0,
  int classes = 0,
  int courses = 0,
  int people = 0,
  List<Map<String, dynamic>> venueRows = const <Map<String, dynamic>>[],
  List<Map<String, dynamic>> classRows = const <Map<String, dynamic>>[],
  List<Map<String, dynamic>>? upcoming,
  bool upcomingHasMore = false,
}) => <String, dynamic>{
  'is_owner': true,
  'counts': <String, dynamic>{
    'venues': venues,
    'classes_total': classes + courses,
    'classes': classes,
    'courses': courses,
    'people_booked': people,
  },
  'venues': venueRows,
  'classes': classRows,
  'upcoming':
      upcoming ??
      <Map<String, dynamic>>[
        for (final Map<String, dynamic> c in classRows)
          if (c['status'] == 'open') c,
      ],
  'upcoming_has_more': upcomingHasMore,
};

/// The frames' two weekly games.
List<ContributorEntity> frameGames(bool ar) {
  final DateTime tue = frameTuesday();
  ContributorEntity g(
    String id,
    String title,
    int day,
    int hour,
    String venue,
    int n,
    int cap,
  ) {
    final DateTime at = DateTime(tue.year, tue.month, day, hour);
    return ContributorEntity(
      kind: ContributorEntityKind.game,
      id: id,
      title: title,
      sportId: 'sport-football',
      startAt: at,
      endAt: at.add(const Duration(hours: 1)),
      isOrganiser: true,
      venueName: venue,
      rosterCount: n,
      capacity: cap,
      seriesFrequency: 'weekly',
    );
  }

  return <ContributorEntity>[
    g(
      'thu',
      ar ? 'كورة 6 ضد 6' : '6-a-side football',
      21,
      20,
      ar ? 'ملاعب القوز' : 'Al Quoz Pitches',
      10,
      12,
    ),
    g(
      'sat',
      ar ? 'بادل السبت' : 'Saturday padel mix-in',
      23,
      9,
      ar ? 'ريفورم بادل' : 'Reform Padel Club',
      7,
      8,
    ),
  ];
}

ContributorProfileData gamesData(
  List<ContributorEntity> games, {
  List<String> sports = const <String>['padel', 'football'],
}) => ContributorProfileData(
  profileId: 'profile-c',
  isOwner: true,
  games: SourceData<List<ContributorEntity>>(games),
  meetups: const SourceData<List<ContributorEntity>>(<ContributorEntity>[]),
  sports: SourceData<List<ContributorSport>>(<ContributorSport>[
    for (final String s in sports)
      ContributorSport(sportId: 'sport-$s', sportKey: s),
  ]),
);

enum PartnerFrame { classesFirst, venuesFirst, venuesOnly, newAccount }

UserProfile partnerProfile(
  PartnerFrame frame, {
  bool ar = false,
  String persona = 'partner',
}) => UserProfile(
  id: 'profile-c',
  userId: 'user-1',
  username: 'moatazmustapha',
  displayName: ar ? 'معتز' : 'Moataz',
  bio: switch (frame) {
    PartnerFrame.classesFirst =>
      ar
          ? 'حصص كورة وبادل كل أسبوع في القوز، وماتش كل خميس.'
          : 'Football and padel classes in Al Quoz every week, and a '
                'Thursday game.',
    PartnerFrame.venuesFirst =>
      ar
          ? 'بدير 3 ملاعب في دبي، مع حصص وماتشات كل أسبوع.'
          : 'I manage three venues in Dubai, with weekly classes and games.',
    PartnerFrame.venuesOnly =>
      ar ? 'بدير 3 ملاعب في دبي.' : 'I manage three venues in Dubai.',
    PartnerFrame.newAccount => ar ? 'جديد على دابلر.' : 'New on Dabbler.',
  },
  city: ar ? 'دبي' : 'Dubai',
  personaType: persona,
  profileType: 'personal',
  primarySport: 'sport-padel',
  interests: switch (frame) {
    PartnerFrame.classesFirst || PartnerFrame.venuesFirst => const <String>[
      'sport-padel',
      'sport-basketball',
      'sport-running',
    ],
    _ => const <String>[],
  },
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

Map<String, dynamic> framePayload(PartnerFrame frame, {bool ar = false}) =>
    switch (frame) {
      PartnerFrame.classesFirst => partnerJson(
        classes: 38,
        courses: 8,
        people: 412,
        classRows: frameClasses(ar),
      ),
      PartnerFrame.venuesFirst => partnerJson(
        venues: 3,
        classes: 38,
        courses: 8,
        people: 412,
        venueRows: frameVenues(),
        classRows: frameClasses(ar),
      ),
      PartnerFrame.venuesOnly => partnerJson(
        venues: 3,
        venueRows: frameVenues(),
      ),
      PartnerFrame.newAccount => partnerJson(),
    };

/// Pumps the owner's or the visitor's screen of [frame].
Future<List<String>> pumpPartner(
  WidgetTester tester,
  PartnerFrame frame, {
  bool visitor = false,
  Locale locale = const Locale('en'),
  double height = 2400,
  String persona = 'partner',
  Map<String, dynamic>? payload,
  List<ContributorEntity>? games,
  Future<PartnerProfileData> Function()? read,
  bool withPosts = true,
}) {
  final bool ar = locale.languageCode == 'ar';
  final bool full =
      frame == PartnerFrame.classesFirst || frame == PartnerFrame.venuesFirst;
  final List<String> sports = full
      ? const <String>['padel', 'football']
      : const <String>[];
  final bool isNew = frame == PartnerFrame.newAccount;
  return pumpProfileFrame(
    tester,
    visitor
        ? ProfileFrame.visitor
        : isNew
        ? ProfileFrame.newUser
        : ProfileFrame.own,
    locale: locale,
    height: height,
    profile: partnerProfile(frame, ar: ar, persona: persona),
    played: sports,
    // Monday morning, before the frame's first session.
    now: frameTuesday().subtract(const Duration(hours: 14)),
    framePosts: isNew || !withPosts
        ? <Post>[]
        : <Post>[
            framePost(
              'post-1',
              ar
                  ? 'فاضل مكانين في كورة للناشئين. هات واقي الساق.'
                  : 'Two spots left in Junior Football Skills. Bring shin '
                        'pads.',
              const Duration(hours: 2),
              18,
              14,
              1100,
            ),
            framePost(
              'post-2',
              ar
                  ? 'كورس جديد بيبدأ الشهر ده. 8 حصص، لكل المستويات.'
                  : 'New course starts this month. Eight sessions, all levels.',
              const Duration(days: 2),
              39,
              8,
              1600,
            ),
          ],
    data: () async => gamesData(
      games ?? (full ? frameGames(ar) : <ContributorEntity>[]),
      sports: sports,
    ),
    extra: <Override>[
      partnerProfileProvider.overrideWith(
        (ref, id) =>
            read?.call() ??
            Future<PartnerProfileData>.value(
              PartnerProfileData.fromJson(
                payload ?? framePayload(frame, ar: ar),
              ),
            ),
      ),
      // `جري` is the frame's name for running.
      sportsProvider.overrideWith((ref) async => <Sport>[...kSports1101]),
      activeProfileTypeProvider.overrideWith((ref) => persona),
    ],
  );
}
