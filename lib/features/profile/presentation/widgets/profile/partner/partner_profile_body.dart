import 'package:dabbler/widgets/load_error.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/profile_layout.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/profile/presentation/models/contributor_profile_data.dart';
import 'package:dabbler/features/profile/presentation/models/partner_profile_data.dart';
import 'package:dabbler/features/profile/presentation/providers/contributor_profile_provider.dart';
import 'package:dabbler/features/profile/presentation/providers/partner_profile_provider.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/own_profile_followed_sports.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile/own_profile_sport_picker.dart';
import 'package:dabbler/features/social/providers/post_providers.dart'
    show sportsProvider;
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'partner_boxes.dart';
import 'partner_sections.dart';

/// Re-reads both sources of a Partner profile.
void invalidatePartnerProfile(
  WidgetRef ref, {
  required String userId,
  required String profileId,
}) {
  ref.invalidate(partnerProfileProvider(profileId));
  ref.invalidate(
    contributorProfileProvider((userId: userId, profileId: profileId)),
  );
}

/// What the two parts of a Partner profile on a wide window share.
class PartnerProfileView {
  final GlobalKey _venues = GlobalKey();
}

/// The Partner profile between the identity header and the feed
/// (`Profiles.dc.html` partner frames, KAN-1115): the sports, the boxes, then
/// venues, Upcoming, classes and games, each only when it has something.
///
/// [own] adds the owner's actions and the venues in review. Classes and
/// venues come from [partnerProfileProvider], games from the Contributor's
/// `v_game_card` read; if either fails the page asks to retry instead of
/// showing part of the figures.
class PartnerProfileBody extends ConsumerStatefulWidget {
  const PartnerProfileBody({
    super.key,
    required this.userId,
    required this.profileId,
    required this.own,
    this.sports,
    this.primarySportId,
    this.interests = const <Sport>[],
    this.onManageSports,
    this.now,
    this.part = ProfilePart.all,
    this.view,
  });

  final String userId;
  final String profileId;
  final bool own;

  /// The owner's active sport cards (KAN-1061), null while they load. Without
  /// them a visitor sees the profile's sports as the games read lists them.
  final List<Sport>? sports;
  final String? primarySportId;

  /// The sports he follows; the ones he also plays are dropped.
  final List<Sport> interests;
  final VoidCallback? onManageSports;

  /// The clock Upcoming is cut at; tests pin it.
  final DateTime? now;

  /// Which part to draw; both parts of one profile share a [view].
  final ProfilePart part;
  final PartnerProfileView? view;

  static const ValueKey<String> loadingKey = ValueKey<String>(
    'partner-loading',
  );

  @override
  ConsumerState<PartnerProfileBody> createState() => _PartnerProfileBodyState();
}

class _PartnerProfileBodyState extends ConsumerState<PartnerProfileBody> {
  /// The chosen chip. In the frames it changes nothing else.
  String? _sportId;

  final PartnerProfileView _ownView = PartnerProfileView();
  GlobalKey get _venues => (widget.view ?? _ownView)._venues;

