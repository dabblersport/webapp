// KAN-1093: the filter sheet, the heart, the players card, "Waitlist when
// full", the new My classes fields and the class notification kinds.

import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/features/classes/domain/class_draft.dart';
import 'package:dabbler/features/classes/domain/class_draft_edit.dart';
import 'package:dabbler/features/classes/domain/class_models.dart';
import 'package:dabbler/features/classes/presentation/screens/class_composer_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/class_detail_screen.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_detail_parts.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_filter_sheet.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_info_cards.dart';
import 'package:dabbler/features/notifications/domain/notification_kind_table_class.dart';
import 'package:dabbler/features/notifications/data/models/notification_model.dart';
import 'package:dabbler/features/notifications/domain/notification_kinds.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'classes_harness.dart';

class _FavDs extends FakeClassesDataSource {
  bool saved = false;

  @override
  Future<Map<String, dynamic>> call(
    String fn,
    Map<String, dynamic> params,
  ) async {
    if (fn == SupabaseConfig.rpcToggleClassFavouriteFn) {
      calls.add((fn, params));
      if (failWith != null) throw failWith!;
      saved = !saved;
      return {'is_favourite': saved};
    }
    return super.call(fn, params);
  }
}

ClassDraft _filled({bool course = false}) {
  final d = ClassDraft()
    ..type = course ? ClassDraftType.course : ClassDraftType.single
    ..sportId = 's1'
    ..title = 'Padel Fundamentals'
    ..placeLabel = 'Padel Pro JLT'
    ..placeKind = ClassPlaceKind.pin
    ..pinLat = 25.1
    ..pinLng = 55.2
    ..date = DateTime(2030, 1, 7)
    ..startMinutes = 18 * 60
    ..durationMinutes = 60
    ..capacity = 12
    ..priceAed = 120
    ..bookingMode = CourseBookingMode.both
    ..coursePriceAed = 400;
  if (course) d.weekdays.addAll(<int>[1, 3]);
  return d;
}

AppNotification _n(String kind, Map<String, dynamic> args) => AppNotification(
  id: 'n1',
  toUserId: 'me',
  kindKey: kind,
  title: 'server title',
  body: 'server body',
  args: args,
  isRead: false,
  schemaVersion: 2,
  createdAt: DateTime(2030, 1, 5),
);

