import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dabbler/core/data/supabase_client.dart';
import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/core/fp/result.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/profile/utils/persona_label.dart';
import 'package:dabbler/features/sports/presentation/providers/my_sports_provider.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../../data/class_cancel_seen.dart';
import '../../data/classes_datasource.dart';
import '../../data/classes_repository.dart';
import '../../domain/class_models.dart';
import '../../domain/class_venue_space.dart';
import '../../domain/class_zone.dart';

// infra -> repo ---------------------------------------------------------------

final classesDataSourceProvider = Provider<ClassesDataSource>(
  (ref) => SupabaseClassesDataSource(ref.watch(supabaseClientProvider)),
);

final classesRepositoryProvider = Provider<ClassesRepository>(
  (ref) => ClassesRepository(ref.watch(classesDataSourceProvider)),
);

Future<T> _unwrap<T>(Future<Result<T, Failure>> f) async {
  final r = await f;
  return r.fold((e) => throw e, (v) => v);
}

/// The clock the screens read, as the class zone's wall clock; tests
/// override it.
final classesNowProvider = Provider<DateTime Function()>(
  (ref) => ClassZone.current.now,
);

/// The signed-in profile that books and hosts.
final classesProfileIdProvider = Provider<String?>(
  (ref) => ref.watch(profileControllerProvider).profile?.id,
);

/// The signed-in profile's id, resolved even on a cold load of a deep link
/// (KAN-1093 D1): the loaded profile when there is one, otherwise the shared
/// active-profile lookup. Tests override it.
final classesProfileIdResolverProvider = FutureProvider<String?>((ref) async {
  final loaded = ref.watch(classesProfileIdProvider);
  if (loaded != null) return loaded;
  return ref.watch(myProfileIdProvider.future);
});

/// The signed-in partner's display name: the coach line of the create
/// review card (frame 4E).
final classesHostNameProvider = Provider<String?>((ref) {
  final name = ref.watch(profileControllerProvider).profile?.displayName;
  return name == null || name.trim().isEmpty ? null : name.trim();
});

/// True when the active persona is Partner: Create class is offered.
final isPartnerProvider = Provider<bool>(
  (ref) => isPartnerPersona(ref.watch(activePersonaProvider)?.name),
);

/// True while the persona is still unknown because the profile has not
/// loaded yet: a cold load of a deep link opens before anything else has
/// loaded it. Watching starts that load. Tests override it.
final classesPersonaPendingProvider = Provider<bool>((ref) {
  if (ref.watch(activePersonaProvider) != null) return false;
  return ref.watch(initializeProfileDataProvider).isLoading;
});

/// Which cancelled classes already showed their 7E sheet; tests override it.
final classCancelSeenProvider = Provider<ClassCancelSeen>(
  (ref) => ClassCancelSeen(SharedPreferences.getInstance),
);

// list -------------------------------------------------------------------------

/// List or calendar.
enum ClassesView { list, calendar }

final classesViewProvider = StateProvider<ClassesView>(
  (ref) => ClassesView.list,
);

/// The selected sport chips; empty means every sport.
final classesSportFilterProvider = StateProvider<Set<String>>(
  (ref) => <String>{},
);

/// The month the calendar shows (its first day).
final classesMonthProvider = StateProvider<DateTime>((ref) {
  final now = ref.watch(classesNowProvider)();
  return DateTime(now.year, now.month);
});

/// The day picked in the calendar, or null.
final classesCalendarDayProvider = StateProvider<DateTime?>((ref) => null);

final classSportsProvider = FutureProvider.autoDispose<List<ClassSport>>(
  (ref) => _unwrap(ref.watch(classesRepositoryProvider).sports()),
);

/// KAN-1093: the Classes tabs and filter, narrowed to the viewer's own sports
/// (every class sport when signed out, without sports, or when none of the
/// viewer's sports has classes). The creation flow keeps [classSportsProvider].
final classTabSportsProvider =
    Provider.autoDispose<AsyncValue<List<ClassSport>>>((ref) {
      final mine = ref.watch(mySportsNowProvider);
      return ref
          .watch(classSportsProvider)
          .whenData(
            (all) => mine.scope(all, SportSection.classes, (s) => s.id),
          );
    });

/// KAN-1093: the sport ids the listing is narrowed to while the sport filter
/// is empty; null for no narrowing (the same fallback as the tabs).
final classScopeIdsProvider = Provider.autoDispose<Set<String>?>((ref) {
  final ids = ref.watch(mySportsNowProvider).idsFor(SportSection.classes);
  if (ids == null) return null;
  final all = ref.watch(classSportsProvider).valueOrNull;
  if (all != null && !all.any((s) => ids.contains(s.id))) return null;
  return ids;
});

