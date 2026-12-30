import 'package:dabbler/core/errors/error_text.dart';
import 'package:dabbler/widgets/load_error.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:dabbler/core/fp/result.dart' as core;
import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/core/navigation/back_or_tab.dart';
import 'package:dabbler/data/models/venue_submission_model.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_parts.dart'
    show ListingCards;
import 'package:dabbler/features/venue_submissions/providers.dart';
import 'package:dabbler/features/venue_submissions/presentation/widgets/venue_submission_status_badge.dart';
import 'package:dabbler/utils/constants/route_constants.dart';

typedef Result<T> = core.Result<T, Failure>;

/// No design frame: design-system defaults in the same structure.
class MyVenueSubmissionsScreen extends ConsumerWidget {
  const MyVenueSubmissionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final submissionsAsync = ref.watch(myVenueSubmissionsProvider);

    return DabblerPageLayout(
      type: DabblerPageType.cards,
      topBar: DabblerNavigationTopBar.titled(
        title: 'Venue submissions',
        backLabel: AppLocalizations.of(context).auth_back,
        onBack: () => backOrTab(context),
        actions: [
          DabblerNavigationAction(
            icon: 'add',
            label: 'Create submission',
            onPressed: () => context.push(RoutePaths.createVenueSubmission),
          ),
        ],
      ),
      child: DabblerRefresh(
        onRefresh: () async {
          ref.invalidate(myVenueSubmissionsProvider);
          await ref.read(myVenueSubmissionsProvider.future);
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: DabblerInsets.screen,
          children: [
            submissionsAsync.when(
              skipError: isConnectionError(submissionsAsync.error),
              loading: () => const Center(child: DabblerSpinner()),
              error: (e, _) => _ErrorState(
                error: e,
                onRetry: () => ref.invalidate(myVenueSubmissionsProvider),
              ),
              data: (Result<List<VenueSubmissionModel>> result) {
                return result.match(
                  (failure) => _ErrorState(
                    error: failure,
                    onRetry: () => ref.invalidate(myVenueSubmissionsProvider),
                  ),
                  (submissions) {
                    if (submissions.isEmpty) {
                      return _EmptyState(
                        onCreate: () =>
                            context.push(RoutePaths.createVenueSubmission),
                      );
                    }
                    return _SubmissionList(submissions: submissions);
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SubmissionList extends StatelessWidget {
  const _SubmissionList({required this.submissions});

  final List<VenueSubmissionModel> submissions;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const DabblerBanner(
          message: 'Drafts can be edited. Pending/approved are read-only.',
          icon: DabblerIcon('info-circle'),
        ),
        const DabblerGap.v(DabblerSpacing.space3),
        ListingCards(
          gap: DabblerSpacing.space2,
          cards: [
            for (final s in submissions)
              Builder(
                builder: (context) {
                  final title = (s.nameEn ?? s.nameAr ?? 'Untitled venue')
                      .trim();
                  final location = <String?>[s.city, s.district]
                      .where((v) => (v ?? '').trim().isNotEmpty)
                      .map((v) => v!.trim())
                      .join(', ');
                  final hasNote =
                      s.shouldShowAdminNote &&
                      (s.adminNote ?? '').trim().isNotEmpty;

                  return DabblerCard(
                    semanticLabel: title,
                    onTap: () =>
                        context.push(RoutePaths.venueSubmissionDetail(s.id)),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              DabblerText(title, style: DabblerType.headline),
                              if (location.isNotEmpty) ...[
                                const DabblerGap.v(DabblerSpacing.space1),
                                DabblerText(
                                  location,
                                  style: DabblerType.footnote,
                                  tone: DabblerTextTone.secondary,
                                ),
                              ],
                              if (hasNote) ...[
                                const DabblerGap.v(DabblerSpacing.space2),
                                DabblerText(
                                  'Admin note: ${s.adminNote}',
                                  style: DabblerType.footnote,
                                  weight: DabblerTextWeight.semibold,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ],
                          ),
                        ),
                        const DabblerGap.h(DabblerSpacing.space3),
                        VenueSubmissionStatusBadge(status: s.status),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
        const DabblerGap.v(DabblerSpacing.space4),
        // As wide as a card, not the page, where the cards stand in rows.
        ListingCards(
          gap: DabblerSpacing.space2,
          cards: [
            DabblerButton(
              label: 'Create new submission',
              icon: 'add',
              fullWidth: true,
              onPressed: () => context.push(RoutePaths.createVenueSubmission),
            ),
          ],
        ),
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onCreate;

  const _EmptyState({required this.onCreate});

  @override
  Widget build(BuildContext context) {
    return DabblerEmptyState(
      icon: 'building-4',
      title: 'No submissions yet',
      text: 'Create a draft and submit it for review when ready.',
      size: DabblerEmptyStateSize.page,
      action: DabblerButton(label: 'Create submission', onPressed: onCreate),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;

  const _ErrorState({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return LoadError(
      error: error,
      title: 'Couldn\'t load submissions',
      onRetry: onRetry,
    );
  }
}
