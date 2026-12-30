import 'package:dabbler/widgets/load_error.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/profile_layout.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/profile/presentation/models/contributor_profile_data.dart';
import 'package:dabbler/features/profile/presentation/providers/contributor_profile_provider.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/contributor_bento.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/own_profile_followed_sports.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/own_profile_sport_picker.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/sport_profiles_sheet.dart';
import 'package:dabbler/features/showup_rate/providers/showup_rate_providers.dart';
import 'package:dabbler/features/social/providers/post_providers.dart'
    show sportsProvider;
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'contributor_visitor_upcoming.dart';

/// The body of a Contributor's profile as another user sees it, between the
/// identity header and the feed (`Profiles.dc.html` `contributorVisitor`):
/// the practicing-sport selector, the bento it scopes, and the public
/// Upcoming list. Owner surfaces (Manage, Needs attention, Games I organise,
/// drafts) are not part of this widget at all.
///
/// Reads only the KAN-686 typed read model for this profile id. Loading is a
/// spinner, a failed read is a retry, and neither is drawn as a number.
///
/// The `on*` callbacks are the correction D seams: each defaults to the
/// existing route and is replaceable by a caller or a test.
class ContributorVisitorSections extends ConsumerStatefulWidget {
  const ContributorVisitorSections({
    super.key,
    required this.userId,
    required this.profileId,
    this.primarySportId,
    this.interests = const <Sport>[],
    this.onOpenSport,
    this.onOpenEntity,
    this.now,
    this.part = ProfilePart.all,
    this.sport,
  });

  /// The genuine auth user id of the viewed profile.
  final String userId;

  /// The viewed `profiles.id`.
  final String profileId;

  /// The profile's Primary sport; dotted only when it is also practiced.
  final String? primarySportId;

  /// The sports the profile follows; the ones it also plays are dropped.
  final List<Sport> interests;

  /// Opens a sport's profile from the Sport profiles sheet; null leaves that
  /// box, the only one that opens anything here, inert (KAN-1119).
  final ValueChanged<Sport>? onOpenSport;

  /// Opens an Upcoming row; defaults to the game or meetup detail route.
  final ValueChanged<ContributorEntity>? onOpenEntity;

  /// The clock the scope is cut at; tests pin it.
  final DateTime? now;

  /// Which part to draw; both parts of one profile share the chosen [sport].
  final ProfilePart part;
  final ValueNotifier<String?>? sport;

  static const ValueKey<String> loadingKey = ValueKey<String>(
    'visitor-sections-loading',
  );

  @override
  ConsumerState<ContributorVisitorSections> createState() =>
      _ContributorVisitorSectionsState();
}

