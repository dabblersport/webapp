import 'package:dabbler/utils/transitions/app_sheet_route.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

import 'package:dabbler/l10n/app_localizations.dart';

/// Opens the design's date-of-birth sheet — three scrolling columns for day,
/// month and year over a full-width confirm action — and resolves with the
/// confirmed date, or null when dismissed.
///
/// [initialDate] is null when nothing has been chosen yet; the primary action
/// then reads Cancel, as in the design (`Auth and Onboarding.dc.html:586`).
/// One outside [firstDate]..[lastDate] counts as not chosen: the sheet offers
/// only dates inside them, and never turns one date into another.
Future<DateTime?> showBirthDateSheet({
  required BuildContext context,
  required DateTime? initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
}) {
  return showAppSheet<DateTime>(
    context: context,
    wide: DabblerSheetWide.menu,
    title: AppLocalizations.of(context).onb_dob_label,
    detent: DabblerSheetDetent.content,
    showCloseButton: false,
    builder: (_) => _BirthDateColumns(
      initial: initialDate,
      first: firstDate,
      last: lastDate,
    ),
  );
}

class _BirthDateColumns extends StatefulWidget {
  const _BirthDateColumns({
    required this.initial,
    required this.first,
    required this.last,
  });

  final DateTime? initial;
  final DateTime first;
  final DateTime last;

  @override
  State<_BirthDateColumns> createState() => _BirthDateColumnsState();
}

class _BirthDateColumnsState extends State<_BirthDateColumns> {
  int? _day;
  int? _month;
  int? _year;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial == null || !_allowed(initial)) return;
    _day = initial.day;
    _month = initial.month;
    _year = initial.year;
  }

  bool _allowed(DateTime date) => DabblerDateColumns.offers(
    first: widget.first,
    last: widget.last,
    day: date.day,
    month: date.month,
    year: date.year,
  );

  /// Applies a tap; a month or day the columns no longer offer is cleared, so
  /// what Confirm returns is always what is highlighted.
  void _choose(VoidCallback tap) => setState(() {
    tap();
    bool offers({int? day}) => DabblerDateColumns.offers(
      first: widget.first,
      last: widget.last,
      day: day,
      month: _month,
      year: _year,
    );
    if (!offers()) _month = null;
    if (_day != null && !offers(day: _day)) _day = null;
  });

  bool get _complete => _day != null && _month != null && _year != null;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final months = <String>[
      l10n.onb_month_1,
      l10n.onb_month_2,
      l10n.onb_month_3,
      l10n.onb_month_4,
      l10n.onb_month_5,
      l10n.onb_month_6,
      l10n.onb_month_7,
      l10n.onb_month_8,
      l10n.onb_month_9,
      l10n.onb_month_10,
      l10n.onb_month_11,
      l10n.onb_month_12,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DabblerDateColumns(
          dayLabel: l10n.onb_day,
          monthLabel: l10n.onb_month,
          yearLabel: l10n.onb_year,
          monthNames: months,
          firstYear: widget.first.year,
          lastYear: widget.last.year,
          firstDate: widget.first,
          lastDate: widget.last,
          day: _day,
          month: _month,
          year: _year,
          onDayChanged: (d) => _choose(() => _day = d),
          onMonthChanged: (m) => _choose(() => _month = m),
          onYearChanged: (y) => _choose(() => _year = y),
        ),
        // The frame's lists are 200 tall and the action sits 12 below them; the
        // design system's lists are 192 (the nearest grid step), so the action
        // takes the nearest step to the 20 that keeps it where the frame has it.
        const DabblerGap.v(DabblerSpacing.space7),
        DabblerButton(
          label: _complete
              ? l10n.onb_dob_sheet_confirm
              : l10n.onb_dob_sheet_cancel,
          size: DabblerButtonSize.full,
          fullWidth: true,
          onPressed: () => Navigator.pop(
            context,
            _complete ? DateTime(_year!, _month!, _day!) : null,
          ),
        ),
      ],
    );
  }
}
