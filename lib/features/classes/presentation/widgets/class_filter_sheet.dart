import 'package:dabbler/features/classes/presentation/widgets/class_tags.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_filter_item.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_parts.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/class_draft.dart';
import '../../domain/class_models.dart';
import '../providers/classes_providers.dart';
import 'class_formatters.dart';
import 'classes_theme.dart';

/// The level chip picked in the Classes filter sheet, or null for any level.
final classesLevelFilterProvider = StateProvider<ClassLevel?>((ref) => null);

/// The weekdays picked in the Classes filter sheet (ISO, 1 = Monday); empty
/// means any day.
final classesDayFilterProvider = StateProvider<Set<int>>((ref) => <int>{});

/// Whether [c] survives the sheet's level and day filters (the sport filter
/// is applied by the server query).
bool classPassesFilters(WidgetRef ref, ClassListing c) {
  final level = ref.watch(classesLevelFilterProvider);
  final days = ref.watch(classesDayFilterProvider);
  if (level != null && ClassLevel.parse(c.level) != level) return false;
  if (days.isNotEmpty && !days.contains(c.startAt.weekday)) return false;
  return true;
}

/// Whether [c] survives the sport filter, for rows the server did not narrow.
bool classPassesSportFilter(WidgetRef ref, ClassListing c) {
  final picked = ref.watch(classesSportFilterProvider);
  return picked.isEmpty || picked.contains(c.sport.id);
}

/// Whether any filter [resetClassFilters] clears is on.
bool classFiltersActive(WidgetRef ref) =>
    ref.watch(classesSportFilterProvider).isNotEmpty ||
    ref.watch(classesLevelFilterProvider) != null ||
    ref.watch(classesDayFilterProvider).isNotEmpty;

/// Clears every filter of the sheet.
void resetClassFilters(WidgetRef ref) {
  ref.read(classesSportFilterProvider.notifier).state = <String>{};
  ref.read(classesLevelFilterProvider.notifier).state = null;
  ref.read(classesDayFilterProvider.notifier).state = <int>{};
}

/// The applied filters as rail chips, each removable.
List<DabblerFilterRailItem> classFilterRail(
  BuildContext context,
  WidgetRef ref,
  List<ClassSport> sports,
) {
  final l = AppLocalizations.of(context);
  final ar = classesArabic(context);
  final picked = ref.watch(classesSportFilterProvider);
  final level = ref.watch(classesLevelFilterProvider);
  final days = ref.watch(classesDayFilterProvider);
  return <DabblerFilterRailItem>[
    for (final s in sports)
      if (picked.contains(s.id))
        listingFilterItem(
          l,
          label: classSportChip(l, s, ar),
          onRemove: () => ref.read(classesSportFilterProvider.notifier).state =
              <String>{...picked}..remove(s.id),
        ),
    if (level != null)
      listingFilterItem(
        l,
        label: classLevelLabel(l, level.name)!,
        onRemove: () =>
            ref.read(classesLevelFilterProvider.notifier).state = null,
      ),
    for (final d in (days.toList()..sort()))
      listingFilterItem(
        l,
        label: classWeekday(context, d),
        onRemove: () =>
            ref.read(classesDayFilterProvider.notifier).state = <int>{...days}
              ..remove(d),
      ),
  ];
}

/// Opens the Classes filter sheet (frame 1A's filter button): the listings'
/// filter sheet with Sport, Level and Day chips and "Show N classes".
Future<void> showClassFilterSheet(BuildContext context, WidgetRef ref) =>
    showListingFilterSheet(
      context,
      onReset: () => resetClassFilters(ref),
      builder: (_) => const ClassesThemed(child: ClassFilterBody()),
      footerBuilder: (_) => const ClassesThemed(child: _ShowClassesButton()),
    );

/// The sheet's chip groups.
class ClassFilterBody extends ConsumerWidget {
  const ClassFilterBody({super.key});

  static const sportsKey = ValueKey<String>('class-filter-sports');
  static const levelKey = ValueKey<String>('class-filter-level');
  static const dayKey = ValueKey<String>('class-filter-day');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final ar = classesArabic(context);
    final sports = ref.watch(classTabSportsProvider).valueOrNull ?? const [];
    final picked = ref.watch(classesSportFilterProvider);
    final level = ref.watch(classesLevelFilterProvider);
    final days = ref.watch(classesDayFilterProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: DabblerSpacing.space6,
      children: <Widget>[
        if (sports.isNotEmpty)
          DabblerFilterGroup(
            key: sportsKey,
            label: l.classes_filter_sport,
            children: <Widget>[
              for (final s in sports)
                DabblerChip(
                  label: classSportChip(l, s, ar),
                  selected: picked.contains(s.id),
                  onTap: () =>
                      ref
                          .read(classesSportFilterProvider.notifier)
                          .state = picked.contains(s.id)
                      ? (<String>{...picked}..remove(s.id))
                      : <String>{...picked, s.id},
                ),
            ],
          ),
        DabblerFilterGroup(
          key: levelKey,
          label: l.classes_level,
          children: <Widget>[
            for (final v in ClassLevel.values)
              DabblerChip(
                label: classLevelLabel(l, v.name)!,
                selected: v == level,
                onTap: () =>
                    ref.read(classesLevelFilterProvider.notifier).state =
                        v == level ? null : v,
              ),
          ],
        ),
        DabblerFilterGroup(
          key: dayKey,
          label: l.classes_filter_day,
          children: <Widget>[
            for (var d = DateTime.monday; d <= DateTime.sunday; d++)
              DabblerChip(
                label: classWeekday(context, d),
                selected: days.contains(d),
                onTap: () => ref.read(classesDayFilterProvider.notifier).state =
                    days.contains(d)
                    ? (<int>{...days}..remove(d))
                    : <int>{...days, d},
              ),
          ],
        ),
      ],
    );
  }
}

/// "Show N classes": closes the sheet.
class _ShowClassesButton extends ConsumerWidget {
  const _ShowClassesButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final rows = ref.watch(classListProvider).valueOrNull;
    final count = rows?.where((c) => classPassesFilters(ref, c)).length;
    return DabblerButton(
      label: count == null
          ? l.classes_show_classes_plain
          : l.classes_show_classes(count),
      fullWidth: true,
      onPressed: () => Navigator.of(context).pop(),
    );
  }
}