class _ContributorVisitorSectionsState
    extends ConsumerState<ContributorVisitorSections> {
  late final ValueNotifier<String?> _sport =
      widget.sport ?? ValueNotifier<String?>(null);

  ContributorProfileArgs get _args =>
      (userId: widget.userId, profileId: widget.profileId);

  void _retry() => ref.invalidate(contributorProfileProvider(_args));

  void _open(ContributorEntity e) {
    final ValueChanged<ContributorEntity>? open = widget.onOpenEntity;
    if (open != null) return open(e);
    context.push(
      e.kind == ContributorEntityKind.game
          ? RoutePaths.gameDetail(e.id)
          : RoutePaths.meetupDetail(e.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<ContributorProfileData> async = ref.watch(
      contributorProfileProvider(_args),
    );
    return ReloadWhenBack(
      error: async.isLoading
          ? null
          : async.error ?? async.valueOrNull?.readError,
      // Both parts of a split page stand for the one read.
      onReload: widget.part == ProfilePart.content ? null : _retry,
      child: async.when(
        loading: () => const Padding(
          key: ContributorVisitorSections.loadingKey,
          padding: EdgeInsets.all(DabblerSpacing.space11),
          child: Center(child: DabblerSpinner()),
        ),
        // The figures say so, with the retry for both.
        error: (_, _) => widget.part == ProfilePart.content
            ? const SizedBox.shrink()
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  ContributorBento(
                    scope: null,
                    failed: true,
                    showUpRate: null,
                    selected: null,
                    sportsCount: null,
                    onRetry: _retry,
                  ),
                  const DabblerGap.v(DabblerSpacing.space8),
                ],
              ),
        data: (ContributorProfileData data) => ValueListenableBuilder<String?>(
          valueListenable: _sport,
          builder: (_, String? sportId, _) => _body(data, sportId),
        ),
      ),
    );
  }

  Widget _body(ContributorProfileData data, String? sportId) {
    final ProfilePart part = widget.part;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final List<Sport> all = ref.watch(sportsProvider).valueOrNull ?? <Sport>[];
    final Map<String, Sport> byId = <String, Sport>{
      for (final Sport s in all) s.id: s,
    };
    final List<ContributorSport>? practicing = data.sports.valueOrNull;
    final List<Sport> sports = <Sport>[
      for (final ContributorSport p in practicing ?? <ContributorSport>[])
        if (byId[p.sportId] != null) byId[p.sportId]!,
    ];
    final Sport? selected = sports
        .where((Sport s) => s.id == sportId)
        .firstOrNull;
    final String? primary = sports.any((s) => s.id == widget.primarySportId)
        ? widget.primarySportId
        : null;
    final ContributorScope? scope = data.scope(
      sportId: selected?.id,
      now: widget.now,
    );
    final bool eventsKnown =
        data.games is SourceData && data.meetups is SourceData;
    final List<ContributorEntity> upcoming =
        scope?.upcoming ?? const <ContributorEntity>[];
    final ValueChanged<Sport>? openSport = widget.onOpenSport;
    final List<Sport> followed = practicing == null
        ? const <Sport>[]
        : OwnProfileFollowedSports.onlyFollowed(widget.interests, <String>[
            for (final ContributorSport p in practicing) p.sportId,
          ]);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (part != ProfilePart.content) ...<Widget>[
          if (sports.isNotEmpty) ...<Widget>[
            OwnProfileSportPicker(
              title: l10n.profile_partner_sports_he_plays,
              sports: sports,
              selectedId: selected?.id,
              primaryId: primary,
              onSelect: (String? id) => _sport.value = id,
            ),
            const DabblerGap.v(DabblerSpacing.space8),
          ],
          ContributorBento(
            scope: scope,
            // Either source missing makes the hero's sum wrong.
            failed: !eventsKnown,
            showUpRate: ref
                .watch(showUpRateProvider(widget.userId))
                .valueOrNull
                ?.rate,
            selected: selected,
            sportsCount: practicing?.length,
            onRetry: _retry,
            visitor: true,
            onSports: openSport == null || sports.isEmpty
                ? null
                : () => showSportProfilesSheet(
                    context,
                    userId: widget.userId,
                    profileId: widget.profileId,
                    sports: sports,
                    onOpen: openSport,
                  ),
          ),
          const DabblerGap.v(DabblerSpacing.space8),
          // KAN-1101. Which sports it plays must be known, or a played sport
          // would be listed as only followed.
          if (followed.isNotEmpty) ...<Widget>[
            OwnProfileFollowedSports(
              sports: followed,
              note: l10n.profile_partner_follows_note,
            ),
            DabblerGap.v(
              eventsKnown && upcoming.isEmpty
                  ? DabblerSpacing.space8
                  : DabblerSpacing.space4,
            ),
          ],
        ],
        if (part != ProfilePart.figures)
          if (!eventsKnown) ...<Widget>[
            ContributorVisitorUpcomingFailed(onRetry: _retry),
            const DabblerGap.v(DabblerSpacing.space8),
          ] else if (upcoming.isNotEmpty) ...<Widget>[
            ContributorVisitorUpcoming(rows: upcoming, onOpen: _open),
            const DabblerGap.v(DabblerSpacing.space8),
          ],
      ],
    );
  }
}
