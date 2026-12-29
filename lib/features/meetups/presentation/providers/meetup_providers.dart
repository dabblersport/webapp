import 'dart:async';

import 'package:dabbler_design_system/dabbler_design_system.dart'
    show DabblerMotion;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dabbler/core/cache/cache_providers.dart';
import 'package:dabbler/core/data/supabase_client.dart';
import 'package:dabbler/core/services/connectivity_service.dart';
import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/core/fp/result.dart';

import '../../data/datasources/meetup_datasource.dart';
import '../../data/datasources/supabase_meetup_datasource.dart';
import '../../data/repositories/meetup_repository_impl.dart';
import '../../domain/models/meetup_enums.dart';
import '../../domain/models/meetup_inputs.dart';
import '../../domain/models/meetup_models.dart';
import '../../domain/repositories/meetup_repository.dart';

// infra -> repo ---------------------------------------------------------------

final meetupDataSourceProvider = Provider<MeetupDataSource>(
  (ref) => SupabaseMeetupDataSource(ref.watch(supabaseClientProvider)),
);

final meetupRepositoryProvider = Provider<MeetupRepository>(
  (ref) => MeetupRepositoryImpl(ref.watch(meetupDataSourceProvider)),
);

/// Unwraps a Result for AsyncValue consumers; the Failure becomes the error.
Future<T> _unwrap<T>(Future<Result<T, Failure>> f) async {
  final r = await f;
  return r.fold((e) => throw e, (v) => v);
}

// refresh on resume / reconnect (KAN-753) ---------------------------------------

/// How long a burst of resume and reconnect signals is collapsed into one
/// refresh: the design system's debounce before a fetch.
const Duration kMeetupRefreshDebounce = DabblerMotion.debounceSuggestion;

final meetupRefreshDebounceProvider = Provider<Duration>(
  (ref) => kMeetupRefreshDebounce,
);

/// Fires each time the app returns to the foreground. Empty when no binding
/// exists (a unit test); tests override it.
final meetupResumeSignalProvider = Provider<Stream<void>>((ref) {
  final resumed = StreamController<void>.broadcast();
  try {
    final listener = AppLifecycleListener(onResume: () => resumed.add(null));
    ref.onDispose(listener.dispose);
  } catch (_) {
    // No WidgetsBinding: nothing ever resumes.
  }
  ref.onDispose(resumed.close);
  return resumed.stream;
});

/// Refetches the meetup reads that are on screen (lists, nearby, details) when
/// the app resumes or the connection returns. Signals inside the debounce
/// window become one refresh, and a refresh is skipped while offline (the
/// reconnect covers it). It belongs to one account: an account switch disposes
/// it, so a refresh scheduled for the old account never runs. Reads only: it
/// never writes.
class MeetupRefresher {
  MeetupRefresher(this._ref, this.accountId, {required Duration debounce})
    : _debounce = debounce;

  final Ref _ref;
  final Duration _debounce;

  /// The account this refresher was built for.
  final String? accountId;

  Timer? _timer;
  bool _disposed = false;

  void schedule() {
    if (_disposed) return;
    if (_ref.read(connectivityProvider) == ConnectionStatus.offline) return;
    _timer?.cancel();
    _timer = Timer(_debounce, _refresh);
  }

  void _refresh() {
    if (_disposed || _ref.read(cacheAccountIdProvider) != accountId) return;
    // invalidate() only refetches the instances someone is watching, once each.
    _ref.invalidate(meetupListProvider);
    _ref.invalidate(myUpcomingMeetupsProvider);
    _ref.invalidate(nearbyMeetupsProvider);
    _ref.invalidate(meetupCardProvider);
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
  }
}

/// Alive while any meetup read is on screen (they watch it). Rebuilt on an
/// account switch, which also rebuilds those reads for the new account and
/// discards whatever the old account still had in flight.
final meetupRefreshProvider = Provider.autoDispose<MeetupRefresher>((ref) {
  final refresher = MeetupRefresher(
    ref,
    ref.watch(cacheAccountIdProvider),
    debounce: ref.watch(meetupRefreshDebounceProvider),
  );
  final resumed = ref
      .watch(meetupResumeSignalProvider)
      .listen((_) => refresher.schedule());
  final reconnected = ref
      .watch(connectivityProvider.notifier)
      .reconnects
      .listen((_) => refresher.schedule());
  ref.onDispose(() {
    resumed.cancel();
    reconnected.cancel();
    refresher.dispose();
  });
  return refresher;
});

