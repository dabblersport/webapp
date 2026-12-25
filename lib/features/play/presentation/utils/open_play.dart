import 'package:dabbler/features/play/presentation/providers/play_filters.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// The Play tab rail's "All" id; every other tab's id is its sport id.
const String kPlayAllTab = 'all';

/// The Play tab to open next, set by [openPlayOnSport] and cleared by Play
/// once it is showing. Null leaves Play where the viewer left it.
final playOpenTabProvider = StateProvider<String?>((ref) => null);

/// Opens the Play tab on [sportId]'s page (null: All sports) with no filters
/// on, so the games the caller promised are the ones listed.
void openPlayOnSport(BuildContext context, WidgetRef ref, String? sportId) {
  resetPlayFilters(ref);
  ref.read(playOpenTabProvider.notifier).state = sportId ?? kPlayAllTab;
  context.go(RoutePaths.play);
}
