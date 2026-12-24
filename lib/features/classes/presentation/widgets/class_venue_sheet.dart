import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/class_venue_space.dart';
import '../providers/classes_providers.dart';
import 'class_formatters.dart';

/// "Venue · Pick from the list" (Creation design, class flow 3): the sport's
/// venue spaces in a sheet; answers the one the partner taps.
Future<ClassVenueSpace?> pickClassVenue(
  BuildContext context, {
  required String sportId,
  String? selectedId,
}) {
  final l = AppLocalizations.of(context);
  return showDabblerSheet<ClassVenueSpace>(
    context: context,
    title: l.game_select_venue,
    detent: DabblerSheetDetent.content,
    builder: (sheet) =>
        ClassVenueList(sportId: sportId, selectedId: selectedId),
  );
}

/// The venue rows of [pickClassVenue].
class ClassVenueList extends ConsumerWidget {
  const ClassVenueList({super.key, required this.sportId, this.selectedId});

  final String sportId;
  final String? selectedId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final ar = classesArabic(context);
    final async = ref.watch(classVenueSpacesProvider(sportId));
    return DabblerSheetBody(
      children: <Widget>[
        async.when(
          loading: () => const Center(child: DabblerSpinner()),
          error: (_, _) => DabblerEmptyState.error(
            title: l.classes_err_generic,
            retryLabel: l.classes_retry,
            onRetry: () => ref.invalidate(classVenueSpacesProvider(sportId)),
          ),
          data: (spaces) => spaces.isEmpty
              ? DabblerEmptyState(icon: 'location', title: l.game_venue_none)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    for (final s in spaces)
                      DabblerListRow(
                        key: ValueKey<String>('class-venue-${s.id}'),
                        flat: true,
                        title: s.label(ar),
                        subtitle: s.area,
                        leading: const DabblerIcon('location'),
                        trailing: s.id == selectedId
                            ? const DabblerIcon(
                                'tick-circle',
                                weight: DabblerIconWeight.bold,
                              )
                            : null,
                        onTap: () => Navigator.of(context).pop(s),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
