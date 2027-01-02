import 'package:dabbler/core/utils/sport_short_names.dart';
import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/core/fp/result.dart';

import '../domain/class_draft.dart';
import '../domain/class_draft_edit.dart';
import '../domain/class_models.dart';
import '../domain/class_venue_space.dart';
import 'class_failures.dart';
import 'classes_datasource.dart';

/// The classes repository: every call returns a [Result], never throws.
class ClassesRepository {
  ClassesRepository(this._ds);
  final ClassesDataSource _ds;

  Future<Result<T, Failure>> _g<T>(Future<T> Function() body) =>
      Result.guard(body, (e) => ClassFailures.from(e));

  Future<Result<String?, Failure>> hostAvatar(String profileId) =>
      _g(() => _ds.hostAvatar(profileId));

  Future<Result<List<ClassSport>, Failure>> sports() => _g(() async {
    final rows = await _ds.sports();
    SportShortNames.instance.learn(rows);
    return [for (final r in rows) ClassSport.fromRow(r)];
  });

  /// The venue spaces of a sport, for the creation flow's venue list.
  Future<Result<List<ClassVenueSpace>, Failure>> venueSpaces(String sportId) =>
      _g(
        () async => [
          for (final r in await _ds.venueSpaces(sportId))
            ClassVenueSpace.fromRow(r),
        ],
      );

  Future<Result<List<ClassListing>, Failure>> list({
    List<String>? sportIds,
    required DateTime from,
    DateTime? to,
  }) => _g(
    () async => [
      for (final r in await _ds.list(sportIds: sportIds, from: from, to: to))
        ClassListing.fromJson(r),
    ],
  );

  Future<Result<ClassDetail, Failure>> getClass(String id) =>
      _g(() async => ClassDetail.fromJson(await _ds.getClass(id)));

  Future<Result<CourseDetail, Failure>> getCourse(String id) =>
      _g(() async => CourseDetail.fromJson(await _ds.getCourse(id)));

  /// Creates the draft's class or course; the id of the new row.
  Future<Result<String, Failure>> create(
    ClassDraft d,
    String profileId,
    String requestId,
  ) => _g(
    () => d.isCourse
        ? _ds.create(
            SupabaseConfig.rpcCreateCourseFn,
            d.courseParams(profileId, requestId),
          )
        : _ds.create(
            SupabaseConfig.rpcCreateClassFn,
            d.classParams(profileId, requestId),
          ),
  );

  /// Saves an edit through `rpc_update_class` / `rpc_update_course`.
  Future<Result<void, Failure>> update(ClassEdit e) => _g(
    () => _ds.call(
      e.isCourse
          ? SupabaseConfig.rpcUpdateCourseFn
          : SupabaseConfig.rpcUpdateClassFn,
      e.params(),
    ),
  );

  Future<Result<ClassBookOutcome, Failure>> bookClass(
    String classId,
    String profileId,
  ) => _g(
    () async => ClassBookOutcome.fromJson(
      await _ds.call(SupabaseConfig.rpcBookClassFn, {
        'p_class_id': classId,
        'p_profile_id': profileId,
      }),
    ),
  );

  Future<Result<ClassBookOutcome, Failure>> bookCourse(
    String courseId,
    String profileId,
  ) => _g(
    () async => ClassBookOutcome.fromJson(
      await _ds.call(SupabaseConfig.rpcBookCourseFn, {
        'p_course_id': courseId,
        'p_profile_id': profileId,
      }),
    ),
  );

  Future<Result<void, Failure>> leaveClass(String classId, String profileId) =>
      _g(
        () => _ds.call(SupabaseConfig.rpcLeaveClassFn, {
          'p_class_id': classId,
          'p_profile_id': profileId,
        }),
      );

  Future<Result<void, Failure>> leaveCourse(
    String courseId,
    String profileId,
  ) => _g(
    () => _ds.call(SupabaseConfig.rpcLeaveCourseFn, {
      'p_course_id': courseId,
      'p_profile_id': profileId,
    }),
  );

  Future<Result<void, Failure>> cancelClass(String classId, String? reason) =>
      _g(
        () => _ds.call(SupabaseConfig.rpcCancelClassFn, {
          'p_class_id': classId,
          'p_reason': reason,
        }),
      );

  Future<Result<void, Failure>> cancelCourse(String courseId, String? reason) =>
      _g(
        () => _ds.call(SupabaseConfig.rpcCancelCourseFn, {
          'p_course_id': courseId,
          'p_reason': reason,
        }),
      );

  Future<Result<ClassRoster, Failure>> roster(String classId) => _g(
    () async => ClassRoster.fromJson(
      await _ds.call(SupabaseConfig.rpcClassRosterFn, {'p_class_id': classId}),
    ),
  );

  Future<Result<void, Failure>> markPaid(String bookingId, bool paid) => _g(
    () => _ds.call(SupabaseConfig.rpcClassMarkPaidFn, {
      'p_booking_id': bookingId,
      'p_paid': paid,
    }),
  );

  Future<Result<void, Failure>> promote(String classId, String profileId) => _g(
    () => _ds.call(SupabaseConfig.rpcClassPromoteWaitlistFn, {
      'p_class_id': classId,
      'p_profile_id': profileId,
    }),
  );

  /// Saves or unsaves a class; answers whether it is now saved.
  Future<Result<bool, Failure>> toggleFavourite(String classId) => _g(
    () async =>
        (await _ds.call(SupabaseConfig.rpcToggleClassFavouriteFn, {
          'p_class_id': classId,
        }))['is_favourite'] ==
        true,
  );

  Future<Result<List<MyClassRow>, Failure>> myClasses(
    String role,
    String when, {
    int limit = 50,
    DateTime? before,
  }) => _g(
    () async => [
      for (final r in await _ds.myClasses(
        role,
        when,
        limit: limit,
        before: before,
      ))
        MyClassRow.fromJson(r),
    ],
  );
}