void main() {
  group('filter sheet', () {
    for (final locale in locales) {
      final ar = locale.languageCode == 'ar';
      testWidgets(
        'level and day chips narrow the list (${locale.languageCode})',
        (tester) async {
          final ds = FakeClassesDataSource()
            ..listRows = <Map<String, dynamic>>[
              classRow(),
              {
                ...classRow(id: 'c2', title: 'Advanced Drills'),
                'level': 'advanced',
              },
            ];
          late WidgetRef captured;
          await pumpClasses(
            tester,
            Consumer(
              builder: (context, ref, _) {
                captured = ref;
                return Center(
                  child: DabblerButton(
                    label: 'open',
                    onPressed: () => showClassFilterSheet(context, ref),
                  ),
                );
              },
            ),
            ds,
            locale: locale,
          );
          await tester.tap(find.text('open'));
          await settle(tester);
          expect(find.byKey(ClassFilterBody.levelKey), findsOneWidget);
          expect(find.byKey(ClassFilterBody.dayKey), findsOneWidget);
          expect(find.byKey(ClassFilterBody.sportsKey), findsOneWidget);
          await tester.tap(
            find.descendant(
              of: find.byKey(ClassFilterBody.levelKey),
              matching: find.text(ar ? 'متقدم' : 'Advanced'),
            ),
          );
          await settle(tester);
          expect(
            captured.read(classesLevelFilterProvider),
            ClassLevel.advanced,
          );
          // Tapping it again clears the level.
          await tester.tap(
            find.descendant(
              of: find.byKey(ClassFilterBody.levelKey),
              matching: find.text(ar ? 'متقدم' : 'Advanced'),
            ),
          );
          await settle(tester);
          expect(captured.read(classesLevelFilterProvider), isNull);
        },
      );
    }
  });

  group('heart', () {
    testWidgets('saves, then unsaves, through the RPC', (tester) async {
      final ds = _FavDs()..classes = {'c1': classRow()};
      await pumpClasses(tester, const ClassDetailScreen(classId: 'c1'), ds);
      bool shown() => tester
          .widget<ClassDetailBand>(find.byType(ClassDetailBand))
          .favourite;
      expect(shown(), isFalse);
      await tester.tap(find.byKey(ClassDetailBand.favouriteKey));
      await settle(tester);
      expect(ds.fns, contains(SupabaseConfig.rpcToggleClassFavouriteFn));
      expect(ds.calls.last.$2, <String, dynamic>{'p_class_id': 'c1'});
      expect(ds.saved, isTrue);
      expect(shown(), isTrue);
      await tester.tap(find.byKey(ClassDetailBand.favouriteKey));
      await settle(tester);
      expect(ds.saved, isFalse);
      expect(shown(), isFalse);
    });

    testWidgets('a failed save puts the heart back', (tester) async {
      final ds = _FavDs()..classes = {'c1': classRow()};
      await pumpClasses(tester, const ClassDetailScreen(classId: 'c1'), ds);
      ds.failWith = Exception('offline');
      await tester.tap(find.byKey(ClassDetailBand.favouriteKey));
      await settle(tester);
      final band = tester.widget<ClassDetailBand>(find.byType(ClassDetailBand));
      expect(band.favourite, isFalse);
    });
  });

  group('players card', () {
    Future<void> pump(WidgetTester tester, Widget card) =>
        pumpClasses(tester, Center(child: card), FakeClassesDataSource());

    testWidgets('open: the brand bar, the count and +N', (tester) async {
      await pump(
        tester,
        const ClassPlayersCard(
          booked: 10,
          capacity: 12,
          players: <ClassPlayer>[
            ClassPlayer(profileId: 'p1', displayName: 'Sara M.'),
            ClassPlayer(profileId: 'p2', displayName: 'Omar K.'),
          ],
          more: 4,
        ),
      );
      expect(find.text('10 of 12 booked'), findsOneWidget);
      expect(find.byKey(ClassPlayersCard.moreKey), findsOneWidget);
      expect(find.text('+4'), findsOneWidget);
      final bar = tester.widget<DabblerProgressBar>(
        find.byType(DabblerProgressBar),
      );
      expect(bar.tone, DabblerProgressBarTone.brand);
    });

    testWidgets('full: the strong error bar (2B), no +N', (tester) async {
      await pump(tester, const ClassPlayersCard(booked: 12, capacity: 12));
      expect(find.text('12 of 12 booked'), findsOneWidget);
      expect(find.byKey(ClassPlayersCard.moreKey), findsNothing);
      final bar = tester.widget<DabblerProgressBar>(
        find.byType(DabblerProgressBar),
      );
      expect(bar.tone, DabblerProgressBarTone.errorStrong);
    });
  });

  group('waitlist when full', () {
    test('always sent on create; the edit sends a change', () {
      expect(_filled().classParams('me', 'r1')['p_waitlist_when_full'], isTrue);
      final off = _filled()..waitlistWhenFull = false;
      expect(off.classParams('me', 'r1')['p_waitlist_when_full'], isFalse);
      expect(
        (_filled(course: true)..waitlistWhenFull = false).courseParams(
          'me',
          'r1',
        )['p_waitlist_when_full'],
        isFalse,
      );
    });

    test('the class json reads it, and a missing key means on', () {
      expect(ClassDetail.fromJson(classRow()).waitlistWhenFull, isTrue);
      expect(
        ClassDetail.fromJson({
          ...classRow(),
          'waitlist_when_full': false,
        }).waitlistWhenFull,
        isFalse,
      );
    });

    test('an edit prefills it and sends only a change', () {
      final c = ClassDetail.fromJson({
        ...classRow(owner: true),
        'waitlist_when_full': false,
      });
      final edit = ClassEdit.ofClass(c);
      expect(edit.draft.waitlistWhenFull, isFalse);
      expect(edit.params().containsKey('p_waitlist_when_full'), isFalse);
      edit.draft.waitlistWhenFull = true;
      expect(edit.params()['p_waitlist_when_full'], isTrue);
    });

    testWidgets(
      'the Spots and price toggle turns it off and the publish sends it',
      (tester) async {
        final ds = FakeClassesDataSource();
        await pumpClasses(
          tester,
          ClassComposerScreen(
            draft: _filled(),
            initialStep: ClassStep.price,
            onPublished: (_, _) {},
          ),
          ds,
          partner: true,
        );
        const waitlist = ValueKey<String>('class-create-waitlist');
        expect(find.byKey(waitlist), findsOneWidget);
        expect(rich('Waitlist when full'), findsOneWidget);
        await tester.tap(
          find.descendant(
            of: find.byKey(waitlist),
            matching: find.byType(DabblerToggle),
          ),
        );
        await settle(tester);
        for (var i = 0; i < 3; i++) {
          await tester.tap(classContinue());
          await settle(tester);
        }
        expect(ds.fns, <String>[SupabaseConfig.rpcCreateClassFn]);
        expect(ds.calls.single.$2['p_waitlist_when_full'], isFalse);
      },
    );
  });

  group('My classes row', () {
    test('reads level, price and the partner', () {
      final r = MyClassRow.fromJson({
        ...classRow(),
        'status': 'open',
        'booked_count': 3,
        'level': 'intermediate',
        'price_aed': 120,
        'partner_name': 'Dubai Padel Academy',
        'partner_avatar_url': 'ds:dpa',
      });
      expect(r.level, 'intermediate');
      expect(r.levelSent, isTrue);
      expect(r.priceAed, 120);
      expect(r.partnerName, 'Dubai Padel Academy');
      expect(r.partnerAvatarUrl, 'ds:dpa');
    });

    test('an older server without the keys still parses', () {
      final j = {...classRow(), 'status': 'open', 'booked_count': 3}
        ..remove('level')
        ..remove('price_aed')
        ..remove('partner_name');
      final r = MyClassRow.fromJson(j);
      expect(r.level, isNull);
      expect(r.levelSent, isFalse);
      expect(r.priceAed, isNull);
      expect(r.partnerName, isNull);
    });
  });

  group('class notifications (5D)', () {
    final en = lookupAppLocalizations(const Locale('en'));
    final ar = lookupAppLocalizations(const Locale('ar'));

    test('the Partner kinds read as frame 5D', () {
      final joined = _n('class.joined', {
        'title': 'Junior Football Skills',
        'actor': 'Omar K.',
        'booked': 11,
        'capacity': 12,
      });
      expect(NotificationKinds.title(en, joined), 'New booking');
      expect(
        NotificationKinds.body(en, 'class.joined', joined.args),
        'Omar K. booked Junior Football Skills · 11/12',
      );
      expect(NotificationKinds.title(ar, joined), 'حجز جديد');
      expect(
        NotificationKinds.body(en, 'class.full', {
          'title': 'Junior Football Skills',
          'n': 2,
        }),
        'Junior Football Skills is full. 2 on the waitlist.',
      );
      expect(
        NotificationKinds.body(en, 'class.partner_waitlist_moved', {
          'actor': 'Sara M.',
          'moved': 'Adam S.',
        }),
        'Sara M. left · Adam S. moved in from waitlist',
      );
      expect(
        NotificationKinds.body(en, 'class.payments_pending', {'n': 3}),
        'Session ended · 3 players not marked paid',
      );
    });

    test(
      'player kinds use the language args; cancels keep the server line',
      () {
        final booked = _n('class.booked', {
          'title_en': 'Padel Fundamentals',
          'title_ar': 'أساسيات البادل',
        });
        expect(
          NotificationKinds.title(en, booked),
          "You're booked for Padel Fundamentals",
        );
        expect(
          NotificationKinds.title(ar, booked),
          'تم حجزك في أساسيات البادل',
        );
        expect(
          NotificationKinds.body(en, 'class.cancelled', {
            'title': 'x',
            'reason_line': 'Reason: rain',
          }),
          isNull,
        );
      },
    );

    test('a free booking leaves payment out; a paid or older row keeps it', () {
      const free = {'title': 'Padel Fundamentals', 'is_free': 'true'};
      expect(
        NotificationKinds.body(en, 'class.booked', free),
        'See the time and place.',
      );
      expect(
        NotificationKinds.body(ar, 'class.booked', free),
        'شوف الميعاد والمكان.',
      );
      for (final args in <Map<String, dynamic>?>[
        {'title': 'Padel Fundamentals'},
        null,
      ]) {
        expect(
          NotificationKinds.body(en, 'class.booked', args),
          'See the time and place. Payment is arranged with the partner.',
        );
        expect(
          NotificationKinds.body(ar, 'class.booked', args),
          'اطّلع على الموعد والمكان. الدفع يتم مع الشريك مباشرةً.',
        );
      }
    });

    test('KAN-1123: a new time, in the app language, opens the class', () {
      const kind = 'class.rescheduled';
      String a(String k) => k == 'title' ? 'Padel' : '';
      expect(classNotificationTitle(en, kind, a), 'Padel has a new time');
      expect(classNotificationTitle(ar, kind, a), 'ميعاد Padel اتغيّر');
      // The server's line, with the old and new times, is kept.
      expect(NotificationKinds.body(en, kind, {'title': 'Padel'}), isNull);
      expect(NotificationKinds.visualOf(kind).$1, 'clock');
      expect(NotificationKinds.isShown(kind), isTrue);
      expect(
        NotificationKinds.route(kind, {
          'entity_type': 'class',
          'entity_id': 'c1',
        }),
        '/classes/c1',
      );
    });

    test('icons, tones, routes and visibility', () {
      expect(NotificationKinds.visualOf('class.joined').$1, 'user-add');
      expect(NotificationKinds.visualOf('class.full').$1, 'people');
      expect(
        NotificationKinds.visualOf('class.partner_waitlist_moved').$1,
        'repeat',
      );
      expect(NotificationKinds.visualOf('class.payments_pending').$1, 'money');
      expect(NotificationKinds.isShown('class.joined'), isTrue);
      expect(NotificationKinds.isBookingKind('class.booked'), isFalse);
      expect(
        NotificationKinds.route('class.joined', {
          'entity_type': 'class',
          'entity_id': 'c1',
        }),
        '/classes/c1/manage',
      );
      expect(
        NotificationKinds.route('class.course_cancelled', {
          'entity_type': 'course',
          'entity_id': 'co1',
        }),
        '/courses/co1',
      );
      expect(
        NotificationKinds.route('class.reminder', {
          'entity_type': 'class',
          'entity_id': 'c1',
        }),
        '/classes/c1',
      );
    });
  });
}
