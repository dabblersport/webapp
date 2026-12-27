import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dabbler/core/utils/sport_keys.dart';
import 'package:dabbler/features/profile/presentation/models/sport_profile_route_args.dart';
import 'package:dabbler/features/profile/presentation/providers/sport_profile_view_provider.dart';
import 'package:dabbler/features/profile/presentation/screens/settings/profile_sports_screen.dart'
    show sportPositionLabel;
import 'package:dabbler/l10n/app_localizations.dart';

/// Opens the owner's settings for one sport: skill level, preferred position
/// and, for a host, the organiser level. `Sport Profile v2.dc.html` draws no
/// form on the tracker, so they live behind its "more" button (KAN-1113).
Future<void> showSportPreferencesSheet(
  BuildContext context, {
  required SportProfileRouteArgs args,
  required SportProfileCoreData data,
}) => showDabblerSheet<void>(
  context: context,
  title: AppLocalizations.of(context).sport_trk_preferences,
  detent: DabblerSheetDetent.content,
  builder: (_) => SportPreferencesForm(args: args, data: data),
);

class SportPreferencesForm extends ConsumerStatefulWidget {
  const SportPreferencesForm({
    super.key,
    required this.args,
    required this.data,
  });

  final SportProfileRouteArgs args;
  final SportProfileCoreData data;

  @override
  ConsumerState<SportPreferencesForm> createState() =>
      _SportPreferencesFormState();
}

class _SportPreferencesFormState extends ConsumerState<SportPreferencesForm> {
  late int? _skill = _level(widget.data.playerProfile?.skillLevel);
  late int? _organiser = _level(widget.data.organiserProfile?.organiserLevel);
  late String? _position = widget.data.playerProfile?.primaryPosition;
  bool _saving = false;

  static int? _level(int? raw) =>
      raw == null ? null : (raw >= 1 && raw <= 3 ? raw : 1);

  /// Positions only for team sports; racket, solo and gym sports have none.
  List<String> get _positions =>
      switch (canonicalSportKey(widget.args.sportKey)) {
        'football' => const ['Goalkeeper', 'Defender', 'Midfielder', 'Forward'],
        'basketball' => const [
          'Point Guard',
          'Shooting Guard',
          'Small Forward',
          'Power Forward',
          'Center',
        ],
        'volleyball' => const [
          'Setter',
          'Outside Hitter',
          'Middle Blocker',
          'Opposite Hitter',
          'Libero',
        ],
        _ => const [],
      };

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final toasts = DabblerToastProvider.of(context);
    final navigator = Navigator.of(context);
    setState(() => _saving = true);
    final result = await ref
        .read(sportTrackerRepositoryProvider)
        .savePreferences(
          profileId: widget.args.profileId,
          sportKey: widget.args.sportKey,
          skillLevel: _skill,
          position: _position,
          organiserLevel: _organiser,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    result.fold(
      (_) => toasts.show(
        DabblerToastSpec(
          message: l.sport_trk_save_failed,
          tone: DabblerToastTone.error,
        ),
      ),
      (_) {
        // Achievements re-derive from the core profile.
        ref.invalidate(sportProfileCoreProvider(widget.args));
        toasts.show(
          DabblerToastSpec(
            message: l.sports_prefs_saved,
            tone: DabblerToastTone.success,
            duration: DabblerMotion.toastBrief,
          ),
        );
        navigator.pop();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final positions = _positions;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: DabblerSpacing.space6,
      children: [
        if (_skill != null)
          _levels(
            l,
            l.sports_prefs_skill_level,
            _skill,
            (v) => setState(() => _skill = v),
          ),
        if (_skill != null && positions.isNotEmpty)
          _group(l.sports_prefs_position, [
            for (final p in positions)
              DabblerChip(
                label: sportPositionLabel(l, p),
                selected: _position == p,
                onTap: () =>
                    setState(() => _position = _position == p ? null : p),
              ),
          ]),
        if (_organiser != null)
          _levels(
            l,
            l.sport_trk_organiser_level,
            _organiser,
            (v) => setState(() => _organiser = v),
          ),
        DabblerButton(
          label: l.game_prefs_save,
          fullWidth: true,
          loading: _saving,
          onPressed: _saving ? null : _save,
        ),
      ],
    );
  }

  Widget _levels(
    AppLocalizations l,
    String title,
    int? value,
    ValueChanged<int> onChanged,
  ) => _group(title, [
    for (final (i, label) in [
      l.sports_prefs_level_beginner,
      l.sports_prefs_level_intermediate,
      l.sports_prefs_level_advanced,
    ].indexed)
      DabblerChip(
        label: label,
        selected: value == i + 1,
        onTap: () => onChanged(i + 1),
      ),
  ]);

  Widget _group(String title, List<Widget> chips) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: DabblerSpacing.space2,
    children: [
      DabblerText(
        title,
        style: DabblerType.subheadline,
        weight: DabblerTextWeight.medium,
      ),
      Wrap(
        spacing: DabblerSpacing.space2,
        runSpacing: DabblerSpacing.space2,
        children: chips,
      ),
    ],
  );
}
