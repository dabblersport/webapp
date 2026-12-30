// KAN-1065: Create squad — name, one of My sports, city/area, max size —
// then rpc_squad_create. A refusal stays on the form with its message.

import 'package:dabbler/core/navigation/back_or_tab.dart';
import 'package:dabbler/core/navigation/form_close.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/social/providers/post_providers.dart'
    show sportsProvider;
import 'package:dabbler/features/squads/domain/squad_error_text.dart';
import 'package:dabbler/features/squads/presentation/squads_providers.dart';
import 'package:dabbler/features/squads/presentation/widgets/squad_common.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class CreateSquadScreen extends ConsumerStatefulWidget {
  const CreateSquadScreen({super.key});

  @override
  ConsumerState<CreateSquadScreen> createState() => _CreateSquadScreenState();
}

class _CreateSquadScreenState extends ConsumerState<CreateSquadScreen> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _city = TextEditingController();
  final TextEditingController _max = TextEditingController();
  String? _sportKey;
  bool _busy = false;
  bool _tried = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _city.dispose();
    _max.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(squadLoadSportCardsProvider)();
    });
  }

  String? _nameError(AppLocalizations l) {
    final n = _name.text.trim().length;
    return (n < 3 || n > 60) ? l.squads_name_invalid : null;
  }

  String? _maxError(AppLocalizations l) {
    final t = _max.text.trim();
    if (t.isEmpty) return null;
    final v = int.tryParse(t);
    return (v == null || v < 2 || v > 200) ? l.squads_max_invalid : null;
  }

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    setState(() {
      _tried = true;
      _error = null;
    });
    if (_busy ||
        _nameError(l) != null ||
        _maxError(l) != null ||
        _sportKey == null) {
      return;
    }
    setState(() => _busy = true);
    final city = _city.text.trim();
    final r = await ref
        .read(squadActionsProvider)
        .create(
          sportKey: _sportKey!,
          name: _name.text.trim(),
          city: city.isEmpty ? null : city,
          maxMembers: int.tryParse(_max.text.trim()),
        );
    if (!mounted) return;
    r.fold(
      (f) => setState(() {
        _busy = false;
        _error = squadErrorText(l, f);
      }),
      (id) {
        squadToast(context, l.squads_created);
        context.pushReplacement(RoutePaths.squadDetail(id));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // My sports: the active profile's sport cards, by key, in card order.
    final cards = ref.watch(squadSportCardsProvider);
    final catalogue = ref.watch(sportsProvider);
    final byKey = {
      for (final s in catalogue.valueOrNull ?? const <Sport>[])
        if ((s.sportKey ?? '').isNotEmpty) s.sportKey!.toLowerCase(): s,
    };
    final List<Sport> sports = [
      for (final k in cards.keys)
        if (byKey[k] case final Sport s) s,
    ];
    final loading = cards.loading || catalogue.isLoading;

    return DabblerPageLayout(
      type: DabblerPageType.form,
      phoneColumn: true,
      topBar: DabblerNavigationTopBar.titled(
        title: l.squads_create,
        backLabel: AppLocalizations.of(context).auth_back,
        onBack: () => closeForm(context, () => backOrTab(context)),
      ),
      child: UnsavedInput(
        values: () => <Object?>[_name.text, _city.text, _max.text, _sportKey],
        child: ListView(
          padding: const EdgeInsets.all(DabblerSpacing.space6),
          children: [
            DabblerTextField(
              key: const ValueKey<String>('squad-name'),
              controller: _name,
              label: l.squads_field_name,
              enabled: !_busy,
              errorText: _tried ? _nameError(l) : null,
              onChanged: (_) => setState(() {}),
            ),
            const DabblerGap.v(DabblerSpacing.space6),
            DabblerSection(
              title: l.squads_field_sport,
              compact: true,
              children: [
                if (loading && sports.isEmpty)
                  const DabblerSkeleton.text(lines: 1)
                else if (sports.isEmpty)
                  DabblerInlineMessage(
                    l.squads_no_sports,
                    key: const ValueKey<String>('squad-no-sports'),
                    tone: DabblerInlineMessageTone.info,
                  )
                else
                  Wrap(
                    spacing: DabblerSpacing.space2,
                    runSpacing: DabblerSpacing.space2,
                    children: [
                      for (final s in sports)
                        DabblerChip(
                          key: ValueKey<String>('squad-sport-${s.sportKey}'),
                          label: s.localizedName(context),
                          selected: _sportKey == s.sportKey,
                          onTap: _busy
                              ? null
                              : () => setState(() => _sportKey = s.sportKey),
                        ),
                    ],
                  ),
                if (_tried && _sportKey == null && sports.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: DabblerSpacing.space2),
                    child: DabblerInlineMessage(l.squads_sport_required),
                  ),
              ],
            ),
            const DabblerGap.v(DabblerSpacing.space6),
            DabblerTextField(
              key: const ValueKey<String>('squad-city'),
              controller: _city,
              label: l.squads_field_city,
              enabled: !_busy,
            ),
            const DabblerGap.v(DabblerSpacing.space6),
            DabblerTextField(
              key: const ValueKey<String>('squad-max'),
              controller: _max,
              label: l.squads_field_max,
              enabled: !_busy,
              keyboardType: TextInputType.number,
              errorText: _tried ? _maxError(l) : null,
              onChanged: (_) => setState(() {}),
            ),
            if (_error != null) ...[
              const DabblerGap.v(DabblerSpacing.space6),
              DabblerInlineMessage(
                _error!,
                key: const ValueKey<String>('squad-create-error'),
              ),
            ],
            const DabblerGap.v(DabblerSpacing.space8),
            DabblerButton(
              key: const ValueKey<String>('squad-create-submit'),
              label: l.squads_create,
              fullWidth: true,
              loading: _busy,
              disabled: sports.isEmpty,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
