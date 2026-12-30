// KAN-1065: pieces shared by the Squads screens.

import 'package:dabbler/widgets/load_error.dart';
import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/core/utils/avatar_url_resolver.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/social/providers/post_providers.dart'
    show sportsProvider;
import 'package:dabbler/features/squads/domain/squad_error_text.dart';
import 'package:dabbler/features/squads/domain/squad_view.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_parts.dart'
    show ListingCards;
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void squadToast(BuildContext context, String message, {bool error = false}) {
  DabblerToastProvider.of(context).show(
    DabblerToastSpec(
      message: message,
      tone: error ? DabblerToastTone.error : DabblerToastTone.success,
    ),
  );
}

/// Shows [f]'s localized refusal; true when there was one.
bool squadToastFailure(BuildContext context, Failure? f) {
  if (f == null) return false;
  squadToast(
    context,
    squadErrorText(AppLocalizations.of(context), f),
    error: true,
  );
  return true;
}

/// The localized name of the sport keyed [sportKey]; the key itself when the
/// catalogue has not loaded or does not hold it.
String squadSportName(BuildContext context, WidgetRef ref, String sportKey) {
  final List<Sport> catalogue =
      ref.watch(sportsProvider).valueOrNull ?? const <Sport>[];
  for (final s in catalogue) {
    if (s.sportKey == sportKey) return s.localizedName(context);
  }
  return sportKey;
}

String squadPersonName(AppLocalizations l, SquadPerson? p) {
  final name = p?.displayName?.trim();
  if (name != null && name.isNotEmpty) return name;
  final u = p?.username?.trim();
  if (u != null && u.isNotEmpty) return u;
  return l.squads_unknown_player;
}

Widget squadAvatar(String seed, String? url) => DabblerAvatar(
  seed: seed,
  imageUrl: avatarImageUrl(url),
  size: DabblerAvatarSize.md,
);

class SquadListSkeleton extends StatelessWidget {
  const SquadListSkeleton({super.key, this.count = 4});

  final int count;

  @override
  Widget build(BuildContext context) => ListingCards(
    gap: DabblerSpacing.space4,
    cards: [
      for (var i = 0; i < count; i++)
        Row(
          children: [
            DabblerSkeleton.circle(width: DabblerAvatarSize.md.diameter),
            const DabblerGap.h(DabblerSpacing.space4),
            const Expanded(child: DabblerSkeleton.text(lines: 2)),
          ],
        ),
    ],
  );
}

class SquadLoadError extends StatelessWidget {
  const SquadLoadError({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return LoadError(
      error: error,
      title: l.squads_load_failed,
      size: DabblerEmptyStateSize.inline,
      retryLabel: l.squads_retry,
      onRetry: onRetry,
    );
  }
}
