// KAN-1052: the viewer's own sports scope Games, Meetups and Venues.
//
// KAN-1056: the viewer's sports are the union of the profile's `interests`,
// the active profile's `sport_profiles.sport_id` rows and its primary sport.
// KAN-1061: only active cards (`hidden_at IS NULL`); `preferred_sport` is
// never read.
// Interests mirror `sport_profiles` only for contributors (a trigger enforces
// it); legacy personas can hold sport_profiles rows missing from interests. The flags come from the active sports catalogue
// (`sportsProvider`, `public.sports`), so no new query is made. Manage Sports
// refreshes the profile, and every section watching this provider follows.

import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/profile/presentation/providers/sport_profiles_providers.dart';
import 'package:dabbler/features/social/providers/post_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The listing sections the viewer's sports scope (KAN-1093 adds Classes,
/// which takes every one of the viewer's sports, like Venues).
enum SportSection { games, meetups, venues, classes }

/// The viewer's sports, with their `is_challenge_sport` / `can_solo` flags.
///
/// Empty means "no scope": signed out, no profile, or no sports. Every section
/// then shows everything, as before KAN-1052.
class MySports {
  const MySports(this.sports);

  /// No scope: show every section and every sport.
  static const MySports none = MySports(<Sport>[]);

  /// Builds the viewer's sports from the [catalogue] and the [ids] on the
  /// profile. Ids missing from the catalogue (inactive sports) are dropped.
  /// The [primary] sport comes first, as in the sport tabs.
  factory MySports.fromIds(
    List<Sport> catalogue,
    Iterable<String?> ids, {
    String? primary,
  }) {
    final wanted = <String>{
      for (final id in ids)
        if (id != null && id.isNotEmpty) id,
    };
    if (wanted.isEmpty) return none;
    return MySports([
      for (final s in catalogue)
        if (s.id == primary && wanted.contains(s.id)) s,
      for (final s in catalogue)
        if (s.id != primary && wanted.contains(s.id)) s,
    ]);
  }

  final List<Sport> sports;

  /// Whether the viewer's sports narrow anything at all.
  bool get isScoped => sports.isNotEmpty;

  bool get hasChallengeSport => sports.any((s) => s.isChallengeSport);
  bool get hasSoloSport => sports.any((s) => s.canSolo);

  /// Games show while unscoped, or while the viewer has a challenge sport.
  bool get showsGames => !isScoped || hasChallengeSport;

  /// Meetups show while unscoped, or while the viewer has a can-solo sport.
  bool get showsMeetups => !isScoped || hasSoloSport;

  /// Whether [section] has a place in the navigation.
  bool shows(SportSection section) => switch (section) {
    SportSection.games => showsGames,
    SportSection.meetups => showsMeetups,
    SportSection.venues || SportSection.classes => true,
  };

  /// The ids of the viewer's sports that belong in [section]: challenge
  /// sports for Games, can-solo sports for Meetups, all of them for Venues and Classes.
  /// Null when unscoped (no narrowing).
  Set<String>? idsFor(SportSection section) {
    if (!isScoped) return null;
    return {for (final s in sportsIn(section)) s.id};
  }

  /// The viewer's sports that belong in [section], the primary one first;
  /// empty when unscoped.
  List<Sport> sportsIn(SportSection section) => [
    for (final s in sports)
      if (switch (section) {
        SportSection.games => s.isChallengeSport,
        SportSection.meetups => s.canSolo,
        SportSection.venues || SportSection.classes => true,
      })
        s,
  ];

  /// [catalogue] narrowed to the viewer's sports for [section]. The whole
  /// [catalogue] when unscoped, or when nothing in it is the viewer's (never
  /// an empty tab bar).
  List<T> scope<T>(
    List<T> catalogue,
    SportSection section,
    String Function(T) idOf,
  ) {
    final ids = idsFor(section);
    if (ids == null) return catalogue;
    final mine = catalogue.where((s) => ids.contains(idOf(s))).toList();
    return mine.isEmpty ? catalogue : mine;
  }
}

/// The viewer's sports (KAN-1052). Resolves to [MySports.none] while signed
/// out or without sports, and on a catalogue failure (show everything rather
/// than nothing).
final mySportsProvider = FutureProvider.autoDispose<MySports>((ref) async {
  final profile = ref.watch(profileControllerProvider.select((s) => s.profile));
  if (profile == null) return MySports.none;
  // Re-fetched whenever the profile changes (Manage Sports refreshes it).
  final repo = ref.watch(sportProfilesRepositoryProvider);
  // KAN-1075 D4: a failed read (a cold start under load) is retried once and
  // then surfaces as an error (every section shown), never as a narrower
  // scope that silently drops the viewer's sport cards (e.g. Meetups).
  var rows = await repo.getSportIdsForProfile(profile.id);
  if (!rows.isSuccess) rows = await repo.getSportIdsForProfile(profile.id);
  final cards = rows.fold((f) => throw f, (v) => v);
  final ids = <String?>[...?profile.interests, ...cards, profile.primarySport];
  if (ids.every((id) => id == null || id.isEmpty)) return MySports.none;
  try {
    final catalogue = await ref.watch(sportsProvider.future);
    return MySports.fromIds(catalogue, ids, primary: profile.primarySport);
  } catch (_) {
    return MySports.none;
  }
});

/// The viewer's sports for the main navigation (KAN-1056): null while they
/// are still loading, so the gated Games / Meetups tabs stay out of the bar
/// instead of flashing in. Signed out or without a profile resolves at once.
final mySportsNavProvider = Provider.autoDispose<MySports?>((ref) {
  final bootstrapping = ref.watch(initializeProfileDataProvider).isLoading;
  final profileState = ref.watch(
    profileControllerProvider.select((s) => (s.profile == null, s.isLoading)),
  );
  if (profileState.$1) {
    return (bootstrapping || profileState.$2) ? null : MySports.none;
  }
  final mine = ref.watch(mySportsProvider);
  return mine.hasValue ? mine.value : (mine.isLoading ? null : MySports.none);
});

/// The viewer's sports, synchronously: [MySports.none] until resolved, so
/// nothing is hidden while loading.
final mySportsNowProvider = Provider.autoDispose<MySports>(
  (ref) => ref.watch(mySportsProvider).valueOrNull ?? MySports.none,
);
