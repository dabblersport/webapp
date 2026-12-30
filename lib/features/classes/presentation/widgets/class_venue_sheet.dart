import 'package:dabbler/core/errors/error_text.dart';
import 'package:dabbler/widgets/load_error.dart';
import 'dart:math' as math;

import 'package:dabbler/core/widgets/composer_drawer_kit.dart';
import 'package:dabbler/features/location/providers/area_names_provider.dart';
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
    contentMaxFraction: DabblerSheet.contentMaxFractionFull,
    builder: (sheet) =>
        ClassVenueList(sportId: sportId, selectedId: selectedId),
  );
}

/// The venue rows of [pickClassVenue], under a search field that stays in
/// place while they scroll. The list keeps its height as a search shortens it,
/// and ends above an open keyboard.
class ClassVenueList extends ConsumerStatefulWidget {
  const ClassVenueList({super.key, required this.sportId, this.selectedId});

  final String sportId;
  final String? selectedId;

  @override
  ConsumerState<ClassVenueList> createState() => _ClassVenueListState();
}

class _ClassVenueListState extends ConsumerState<ClassVenueList> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  String _query = '';

  /// The whole list's height, taken as a search starts.
  double _fullHeight = 0;

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onSearch(String text) {
    if (_query.isEmpty && _scroll.hasClients) {
      final p = _scroll.position;
      _fullHeight = p.viewportDimension + p.maxScrollExtent;
    }
    setState(() => _query = text.trim());
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(classVenueSpacesProvider(widget.sportId));
    return DabblerSheetBody(
      children: <Widget>[
        async.when(
          skipError: isConnectionError(async.error),
          loading: () => const Center(child: DabblerSpinner()),
          error: (e, _) => LoadError(
            error: e,
            title: l.classes_err_generic,
            retryLabel: l.classes_retry,
            onRetry: () =>
                ref.invalidate(classVenueSpacesProvider(widget.sportId)),
          ),
          data: (spaces) => spaces.isEmpty
              ? DabblerEmptyState(icon: 'location', title: l.game_venue_none)
              : _list(context, spaces),
        ),
      ],
    );
  }

  /// The sheet's height around the rows: its handle and title, the search
  /// field and the bottom padding.
  static const double _chrome =
      DabblerSizing.touchTargetMin * 3 +
      DabblerSpacing.space4 * 2 +
      DabblerSpacing.space6;

  Widget _list(BuildContext context, List<ClassVenueSpace> spaces) {
    final l = AppLocalizations.of(context);
    final ar = classesArabic(context);
    final areaNames = watchAreaNames(context, ref);
    String? areaAr(ClassVenueSpace s) => areaNames.arabic(s.area, id: s.areaId);
    final rows = <ClassVenueSpace>[
      for (final s in spaces)
        if (s.matches(_query, areaAr: areaAr(s))) s,
    ];
    final screen = MediaQuery.sizeOf(context).height;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    // The usual sheet cap; with the keyboard open, the full one above it.
    final fraction = keyboard > 0
        ? DabblerSheet.contentMaxFractionFull
        : DabblerSheet.defaultContentMaxFraction;
    final cap = math.max(
      DabblerSizing.touchTargetMin,
      screen * fraction - _chrome - keyboard,
    );
    final Widget list = rows.isEmpty
        ? SingleChildScrollView(
            child: ComposerCenteredState.message(l.game_no_matches),
          )
        : ListView(
            controller: _scroll,
            shrinkWrap: _query.isEmpty,
            padding: EdgeInsets.zero,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: <Widget>[
              for (final s in rows)
                DabblerListRow(
                  key: ValueKey<String>('class-venue-${s.id}'),
                  flat: true,
                  title: s.label(ar),
                  subtitle: areaAr(s) ?? s.area,
                  leading: const DabblerIcon('location'),
                  trailing: s.id == widget.selectedId
                      ? const DabblerIcon(
                          'tick-circle',
                          weight: DabblerIconWeight.bold,
                        )
                      : null,
                  onTap: () => Navigator.of(context).pop(s),
                ),
            ],
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ComposerFrameScope(
          child: ComposerSearchField(
            key: const ValueKey<String>('class-venue-search'),
            controller: _search,
            placeholder: l.game_venue_search_placeholder,
            onChanged: _onSearch,
          ),
        ),
        ConstrainedBox(
          constraints: _query.isEmpty
              ? BoxConstraints(maxHeight: cap)
              : BoxConstraints.tightFor(height: math.min(_fullHeight, cap)),
          child: list,
        ),
        SizedBox(height: keyboard),
      ],
    );
  }
}
