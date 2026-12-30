// KAN-1091 QA (D1): the Creation design's "Task 3 · Existing flows without
// the sport picker": when Step 0 (or a sport page) chose the sport, the
// composer shows a small sport summary in place of the picker, with "Change",
// which returns to Step 0.

import 'package:dabbler/app/app_router.dart' show rootNavigatorKey;
import 'package:dabbler/core/navigation/form_close.dart';
import 'package:dabbler/features/sports/presentation/widgets/sport_artwork.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Closes the composer sheet [sheetContext] sits in and opens Step 0 with
/// [sportId] selected. Off a phone it asks first when something was typed.
void changeSportFromComposer(BuildContext sheetContext, String? sportId) =>
    leaveForm(sheetContext, () => _changeSport(sheetContext, sportId));

void _changeSport(BuildContext sheetContext, String? sportId) {
  final host = rootNavigatorKey.currentContext ?? sheetContext;
  final router = GoRouter.maybeOf(host) ?? GoRouter.maybeOf(sheetContext);
  Navigator.of(sheetContext).pop();
  final query = sportId == null
      ? ''
      : '?sport=${Uri.encodeQueryComponent(sportId)}';
  router?.push('${RoutePaths.createPlay}$query');
}

/// "Sport · Padel · Change": the chosen sport, its art, and a way back to
/// Step 0.
class CreatePlaySportSummary extends StatelessWidget {
  const CreatePlaySportSummary({
    super.key,
    required this.name,
    required this.onChange,
    this.sportKey,
  });

  /// The sport's name in the viewer's language.
  final String name;

  /// The sport's key, for its art. Null draws the generic art.
  final String? sportKey;

  /// "Change": back to Step 0.
  final VoidCallback onChange;

  static const Key changeKey = ValueKey<String>('create_play_sport_change');

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DabblerCard(
      variant: DabblerCardVariant.white,
      radius: DabblerRadius.lg,
      padding: const EdgeInsetsDirectional.all(DabblerSpacing.space3),
      child: Row(
        children: <Widget>[
          SportArtwork(sportKey: sportKey, size: DabblerSizing.tileLg),
          const DabblerGap.h(DabblerSpacing.space4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                DabblerText(
                  l.create_play_sport_label,
                  style: DabblerType.caption2,
                  tone: DabblerTextTone.secondary,
                ),
                DabblerText(
                  name,
                  style: DabblerType.headline,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          DabblerButton(
            key: changeKey,
            label: l.create_play_change,
            tone: DabblerButtonTone.text,
            size: DabblerButtonSize.small,
            semanticLabel: l.create_play_change_sport(name),
            onPressed: onChange,
          ),
        ],
      ),
    );
  }
}
