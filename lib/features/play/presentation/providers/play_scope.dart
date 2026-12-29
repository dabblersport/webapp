// KAN-1090 / KAN-1103: what the Play tab lists for this viewer, and whether a
// sport has anything in it. The Play screen draws from [playScopeProvider];
// Classes asks [playHasUpcomingProvider] before it offers "Join a game".

import 'package:dabbler/core/config/feature_flags.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/games/data/models/nearby_game_model.dart';
import 'package:dabbler/features/games/presentation/providers/nearby_games_provider.dart';
import 'package:dabbler/features/location/domain/models/nearby_sort_order.dart';
import 'package:dabbler/features/location/providers/listing_city.dart';
import 'package:dabbler/features/meetups/domain/models/meetup_models.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_filters.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_providers.dart';
import 'package:dabbler/features/play/presentation/providers/play_filters.dart';
import 'package:dabbler/features/social/providers/post_providers.dart';
import 'package:dabbler/features/sports/presentation/providers/my_sports_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Play's sports for this viewer.
class PlayScope {
  const PlayScope({
    required this.gameSports,
    required this.meetupSports,
    required this.includeGames,
    required this.includeMeetups,
    required this.soloIds,
    this.gameScopeNames,
    this.meetupScopeIds,
  });

  /// The sports with a games list, and those with a meetups list.
  final List<Sport> gameSports;
  final List<MeetupSport> meetupSports;
  final bool includeGames;
  final bool includeMeetups;

  /// The sports played as meetups (Step 0's rule); every other is a game.
  final Set<String> soloIds;

  /// On the All tab while the viewer's sports narrow it: the games' sports
  /// (English names, lower case) and the meetups' sport ids. Null lists all.
  final Set<String>? gameScopeNames;
  final Set<String>? meetupScopeIds;
}

/// Loading until the viewer's sports and both catalogues have answered; an
/// error only when neither catalogue could be read.
final playScopeProvider = Provider.autoDispose<AsyncValue<PlayScope>>((ref) {
  // KAN-1097: Play opens before the viewer's sports load.
  if (ref.watch(mySportsNavProvider) == null) return const AsyncLoading();
  final mine = ref.watch(mySportsNowProvider);
  final wantsGames = mine.showsGames;
  // QA KAN-1090: Play lists the viewer's own sports only.
  const wantsMeetups = FeatureFlags.enableMeetups;
  final gameCat = wantsGames
      ? ref.watch(activeChallengeSportsByProfileCountryProvider)
      : const AsyncValue<List<Sport>>.data(<Sport>[]);
  final meetupCat = wantsMeetups
      ? ref.watch(meetupSportsProvider)
      : const AsyncValue<List<MeetupSport>>.data(<MeetupSport>[]);
  if ((gameCat.isLoading && !gameCat.hasValue) ||
      (meetupCat.isLoading && !meetupCat.hasValue)) {
    return const AsyncLoading();
  }
  if (!gameCat.hasValue && !meetupCat.hasValue) {
    return AsyncError(gameCat.error!, gameCat.stackTrace!);
  }

  final gCatalogue = gameCat.valueOrNull ?? const <Sport>[];
  final mCatalogue = meetupCat.valueOrNull ?? const <MeetupSport>[];
  final gSports = mine.scope(gCatalogue, SportSection.games, (s) => s.id);
  // Unlike `scope`, no fallback to the whole catalogue: by default Play
  // shows meetups of the viewer's own sports only, possibly none.
  final myMeetupIds = mine.idsFor(SportSection.meetups);
  final mSports = myMeetupIds == null
      ? mCatalogue
      : [
          for (final s in mCatalogue)
            if (myMeetupIds.contains(s.id)) s,
        ];
  return AsyncData(
    PlayScope(
      gameSports: gSports,
      meetupSports: mSports,
      includeGames: wantsGames && gameCat.hasValue,
      includeMeetups: wantsMeetups && meetupCat.hasValue && mSports.isNotEmpty,
      // Meetup sports are the can-solo ones (`soloSports`); a game sport says
      // so itself. Without meetups every sport opens the game flow.
      soloIds: wantsMeetups
          ? <String>{
              for (final s in mCatalogue) s.id,
              for (final s in gCatalogue)
                if (s.canSolo) s.id,
            }
          : const <String>{},
      gameScopeNames: gSports.length < gCatalogue.length
          ? {for (final s in gSports) s.nameEn.toLowerCase()}
          : null,
      meetupScopeIds: mSports.length < mCatalogue.length
          ? {for (final s in mSports) s.id}
          : null,
    ),
  );
});

/// Whether [g]'s sport is one of [names]; null lets every sport through.
bool playGameInScope(NearbyGameModel g, Set<String>? names) =>
    names == null || names.contains(g.sportName?.toLowerCase());

/// Whether Play, with no filters on, lists at least one game or meetup on
/// [sportId]'s tab (null: the All tab). It reads the same queries and applies
/// the same rules as the Play list.
///
/// Null while that is not known yet. False when there is none, when the sport
/// has no Play tab, and when the lists could not be read.
final playHasUpcomingProvider = Provider.autoDispose.family<bool?, String?>((
  ref,
  sportId,
) {
  final scopeAsync = ref.watch(playScopeProvider);
  final scope = scopeAsync.valueOrNull;
  if (scope == null) return scopeAsync.isLoading ? null : false;
  if (ref.watch(listingCityPendingProvider)) return null;
  // Play asks for a city first, so there is nothing to join yet.
  if (ref.watch(listingCityMissingProvider)) return false;

  final games =
      scope.includeGames &&
      (sportId == null || scope.gameSports.any((s) => s.id == sportId));
  final meetups =
      scope.includeMeetups &&
      (sportId == null || scope.meetupSports.any((s) => s.id == sportId));
  final city = ref.watch(listingCityProvider);
  final now = ref.watch(meetupClockProvider)();
  var pending = false;

  if (games) {
    final async = ref.watch(
      nearbyGamesProvider((
        lat: null,
        lng: null,
        radiusMeters: null,
        sportId: sportId,
        sortOrder: NearbySortOrder.defaultOrder,
        city: city,
      )),
    );
    final names = sportId == null ? scope.gameScopeNames : null;
    final any = (async.valueOrNull ?? const <NearbyGameModel>[]).any(
      (g) =>
          playGameInScope(g, names) &&
          playGamePasses(
            g,
            date: GamesDateFilter.any,
            skill: GamesSkillFilter.any,
            now: now,
          ),
    );
    if (any) return true;
    pending = async.isLoading && !async.hasValue;
  }
  if (meetups) {
    final areas = city == null
        ? null
        : ref.watch(listingCityAreaIdsProvider(city));
    final async = ref.watch(meetupListProvider(sportId));
    if ((areas != null && areas.isLoading && !areas.hasValue) ||
        (async.isLoading && !async.hasValue)) {
      return null;
    }
    final ids = sportId == null ? scope.meetupScopeIds : null;
    final listed = applyMeetupFilters(
      <MeetupListItem>[
        for (final m in async.valueOrNull ?? const <MeetupListItem>[])
          if (!m.isCancelled && (ids == null || ids.contains(m.sportId))) m,
      ],
      distances: const <String, double>{},
      areaIds: areas == null ? null : <String>{...?areas.valueOrNull},
      now: now,
    );
    if (listed.isNotEmpty) return true;
  }
  return pending ? null : false;
});