/// The venue spaces of a sport for the creation flow's venue list.
final classVenueSpacesProvider = FutureProvider.autoDispose
    .family<List<ClassVenueSpace>, String>(
      (ref, sportId) =>
          _unwrap(ref.watch(classesRepositoryProvider).venueSpaces(sportId)),
    );

/// Every upcoming class of the viewer's sports, whatever the filters, the
/// view and the month say: the list with no sport picked, and how an empty
/// page knows whether the sport has classes at all (KAN-1103).
final classUpcomingProvider = FutureProvider.autoDispose<List<ClassListing>>(
  (ref) => _upcomingClasses(
    ref.watch(classesRepositoryProvider),
    // KAN-1093: all of the viewer's sports.
    ref.watch(classScopeIdsProvider) ?? const <String>{},
    ref.watch(classesNowProvider)(),
  ),
);

/// Upcoming classes for the list (from now) or the calendar month.
final classListProvider = FutureProvider.autoDispose<List<ClassListing>>((
  ref,
) async {
  final view = ref.watch(classesViewProvider);
  final picked = ref.watch(classesSportFilterProvider);
  if (view == ClassesView.list && picked.isEmpty) {
    return ref.watch(classUpcomingProvider.future);
  }
  // KAN-1093: an empty filter means all of the viewer's sports.
  final sports = picked.isNotEmpty
      ? picked
      : (ref.watch(classScopeIdsProvider) ?? const <String>{});
  final now = ref.watch(classesNowProvider)();
  final repo = ref.watch(classesRepositoryProvider);
  if (view == ClassesView.calendar) {
    final m = ref.watch(classesMonthProvider);
    final start = m.isBefore(now) ? now : m;
    return _unwrap(
      repo.list(
        sportIds: sports.toList(),
        from: start,
        to: DateTime(m.year, m.month + 1),
      ),
    );
  }
  return _upcomingClasses(repo, sports, now);
});

Future<List<ClassListing>> _upcomingClasses(
  ClassesRepository repo,
  Set<String> sports,
  DateTime now,
) async {
  final open = await _unwrap(repo.list(sportIds: sports.toList(), from: now));
  // KAN-1093 D4: `rpc_list_classes` leaves out cancelled classes, but one
  // the viewer booked stays in 1A, faded and tagged "Cancelled". Its
  // bookings stay active after a cancel, so `rpc_my_classes` still has it.
  final cancelled = await _cancelledBooked(repo, sports, now);
  if (cancelled.isEmpty) return open;
  final seen = {for (final c in open) c.classId};
  return <ClassListing>[
    ...open,
    for (final c in cancelled)
      if (!seen.contains(c.classId)) c,
  ]..sort((a, b) => a.startAt.compareTo(b.startAt));
}

/// The viewer's booked, upcoming classes that were cancelled, drawn from
/// each class's own detail (level, price, host) when it reads. A failure
/// leaves the list as the list RPC sent it.
Future<List<ClassListing>> _cancelledBooked(
  ClassesRepository repo,
  Set<String> sports,
  DateTime now,
) async {
  final mine = await repo.myClasses('booked', 'upcoming');
  final rows = mine.fold(
    (_) => const <MyClassRow>[],
    (rows) => <MyClassRow>[
      for (final r in rows)
        if (r.status == 'cancelled' &&
            !r.startAt.isBefore(now) &&
            (sports.isEmpty || sports.contains(r.sport.id)))
          r,
    ],
  );
  return <ClassListing>[
    for (final r in rows)
      (await repo.getClass(r.classId)).fold(
        (_) => ClassListing.fromMyRow(r),
        (d) => ClassListing.fromDetail(d, sessionCount: r.sessionCount),
      ),
  ];
}

// detail -----------------------------------------------------------------------

/// A host's `avatar_url` by profile id, so a card shows the same portrait
/// as the class page (KAN-1093 D5). Kept for the session: one read a host.
final classHostAvatarProvider = FutureProvider.family<String?, String>(
  (ref, profileId) =>
      _unwrap(ref.watch(classesRepositoryProvider).hostAvatar(profileId)),
);

final classDetailProvider = FutureProvider.autoDispose
    .family<ClassDetail, String>(
      (ref, id) => _unwrap(ref.watch(classesRepositoryProvider).getClass(id)),
    );

final courseDetailProvider = FutureProvider.autoDispose
    .family<CourseDetail, String>(
      (ref, id) => _unwrap(ref.watch(classesRepositoryProvider).getCourse(id)),
    );

final classRosterProvider = FutureProvider.autoDispose
    .family<ClassRoster, String>(
      (ref, id) => _unwrap(ref.watch(classesRepositoryProvider).roster(id)),
    );

