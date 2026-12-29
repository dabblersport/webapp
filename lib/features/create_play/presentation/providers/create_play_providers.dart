// KAN-1091: one "Create game or meetup" entry. Step 0 picks the sport, and
// the sport decides the flow: a can-solo sport opens Create meet-up, any other
// opens Create game, as Play already splits them (`sports.can_solo`, read in
// `MySports`).

import 'dart:async';

import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_create_entry.dart';
import 'package:dabbler/features/sports/presentation/providers/my_sports_provider.dart';
import 'package:dabbler/features/social/providers/post_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The flow a sport opens after Step 0.
enum CreatePlayFlow { game, meetup }

/// [sport]'s flow: meetup for a can-solo sport (while meetups are on), game
/// for anything else.
CreatePlayFlow createPlayFlowFor(Sport sport, {required bool meetupsEnabled}) =>
    sport.canSolo && meetupsEnabled
    ? CreatePlayFlow.meetup
    : CreatePlayFlow.game;

/// The sports Step 0 offers, from the active catalogue ([catalogue]) and the
/// viewer's own sports ([mine]): the viewer's sports (primary and interests)
/// when they have any, otherwise every active sport. A sport that neither
/// flow can take (not a challenge sport, and not a solo one while meetups are
/// on) is left out, unless that would leave nothing.
List<Sport> createPlaySports(
  List<Sport> catalogue,
  MySports mine, {
  required bool meetupsEnabled,
}) {
  bool creatable(Sport s) =>
      s.isChallengeSport || (meetupsEnabled && s.canSolo);
  final all = catalogue.where(creatable).toList();
  final pool = all.isEmpty ? catalogue : all;
  if (!mine.isScoped) return pool;
  final ids = {for (final s in mine.sports) s.id};
  final own = pool.where((s) => ids.contains(s.id)).toList();
  return own.isEmpty ? pool : own;
}

/// [list] with [initialSportId] added first when it is missing from it but
/// is an active, creatable sport in [catalogue] (a composer's "Change" on a
/// sport the viewer does not hold, e.g. from that sport's overview page).
List<Sport> withInitialSport(
  List<Sport> list,
  List<Sport> catalogue,
  String? initialSportId, {
  required bool meetupsEnabled,
}) {
  if (initialSportId == null || list.any((s) => s.id == initialSportId)) {
    return list;
  }
  for (final s in catalogue) {
    if (s.id == initialSportId &&
        (s.isChallengeSport || (meetupsEnabled && s.canSolo))) {
      return <Sport>[s, ...list];
    }
  }
  return list;
}

/// The viewer's sports for Step 0: null while the profile or its sports are
/// still loading (a cold deep link to `/create-play`), so the list waits
/// instead of falling back to every sport. Reuses `mySportsNavProvider`.
final createPlayMySportsProvider = Provider.autoDispose<MySports?>(
  (ref) => ref.watch(mySportsNavProvider),
);

/// Step 0's sports, opened on [initialSportId] (null for none). Reuses the
/// active catalogue (`sportsProvider`) and the viewer's sports; no new query.
/// Stays loading until the viewer's sports have resolved; a failure reading
/// them falls back to every active sport.
final createPlaySportsProvider = FutureProvider.autoDispose
    .family<List<Sport>, String?>((ref, initialSportId) async {
      final mine = ref.watch(createPlayMySportsProvider);
      final meetupsEnabled = ref.watch(meetupsEnabledProvider);
      final catalogue = await ref.watch(sportsProvider.future);
      // Rebuilt once the viewer's sports land; until then stay loading.
      if (mine == null) return Completer<List<Sport>>().future;
      return withInitialSport(
        createPlaySports(catalogue, mine, meetupsEnabled: meetupsEnabled),
        catalogue,
        initialSportId,
        meetupsEnabled: meetupsEnabled,
      );
    });
