// KAN-1091: one "Create game or meetup" entry. Step 0 picks the sport, and
// the sport decides the flow: a can-solo sport opens Create meet-up, any other
// opens Create game, as Play already splits them (`sports.can_solo`, read in
// `MySports`).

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

/// Step 0's sports. Reuses the active catalogue (`sportsProvider`) and the
/// viewer's sports (`mySportsProvider`); no new query. A failure reading the
/// viewer's sports falls back to every active sport.
final createPlaySportsProvider = FutureProvider.autoDispose<List<Sport>>((
  ref,
) async {
  final catalogue = await ref.watch(sportsProvider.future);
  MySports mine;
  try {
    mine = await ref.watch(mySportsProvider.future);
  } catch (_) {
    mine = MySports.none;
  }
  return createPlaySports(
    catalogue,
    mine,
    meetupsEnabled: ref.watch(meetupsEnabledProvider),
  );
});
