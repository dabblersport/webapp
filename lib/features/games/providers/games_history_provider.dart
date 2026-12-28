import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dabbler/core/errors/request_timeout.dart';
import 'package:dabbler/features/attendance/data/attendance_repository.dart';
import 'package:dabbler/features/auth_onboarding/presentation/providers/auth_profile_providers.dart'
    show currentUserIdProvider;
import 'package:dabbler/features/classes/presentation/providers/classes_providers.dart'
    show isPartnerProvider;
import 'package:dabbler/features/explore/domain/history_record.dart';
import 'package:dabbler/features/games/data/models/nearby_game_model.dart';
import 'package:dabbler/features/games/domain/game_history_filters.dart';
import 'package:dabbler/features/games/presentation/providers/nearby_games_provider.dart';
import 'package:dabbler/features/location/providers/active_location_provider.dart';
import 'package:dabbler/features/showup_rate/providers/showup_rate_providers.dart';

/// Rows of one read, under the API's own cap of 1000.
const int kGamesHistoryPage = 500;

/// Attendance answers asked for at once.
const int _attendanceBatch = 4;

/// What Games history calls now; tests override it.
final gamesHistoryNowProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

/// The viewer's games, all of them, each with the boxes that count it
/// (KAN-1119): the ones they organised or took a place in; for a Partner the
/// ones they organised. Watch it only once the account type is known.
final gamesHistoryProvider =
    FutureProvider.autoDispose<List<HistoryEvent<NearbyGameModel>>>((
      ref,
    ) async {
      final partner = ref.watch(isPartnerProvider);
      // Distances are measured from the active location when there is one; the
      // read never waits for it or asks for the permission.
      final at = ref.read(activeLocationProvider).valueOrNull;
      final from = at is ActiveLocationReady ? at.location : null;
      final repo = ref.read(nearbyGamesRepositoryProvider);
      final games = await readWholeHistory<NearbyGameModel>(
        read: (before) async {
          final page = await repo.getMyRecord(
            organisedOnly: partner,
            limit: kGamesHistoryPage,
            before: before,
            originLat: from?.lat,
            originLng: from?.lng,
          );
          return page.fold((e) => throw e, (games) => games);
        },
        idOf: (g) => g.id,
        startOf: _startOf,
        limit: kGamesHistoryPage,
      );
      final now = ref.read(gamesHistoryNowProvider)();
      final missed = partner
          ? const <String>{}
          : await _missed(ref, <String>[
              for (final g in games)
                if (gameHistoryFilters(g, now: now, partner: false).containsAll(
                  const <HistoryFilter>{
                    HistoryFilter.played,
                    HistoryFilter.completed,
                  },
                ))
                  g.id,
            ]);
      return <HistoryEvent<NearbyGameModel>>[
        for (final g in games)
          HistoryEvent<NearbyGameModel>(
            id: g.id,
            at: _startOf(g),
            sportId: g.sportId,
            item: g,
            filters: gameHistoryFilters(
              g,
              now: now,
              partner: partner,
              missed: missed.contains(g.id),
            ),
          ),
      ];
    });

/// A game's row always has a start; the model allows for none.
DateTime _startOf(NearbyGameModel g) =>
    g.scheduledAt ?? g.endAt ?? DateTime.fromMillisecondsSinceEpoch(0);

/// Which of the ended [games] the viewer took a place in are confirmed
/// no-shows. No list carries that, so each is asked, and only when the
/// viewer's show-up rate counts a no-show at all. A read that fails leaves its
/// game as played.
Future<Set<String>> _missed(Ref ref, List<String> games) async {
  final user = ref.read(currentUserIdProvider);
  if (user == null || games.isEmpty) return const <String>{};
  final rates = ref.read(showUpRateRepositoryProvider);
  final attendance = ref.read(attendanceRepositoryProvider);
  final rate = await guardWithTimeout(
    () async => (await rates.rateFor(user)).fold((e) => throw e, (r) => r),
  );
  if (rate.fold((_) => 0, (r) => r.noShows) == 0) return const <String>{};
  final missed = <String>{};
  for (var i = 0; i < games.length; i += _attendanceBatch) {
    final batch = games.skip(i).take(_attendanceBatch).toList();
    final answers = await Future.wait(batch.map(attendance.my));
    for (final (j, a) in answers.indexed) {
      if (a.fold((_) => false, (m) => m.noShowConfirmed)) missed.add(batch[j]);
    }
  }
  return missed;
}