/// `(role, when)`: `hosting|booked`, `upcoming|past`.
final myClassesProvider = FutureProvider.autoDispose
    .family<List<MyClassRow>, (String, String)>(
      (ref, k) =>
          _unwrap(ref.watch(classesRepositoryProvider).myClasses(k.$1, k.$2)),
    );

// mutations --------------------------------------------------------------------

/// Mutations return the raw Result and refresh what they touch.
class ClassActions {
  ClassActions(this._ref);
  final Ref _ref;

  ClassesRepository get _repo => _ref.read(classesRepositoryProvider);

  static const Failure _noProfile = Failure(
    category: FailureCode.unauthenticated,
    code: 'not_authenticated',
    message: 'not_authenticated',
  );

  void _refresh({String? classId, String? courseId}) {
    _ref.invalidate(classUpcomingProvider);
    _ref.invalidate(classListProvider);
    _ref.invalidate(myClassesProvider);
    if (classId != null) {
      _ref.invalidate(classDetailProvider(classId));
      _ref.invalidate(classRosterProvider(classId));
    }
    if (courseId != null) _ref.invalidate(courseDetailProvider(courseId));
  }

  /// The acting profile id; awaits the lookup when the profile has not
  /// loaded yet (a cold deep link), so no action reads as signed out.
  Future<String?> resolveProfileId() async {
    final loaded = _ref.read(classesProfileIdProvider);
    if (loaded != null) return loaded;
    try {
      return await _ref.read(classesProfileIdResolverProvider.future);
    } catch (_) {
      return null;
    }
  }

  Future<Result<T, Failure>> _withProfile<T>(
    Future<Result<T, Failure>> Function(String profileId) body, {
    String? classId,
    String? courseId,
  }) async {
    final pid = await resolveProfileId();
    if (pid == null) return const Err(_noProfile);
    final r = await body(pid);
    _refresh(classId: classId, courseId: courseId);
    return r;
  }

  Future<Result<ClassBookOutcome, Failure>> bookClass(
    String classId, {
    String? courseId,
  }) => _withProfile(
    (p) => _repo.bookClass(classId, p),
    classId: classId,
    courseId: courseId,
  );

  Future<Result<ClassBookOutcome, Failure>> bookCourse(String courseId) =>
      _withProfile((p) => _repo.bookCourse(courseId, p), courseId: courseId);

  Future<Result<void, Failure>> leaveClass(
    String classId, {
    String? courseId,
  }) => _withProfile(
    (p) => _repo.leaveClass(classId, p),
    classId: classId,
    courseId: courseId,
  );

  Future<Result<void, Failure>> leaveCourse(String courseId) =>
      _withProfile((p) => _repo.leaveCourse(courseId, p), courseId: courseId);

  Future<Result<void, Failure>> cancelClass(
    String classId,
    String? reason, {
    String? courseId,
  }) async {
    final r = await _repo.cancelClass(classId, reason);
    _refresh(classId: classId, courseId: courseId);
    return r;
  }

  Future<Result<void, Failure>> cancelCourse(
    String courseId,
    String? reason,
  ) async {
    final r = await _repo.cancelCourse(courseId, reason);
    _refresh(courseId: courseId);
    return r;
  }

  Future<Result<void, Failure>> markPaid(
    String classId,
    String bookingId,
    bool paid,
  ) async {
    final r = await _repo.markPaid(bookingId, paid);
    _ref.invalidate(classRosterProvider(classId));
    return r;
  }

  /// The heart of §2A: saves or unsaves the class.
  Future<Result<bool, Failure>> toggleFavourite(String classId) async {
    final r = await _repo.toggleFavourite(classId);
    _ref.invalidate(classDetailProvider(classId));
    return r;
  }

  Future<Result<void, Failure>> promote(
    String classId,
    String profileId,
  ) async {
    final r = await _repo.promote(classId, profileId);
    _refresh(classId: classId);
    return r;
  }
}

final classActionsProvider = Provider<ClassActions>((ref) => ClassActions(ref));

/// Refreshes the lists after a class or course is created, and its detail
/// too after an edit ([id]).
void classesRefreshAfterSave(
  WidgetRef ref, {
  String? id,
  bool isCourse = false,
}) {
  if (id != null && isCourse) ref.invalidate(courseDetailProvider(id));
  if (id != null && !isCourse) {
    ref
      ..invalidate(classDetailProvider(id))
      ..invalidate(classRosterProvider(id));
  }
  ref
    ..invalidate(classUpcomingProvider)
    ..invalidate(classListProvider)
    ..invalidate(myClassesProvider);
}
