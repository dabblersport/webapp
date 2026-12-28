import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dabbler/features/explore/domain/history_record.dart';
import 'package:dabbler/features/location/providers/active_location_provider.dart';

import '../../domain/class_history_filters.dart';
import '../../domain/class_models.dart';
import 'classes_providers.dart';

/// One of the viewer's own coming classes: hosted by them, or booked.
typedef ClassUpcomingItem = ({MyClassRow row, bool hosting});

/// The viewer's own coming classes for the Upcoming row of the Classes page
/// (frame 1A, KAN-1116), soonest first: the booked ones, and for a Partner the
/// hosted ones too. A cancelled class or a place on a waitlist is not one of
/// them: the frame leaves both in the list below.
final classMyUpcomingProvider =
    FutureProvider.autoDispose<List<ClassUpcomingItem>>((ref) async {
      if (ref.watch(classesPersonaPendingProvider)) return const [];
      final partner = ref.watch(isPartnerProvider);
      final bookedRead = ref.watch(
        myClassesProvider(('booked', 'upcoming')).future,
      );
      final hostedRead = partner
          ? ref.watch(myClassesProvider(('hosting', 'upcoming')).future)
          : Future<List<MyClassRow>>.value(const <MyClassRow>[]);
      final read = await Future.wait(<Future<List<MyClassRow>>>[
        hostedRead,
        bookedRead,
      ]);
      final byId = <String, ClassUpcomingItem>{
        for (final r in read[1])
          if (r.status != 'cancelled' && r.myStatus == ClassMyStatus.booked)
            r.classId: (row: r, hosting: false),
        for (final r in read[0])
          if (r.status != 'cancelled') r.classId: (row: r, hosting: true),
      };
      return byId.values.toList()
        ..sort((a, b) => a.row.startAt.compareTo(b.row.startAt));
    });

/// The point distances are measured from, as the listings use it; null when
/// there is none. Watching it never asks for the location permission.
final classesOriginProvider = Provider<({double lat, double lng})?>((ref) {
  final at = ref.watch(activeLocationProvider).valueOrNull;
  return at is ActiveLocationReady
      ? (lat: at.location.lat, lng: at.location.lng)
      : null;
});

/// Rows of one read, `rpc_my_classes`' own maximum.
const int kClassHistoryPage = 100;

/// The viewer's classes, all of them, each with the boxes that count it
/// (KAN-1119): a Partner's hosted ones, a Contributor's booked ones. A place on
/// a waitlist that never came up is not history. Watch it only once the
/// account type is known.
final classHistoryProvider =
    FutureProvider.autoDispose<List<HistoryEvent<MyClassRow>>>((ref) async {
      final partner = ref.watch(isPartnerProvider);
      final repo = ref.read(classesRepositoryProvider);
      final role = partner ? 'hosting' : 'booked';
      Future<List<MyClassRow>> all(String when) => readWholeHistory<MyClassRow>(
        read: (before) async {
          final page = await repo.myClasses(
            role,
            when,
            limit: kClassHistoryPage,
            before: before,
          );
          return page.fold((e) => throw e, (rows) => rows);
        },
        idOf: (r) => r.classId,
        startOf: (r) => r.startAt,
        limit: kClassHistoryPage,
        ascending: when == 'upcoming',
      );
      // One after the other. A class that ends between the reads is in both.
      final rows = <String, MyClassRow>{
        for (final when in const <String>['upcoming', 'past'])
          for (final r in await all(when)) r.classId: r,
      };
      final now = ref.read(classesNowProvider)();
      return <HistoryEvent<MyClassRow>>[
        for (final r in rows.values)
          if (partner || r.myStatus == ClassMyStatus.booked)
            HistoryEvent<MyClassRow>(
              id: r.classId,
              at: r.startAt,
              sportId: r.sport.id,
              item: r,
              filters: classHistoryFilters(r, now: now, partner: partner),
            ),
      ];
    });
