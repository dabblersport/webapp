import 'package:dabbler/core/utils/clock_format.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

import 'profile_edit_models.dart';
import 'package:dabbler/l10n/app_localizations.dart';

/// "Weekly Availability": the slots, each removable, and an Add action that
/// opens [ProfileEditAddAvailabilitySheet]. No design frame (PLAN §2c).
class ProfileEditAvailabilitySection extends StatelessWidget {
  const ProfileEditAvailabilitySection({
    super.key,
    required this.slots,
    required this.onAdd,
    required this.onRemove,
  });

  final List<ProfileEditTimeSlot> slots;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    return DabblerSection(
      title: AppLocalizations.of(context).profile_edit_availability,
      subtitle: AppLocalizations.of(context).profile_edit_availability_sub,
      action: DabblerButton(
        label: AppLocalizations.of(context).post_detail_add,
        icon: 'add',
        tone: DabblerButtonTone.text,
        size: DabblerButtonSize.small,
        onPressed: onAdd,
      ),
      children: [
        if (slots.isEmpty)
          DabblerEmptyState(
            icon: 'calendar-add',
            text: AppLocalizations.of(context).profile_edit_availability_empty,
          )
        else
          for (var i = 0; i < slots.length; i++) _slotRow(context, slots[i], i),
      ],
    );
  }

  Widget _slotRow(BuildContext context, ProfileEditTimeSlot slot, int index) {
    final dayName = AppLocalizations.of(
      context,
    ).profile_edit_day_name('d${slot.dayOfWeek}');
    final use24h = use24HourClock(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return DabblerInputRow(
      leading: const DabblerIconTile.named('calendar-1'),
      title: dayName,
      subtitle:
          '${ProfileEditSports.formatHour(slot.startHour, use24h: use24h, locale: locale)} - ${ProfileEditSports.formatHour(slot.endHour, use24h: use24h, locale: locale)}',
      trailing: DabblerButton.icon(
        icon: 'trash',
        tone: DabblerButtonTone.text,
        semanticLabel: AppLocalizations.of(
          context,
        ).profile_edit_availability_remove(dayName),
        onPressed: () => onRemove(index),
      ),
    );
  }
}

/// The body of the "Add Availability" sheet: a day, a start and an end hour.
/// An end at or before the start is refused with a toast, as before; a valid
/// slot is handed to [onAdd] and the sheet closes.
class ProfileEditAddAvailabilitySheet extends StatefulWidget {
  const ProfileEditAddAvailabilitySheet({super.key, required this.onAdd});

  final ValueChanged<ProfileEditTimeSlot> onAdd;

  @override
  State<ProfileEditAddAvailabilitySheet> createState() =>
      _ProfileEditAddAvailabilitySheetState();
}

class _ProfileEditAddAvailabilitySheetState
    extends State<ProfileEditAddAvailabilitySheet> {
  int _selectedDay = 1; // Monday
  int _startHour = 9;
  int _endHour = 17;

  static List<DabblerSelectOption<int>> _hours({
    required bool use24h,
    required String locale,
  }) => <DabblerSelectOption<int>>[
    for (var h = 0; h < 24; h++)
      DabblerSelectOption<int>(
        value: h,
        label: ProfileEditSports.formatHour(h, use24h: use24h, locale: locale),
      ),
  ];

  void _submit() {
    if (_startHour >= _endHour) {
      DabblerToastProvider.of(context).show(
        DabblerToastSpec(
          message: AppLocalizations.of(context).profile_edit_availability_order,
          tone: DabblerToastTone.error,
        ),
      );
      return;
    }
    widget.onAdd(
      ProfileEditTimeSlot(
        dayOfWeek: _selectedDay,
        startHour: _startHour,
        endHour: _endHour,
      ),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final hours = _hours(
      use24h: use24HourClock(context),
      locale: Localizations.localeOf(context).toLanguageTag(),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        DabblerText(
          AppLocalizations.of(context).profile_edit_day,
          style: DabblerType.subheadline,
          weight: DabblerTextWeight.semibold,
        ),
        const DabblerGap.v(DabblerSpacing.space3),
        Wrap(
          spacing: DabblerSpacing.space3,
          runSpacing: DabblerSpacing.space3,
          children: [
            for (var day = 1; day <= 7; day++)
              DabblerChip(
                label: AppLocalizations.of(
                  context,
                ).profile_partner_weekday('d$day'),
                selected: _selectedDay == day,
                onTap: () => setState(() => _selectedDay = day),
              ),
          ],
        ),
        const DabblerGap.v(DabblerSpacing.space7),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: DabblerSelect<int>(
                label: AppLocalizations.of(context).profile_edit_start_time,
                value: _startHour,
                options: hours,
                searchable: true,
                onChanged: (h) => setState(() => _startHour = h),
              ),
            ),
            const DabblerGap.h(DabblerSpacing.space5),
            Expanded(
              child: DabblerSelect<int>(
                label: AppLocalizations.of(context).profile_edit_end_time,
                value: _endHour,
                options: hours,
                searchable: true,
                onChanged: (h) => setState(() => _endHour = h),
              ),
            ),
          ],
        ),
        const DabblerGap.v(DabblerSpacing.space8),
        DabblerButton(
          label: AppLocalizations.of(context).profile_edit_availability_add,
          fullWidth: true,
          onPressed: _submit,
        ),
      ],
    );
  }
}