// reads ------------------------------------------------------------------------

/// One page of the meetups list (KAN-932).
const int meetupListPageSize = 20;

/// How many pages of the list, per sport id, are loaded; "Load more" adds one.
/// Back to one page when nothing watches the list.
final meetupListPagesProvider = StateProvider.autoDispose.family<int, String?>(
  (ref, sportId) => 1,
);

/// Whether [items] filled every loaded page, so another may exist.
bool meetupListHasMore(List<MeetupListItem> items, int pages) =>
    items.length >= meetupListPageSize * pages;

/// Upcoming public meetups from v_meetup_list (from now, soonest first),
/// optionally per sport id, [meetupListPagesProvider] pages long.
final meetupListProvider = FutureProvider.autoDispose
    .family<List<MeetupListItem>, String?>((ref, sportId) {
      ref.watch(meetupRefreshProvider);
      final repo = ref.watch(meetupRepositoryProvider);
      final pages = ref.watch(meetupListPagesProvider(sportId));
      // KAN-605: stale-while-revalidate, kept on the device per account.
      return swrFetch<List<MeetupListItem>>(
        ref,
        key: pages == 1
            ? 'meetups.list.$sportId'
            : 'meetups.list.$sportId.p$pages',
        fetch: () => _unwrap(
          repo.fetchMeetups(
            sportId: sportId,
            limit: meetupListPageSize * pages,
          ),
        ),
        encode: (items) => [for (final i in items) i.toJson()],
        decode: (json) => [
          for (final j in (json as List))
            MeetupListItem.fromJson(Map<String, dynamic>.from(j as Map)),
        ],
      );
    });

/// The coming meetups the viewer hosts or is going to, soonest first,
/// optionally per sport id (Play's Upcoming row, KAN-1117).
final myUpcomingMeetupsProvider = FutureProvider.autoDispose
    .family<List<MeetupListItem>, String?>((ref, sportId) {
      ref.watch(meetupRefreshProvider);
      final repo = ref.watch(meetupRepositoryProvider);
      return swrFetch<List<MeetupListItem>>(
        ref,
        key: 'meetups.mine.$sportId',
        fetch: () => _unwrap(repo.fetchMyUpcomingMeetups(sportId: sportId)),
        encode: (items) => [for (final i in items) i.toJson()],
        decode: (json) => [
          for (final j in (json as List))
            MeetupListItem.fromJson(Map<String, dynamic>.from(j as Map)),
        ],
      );
    });

class NearbyMeetupsQuery {
  const NearbyMeetupsQuery(this.lat, this.lng, [this.radiusMeters = 10000]);
  final double lat;
  final double lng;
  final double radiusMeters;

  @override
  bool operator ==(Object other) =>
      other is NearbyMeetupsQuery &&
      other.lat == lat &&
      other.lng == lng &&
      other.radiusMeters == radiusMeters;

  @override
  int get hashCode => Object.hash(lat, lng, radiusMeters);
}

final nearbyMeetupsProvider = FutureProvider.autoDispose
    .family<List<NearbyMeetup>, NearbyMeetupsQuery>((ref, q) {
      ref.watch(meetupRefreshProvider);
      final repo = ref.watch(meetupRepositoryProvider);
      return swrFetch<List<NearbyMeetup>>(
        ref,
        key:
            'meetups.nearby.${q.lat.toStringAsFixed(3)}'
            '.${q.lng.toStringAsFixed(3)}.${q.radiusMeters}',
        fetch: () => _unwrap(
          repo.nearbyMeetups(
            lat: q.lat,
            lng: q.lng,
            radiusMeters: q.radiusMeters,
          ),
        ),
        encode: (items) => [for (final i in items) i.toJson()],
        decode: (json) => [
          for (final j in (json as List))
            NearbyMeetup.fromJson(Map<String, dynamic>.from(j as Map)),
        ],
      );
    });

