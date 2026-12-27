import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dabbler/features/explore/providers/history_list.dart';
import 'package:dabbler/features/location/providers/active_location_provider.dart';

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

/// The past classes of one tab, `hosting` or `booked`, newest first (frames
/// 6A-6C). `booked` is the classes the viewer attended, so a waitlist place
/// that never came up and a class that was cancelled are left out of it.
class ClassHistoryNotifier extends HistoryNotifier<MyClassRow, String> {
  static const int pageSize = 30;

  @override
  String idOf(MyClassRow item) => item.classId;

  @override
  Future<HistoryChunk<MyClassRow>> fetch(String arg, DateTime? before) async {
    final read = await ref
        .read(classesRepositoryProvider)
        .myClasses(arg, 'past', limit: pageSize, before: before);
    final rows = read.fold((e) => throw e, (rows) => rows);
    return (
      items: <MyClassRow>[
        for (final r in rows)
          if (arg == 'hosting' ||
              (r.myStatus == ClassMyStatus.booked && r.status != 'cancelled'))
            r,
      ],
      next: historyCursor(
        <DateTime>[for (final r in rows) r.startAt],
        pageSize,
        before,
      ),
    );
  }
}

final classHistoryProvider = AsyncNotifierProvider.autoDispose
    .family<ClassHistoryNotifier, HistoryList<MyClassRow>, String>(
      ClassHistoryNotifier.new,
    );
