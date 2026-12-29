import 'package:dabbler/core/errors/error_text.dart';
import 'package:dabbler/utils/transitions/app_sheet_route.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dabbler/data/models/social/vibe.dart';
import 'package:dabbler/features/social/providers/post_providers.dart';
import 'package:dabbler/l10n/app_localizations.dart';

/// Opens the vibe picker for [postId] as a design-system sheet.
///
/// Same behaviour as the shared `ReactionPickerSheet`: tapping a vibe adds the
/// reaction, or removes it when [myReactions] already holds it, and the sheet
/// closes after a single tap. With [onPick] the caller makes the change
/// instead (KAN-963: the post card counts it on its chips at once).
Future<void> showHomeReactionSheet(
  BuildContext context, {
  required String postId,
  required Set<String> myReactions,
  String? title,
  ValueChanged<Vibe>? onPick,
}) {
  return showAppSheet<void>(
    context: context,
    title: title ?? AppLocalizations.of(context).home_vibe_title,
    detent: DabblerSheetDetent.content,
    builder: (_) => HomeReactionSheet(
      postId: postId,
      myReactions: myReactions,
      onPick: onPick,
    ),
  );
}

/// The sheet's content: every vibe as a [DabblerChip].
class HomeReactionSheet extends ConsumerWidget {
  const HomeReactionSheet({
    super.key,
    required this.postId,
    required this.myReactions,
    this.onPick,
  });

  final String postId;

  /// Called with the tapped vibe in place of adding or removing it here.
  final ValueChanged<Vibe>? onPick;

  /// Vibe IDs the current user has already reacted with.
  final Set<String> myReactions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vibesAsync = ref.watch(vibesProvider);

    // Widgets only: the sheet owns the surface and the content padding.
    return vibesAsync.when(
      data: (vibes) {
        if (vibes.isEmpty) {
          return DabblerText(
            'No vibes available',
            style: DabblerType.body,
            tone: DabblerTextTone.secondary,
          );
        }
        return Wrap(
          spacing: DabblerSpacing.space2,
          runSpacing: DabblerSpacing.space2,
          children: [
            for (final vibe in vibes)
              DabblerChip(
                label: _label(context, vibe),
                vibe: DabblerVibe.fromKey(vibe.key.replaceAll('_', '-')),
                selected: myReactions.contains(vibe.id),
                onTap: () =>
                    _toggle(context, ref, vibe, myReactions.contains(vibe.id)),
              ),
          ],
        );
      },
      loading: () => const Center(child: DabblerSpinner()),
      error: (e, _) => DabblerText(
        errorText(
          AppLocalizations.of(context),
          e,
          fallback: AppLocalizations.of(context).composer_vibe_failed,
        ),
        style: DabblerType.body,
        tone: DabblerTextTone.secondary,
      ),
    );
  }

  static String _label(BuildContext context, Vibe vibe) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    if (ar && vibe.labelAr.isNotEmpty) return vibe.labelAr;
    return vibe.labelEn.isNotEmpty
        ? vibe.labelEn
        : vibe.key[0].toUpperCase() + vibe.key.substring(1);
  }

  void _toggle(BuildContext context, WidgetRef ref, Vibe vibe, bool selected) {
    if (onPick != null) {
      Navigator.of(context).pop();
      onPick!(vibe);
      return;
    }
    final actions = ref.read(postActionsProvider.notifier);
    if (selected) {
      actions.removeReaction(postId, vibe.id);
    } else {
      actions.reactToPost(postId, vibe.id);
    }
    Navigator.of(context).pop();
  }
}