  void _scrollToVenues() {
    final BuildContext? section = _venues.currentContext;
    if (section == null) return;
    Scrollable.ensureVisible(
      section,
      duration: DabblerMotion.durationOf(context, DabblerMotion.scrollTo),
      curve: DabblerMotion.standardInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AsyncValue<PartnerProfileData> partner = ref.watch(
      partnerProfileProvider(widget.profileId),
    );
    final AsyncValue<ContributorProfileData> gamesRead = ref.watch(
      contributorProfileProvider((
        userId: widget.userId,
        profileId: widget.profileId,
      )),
    );
    final PartnerProfileData? data = partner.valueOrNull;
    final ContributorProfileData? played = gamesRead.valueOrNull;
    final List<ContributorEntity>? games = played?.games.valueOrNull;
    final bool failed =
        partner.hasError && !partner.isLoading ||
        gamesRead.hasError && !gamesRead.isLoading ||
        played != null && played.games.isFailed;

    final ProfilePart part = widget.part;
    void retry() => invalidatePartnerProfile(
      ref,
      userId: widget.userId,
      profileId: widget.profileId,
    );
    if (failed) {
      // The figures say so, with the retry for both.
      if (part == ProfilePart.content) return const SizedBox.shrink();
      return _gapped(
        ReloadWhenBack(
          error: partner.error ?? gamesRead.error ?? played?.readError,
          onReload: retry,
          child: PartnerBoxesFailed(onRetry: retry),
        ),
      );
    }
    if (data == null || games == null) {
      return const Padding(
        key: PartnerProfileBody.loadingKey,
        padding: EdgeInsets.all(DabblerSpacing.space11),
        child: Center(child: DabblerSpinner()),
      );
    }
    return _body(context, data, played!, games);
  }

  Widget _gapped(Widget child) => Padding(
    padding: const EdgeInsets.only(bottom: DabblerSpacing.space8),
    child: child,
  );

  Widget _body(
    BuildContext context,
    PartnerProfileData data,
    ContributorProfileData played,
    List<ContributorEntity> games,
  ) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final DateTime now = widget.now ?? DateTime.now();
    final PartnerLists lists = PartnerLists.of(
      data: data,
      games: games,
      own: widget.own,
      now: now,
    );
    final ProfilePart part = widget.part;
    final bool isNew = widget.own && lists.isEmpty && data.counts.isEmpty;

    final Map<String, Sport> byId = <String, Sport>{
      for (final Sport s
          in ref.watch(sportsProvider).valueOrNull ?? const <Sport>[])
        s.id: s,
    };
    final List<Sport>? practised = widget.own
        ? widget.sports
        : played.sports.valueOrNull
              ?.map((ContributorSport p) => byId[p.sportId])
              .nonNulls
              .toList();
    final List<Sport> sports = practised ?? const <Sport>[];
    // Unknown while the played sports are: one of them would read as followed.
    final List<Sport> followed = practised == null || isNew || lists.isEmpty
        ? const <Sport>[]
        : OwnProfileFollowedSports.onlyFollowed(
            widget.interests,
            practised.map((Sport s) => s.id),
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        if (part != ProfilePart.content) ...<Widget>[
          if (sports.isNotEmpty && !isNew)
            _gapped(
              OwnProfileSportPicker(
                title: widget.own ? null : l10n.profile_partner_sports_he_plays,
                sports: sports,
                selectedId: sports.any((Sport s) => s.id == _sportId)
                    ? _sportId
                    : null,
                primaryId: widget.primarySportId,
                onSelect: (String? id) => setState(() => _sportId = id),
                onManage: widget.own ? widget.onManageSports : null,
              ),
            ),
          _gapped(
            PartnerBoxes(
              data: data,
              gamesOrganised: lists.gamesOrganised,
              own: widget.own,
              onVenues: widget.own ? _scrollToVenues : null,
              onClasses: widget.own
                  ? () => context.push(RoutePaths.classHistory)
                  : null,
              onGames: widget.own
                  ? () => context.push(RoutePaths.gamesHistory)
                  : null,
            ),
          ),
          if (followed.isNotEmpty) ...<Widget>[
            OwnProfileFollowedSports(
              sports: followed,
              note: l10n.profile_partner_follows_note,
            ),
            // The frame sets the chips inside the first section, 12 above it.
            const DabblerGap.v(DabblerSpacing.space4),
          ],
        ],
        if (part != ProfilePart.figures)
          if (isNew)
            _gapped(const PartnerEmptyCard())
          else
            PartnerSections(
              lists: lists,
              own: widget.own,
              now: now,
              venuesAnchor: _venues,
              onOpen: (String path) => context.push(path),
              onCalendar: () => context.go(RoutePaths.play),
            ),
      ],
    );
  }
}
