// KAN-1103: the empty Classes tab. It shares Play's empty answers
// (`listing_empty_answer.dart`): the sport's photo, five tip cards and one
// button when there are no classes; Clear filters when filters hide them.

import 'package:dabbler/core/config/feature_flags.dart';
import 'package:dabbler/core/utils/sport_keys.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_empty_answer.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_tips.dart';
import 'package:dabbler/features/play/presentation/providers/play_scope.dart';
import 'package:dabbler/features/play/presentation/utils/open_play.dart';
import 'package:dabbler/features/play/presentation/widgets/play_empty_state.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/class_models.dart';
import 'class_filter_sheet.dart';
import 'class_formatters.dart';
import 'class_tags.dart';

/// Why a Classes page has nothing to show.
enum ClassEmptyKind {
  /// Not known yet.
  loading,

  /// The sport has no upcoming classes: the tips.
  noClasses,

  /// It has some, but none pass the filters: Clear filters.
  filtered,

  /// The calendar's day or month has none: the title and the tips.
  calendar,
}

/// [hasUpcoming]: the sport has upcoming classes with no filter on;
/// [hasMatching]: some of them pass the filters. Both null when that read is
/// still running ([loading]) or failed.
ClassEmptyKind classEmptyKind({
  required bool loading,
  required bool? hasUpcoming,
  required bool? hasMatching,
  required bool filtersActive,
  required bool calendar,
}) {
  if (hasUpcoming == null && loading) return ClassEmptyKind.loading;
  if (calendar) {
    return filtersActive && hasUpcoming == true && hasMatching == false
        ? ClassEmptyKind.filtered
        : ClassEmptyKind.calendar;
  }
  // Clearing filters would not help a sport with no classes either way.
  if (hasUpcoming == false) return ClassEmptyKind.noClasses;
  return filtersActive ? ClassEmptyKind.filtered : ClassEmptyKind.noClasses;
}

/// [ClassesEmpty] as a whole list page.
class ClassesEmptyPage extends StatelessWidget {
  const ClassesEmptyPage({super.key, required this.kind, required this.sport});

  final ClassEmptyKind kind;
  final ClassSport? sport;

  @override
  Widget build(BuildContext context) => ListingEmptyPage(
    top: kind == ClassEmptyKind.noClasses
        ? DabblerClassFrame.contentTop
        : DabblerClassFrame.contentTop + DabblerClassFrame.filteredTop,
    child: ClassesEmpty(kind: kind, sport: sport),
  );
}

/// The calendar's empty day or month under its card (`1B Calendar · Empty day`
/// and `· Empty month`, KAN-1119): the title, the tips and, for a day, the way
/// to the next class. [onSeeNext] is null when no coming class is known.
class ClassCalendarEmpty extends StatelessWidget {
  const ClassCalendarEmpty({
    super.key,
    required this.day,
    required this.sport,
    this.onSeeNext,
  });

  /// A picked day; false for a whole month.
  final bool day;

  /// The tab's sport; null on the All tab.
  final ClassSport? sport;
  final VoidCallback? onSeeNext;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = sport;
    final next = onSeeNext;
    return ListingGetReady.titled(
      title: day ? l.classes_day_empty_title : l.classes_month_empty_title,
      tips: listingTipsFor(l, s == null ? null : classSportKey(s)),
      action: next == null
          ? null
          : (label: l.classes_see_next, onPressed: next),
    );
  }
}

/// The answer itself, for the list and for under the calendar's month card.
class ClassesEmpty extends ConsumerWidget {
  const ClassesEmpty({super.key, required this.kind, required this.sport});

  final ClassEmptyKind kind;

  /// The tab's sport; null on the All tab.
  final ClassSport? sport;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final s = sport;
    final label = s?.name(classesArabic(context));
    final name = label == null ? '' : sportInSentence(context, label);
    if (kind == ClassEmptyKind.loading) {
      return const Center(child: DabblerSpinner());
    }
    if (kind == ClassEmptyKind.filtered) {
      return ListingFilteredEmpty(
        title: s == null
            ? l.classes_filtered_all_title
            : l.classes_filtered_sport_title(name),
        text: l.classes_filtered_text,
        clear: (
          label: l.classes_clear_filters,
          onPressed: () => resetClassFilters(ref),
        ),
      );
    }
    final key = s == null ? null : classSportKey(s);
    final tips = listingTipsFor(l, key, startText: l.classes_tip_start_text);
    final action = _action(context, ref, label, key);
    return s == null
        ? ListingGetReady.all(
            title: l.classes_none_all_title,
            tips: tips,
            action: action,
          )
        : ListingGetReady.sport(
            hero: ListingEmptyHero(
              sportKey: key,
              badge: l.classes_none_badge,
              badgeIcon: 'calendar-1',
              title: l.classes_none_sport_title(name),
              text: l.classes_none_sport_text,
            ),
            tips: tips,
            action: action,
          );
  }

  /// Join when Play has something in this sport, else Play's own create
  /// button. While Play's lists load there is no button, so it never changes
  /// under the viewer's finger; if they fail, it is the create button.
  ListingEmptyAction? _action(
    BuildContext context,
    WidgetRef ref,
    String? label,
    String? sportKey,
  ) {
    final l = AppLocalizations.of(context);
    final id = sport?.id;
    final hasPlay = ref.watch(playHasUpcomingProvider(id));
    if (hasPlay == null) return null;
    final solo = ref.watch(playScopeProvider).valueOrNull?.soloIds;
    final playSport = id == null || label == null
        ? null
        : PlayEmptySport(
            id: id,
            label: label,
            sportKey: sportKey,
            games: solo == null
                ? !(FeatureFlags.enableMeetups && isMeetupSport(sportKey))
                : !solo.contains(id),
          );
    if (hasPlay) {
      final name = label == null ? '' : sportInSentence(context, label);
      return (
        label: playSport == null
            ? l.play_join_game_or_meetup
            : playSport.games
            ? l.play_join_sport_game(name)
            : l.play_join_sport_meetup(name),
        onPressed: () => openPlayOnSport(context, ref, id),
      );
    }
    final create = playCreateAction(context, ref, id);
    return create == null
        ? null
        : (label: playCreateLabel(context, playSport), onPressed: create);
  }
}