final meetupCardProvider = FutureProvider.autoDispose
    .family<MeetupCard, String>((ref, id) {
      ref.watch(meetupRefreshProvider);
      final repo = ref.watch(meetupRepositoryProvider);
      // KAN-605: a meetup the viewer opened is kept for offline reading.
      return swrFetch<MeetupCard>(
        ref,
        key: 'meetups.card.$id',
        fetch: () => _unwrap(repo.meetupCard(id)),
        encode: (card) => card.toJson(),
        decode: (json) =>
            MeetupCard.fromJson(Map<String, dynamic>.from(json as Map)),
      );
    });

final meetupAttendeesProvider = FutureProvider.autoDispose
    .family<List<MeetupAttendee>, String>(
      (ref, id) => _unwrap(ref.watch(meetupRepositoryProvider).attendees(id)),
    );

/// The caller's RSVP eligibility / CTA for a meetup.
final meetupRsvpEligibilityProvider = FutureProvider.autoDispose
    .family<RsvpEligibility, String>(
      (ref, id) => _unwrap(ref.watch(meetupRepositoryProvider).canRsvp(id)),
    );

/// can_create_meetup(p_actor): argument is the actor's (organiser) profile id.
final canCreateMeetupProvider = FutureProvider.autoDispose.family<bool, String>(
  (ref, actorProfileId) =>
      _unwrap(ref.watch(meetupRepositoryProvider).canCreate(actorProfileId)),
);

/// Composer sports, read from the DB (sports.can_solo = true); never hardcoded.
final meetupSportsProvider = FutureProvider.autoDispose<List<MeetupSport>>(
  (ref) => _unwrap(ref.watch(meetupRepositoryProvider).soloSports()),
);

final meetupSportVariantsProvider = FutureProvider.autoDispose
    .family<List<MeetupSportVariant>, String>(
      (ref, sportId) =>
          _unwrap(ref.watch(meetupRepositoryProvider).sportVariants(sportId)),
    );

// mutations --------------------------------------------------------------------

/// Mutations return the raw Result (never throw) and invalidate affected reads.
class MeetupActionsController {
  MeetupActionsController(this._ref);
  final Ref _ref;

  MeetupRepository get _repo => _ref.read(meetupRepositoryProvider);

  void _refresh([String? meetupId]) {
    _ref.invalidate(meetupListProvider);
    _ref.invalidate(myUpcomingMeetupsProvider);
    _ref.invalidate(nearbyMeetupsProvider);
    if (meetupId != null) {
      _ref.invalidate(meetupCardProvider(meetupId));
      _ref.invalidate(meetupAttendeesProvider(meetupId));
      _ref.invalidate(meetupRsvpEligibilityProvider(meetupId));
    }
  }

  Future<Result<String, Failure>> create(CreateMeetupInput input) async {
    final r = await _repo.create(input);
    if (r.isSuccess) _refresh();
    return r;
  }

  Future<Result<RsvpStatus, Failure>> rsvp(
    String meetupId,
    RsvpAction action, {
    String? profileId,
  }) async {
    final r = await _repo.rsvp(meetupId, action, profileId: profileId);
    if (r.isSuccess) _refresh(meetupId);
    return r;
  }

  Future<Result<void, Failure>> cancel(String meetupId) async {
    final r = await _repo.cancel(meetupId);
    if (r.isSuccess) _refresh(meetupId);
    return r;
  }

  Future<Result<MeetupCard, Failure>> update(UpdateMeetupInput input) async {
    final r = await _repo.update(input);
    if (r.isSuccess) _refresh(input.meetupId);
    return r;
  }

  Future<Result<RsvpStatus, Failure>> decideRequest(
    String meetupId,
    String userId,
    MeetupDecision decision,
  ) async {
    final r = await _repo.decideRequest(meetupId, userId, decision);
    if (r.isSuccess) _refresh(meetupId);
    return r;
  }

  Future<Result<RsvpStatus, Failure>> removeAttendee(
    String meetupId,
    String userId, {
    String banScope = 'none',
    String? reason,
  }) async {
    final r = await _repo.removeAttendee(
      meetupId,
      userId,
      banScope: banScope,
      reason: reason,
    );
    if (r.isSuccess) _refresh(meetupId);
    return r;
  }
}

final meetupActionsProvider = Provider<MeetupActionsController>(
  MeetupActionsController.new,
);
