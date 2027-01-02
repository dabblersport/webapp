import 'package:dabbler/core/utils/sport_short_names.dart';
import 'package:dabbler/core/utils/clock_format.dart';
import 'package:dabbler/core/utils/avatar_url_resolver.dart';
import 'package:dabbler/features/profile/presentation/providers/join_eligibility_providers.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart'
    show myProfileIdProvider;
import 'package:dabbler/features/games/presentation/utils/favourite_toast.dart';
import 'package:dabbler/features/games/presentation/providers/nearby_games_provider.dart'
    show GamesSkillFilter, gamesSkillTierFor, gamesSkillTierLabel;
import 'package:dabbler/features/meetups/domain/models/meetup_enums.dart';
import 'package:dabbler/features/meetups/domain/models/meetup_models.dart';
import 'package:dabbler/core/utils/bidi_isolate.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_favourites.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_share.dart';
import 'package:dabbler/features/meetups/presentation/rsvp_state.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler/features/meetups/presentation/widgets/meetup_formatters.dart';
import 'package:dabbler/features/meetups/presentation/widgets/meetup_feedback.dart';
import 'package:dabbler/features/sports/presentation/join_gate.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether a meetup earns the "Popular" tag: at least half of its capacity is
/// going, or - with no capacity - at least 20 are.
bool meetupIsPopular({required int goingCount, required int? capacity}) =>
    capacity != null && capacity > 0
    ? goingCount * 2 >= capacity
    : goingCount >= 20;

/// A meetup on the design system's game card, drawn from the Listings meetup
/// card (`Listings.dc.html:601-654`). The card has no price (meetups are free
/// in v1); the trailing slot holds the favourite heart and share.
class MeetupListingCard extends ConsumerStatefulWidget {
  const MeetupListingCard({
    super.key,
    required this.meetup,
    this.distanceMeters,
    this.isIndoor,
    this.onOpen,
    this.now,
  });

  final MeetupListItem meetup;
  final double? distanceMeters;

  /// The setting (`v_meetup_list.setting_is_indoor`: the venue's, else the one
  /// the host chose); null when neither exists, so no setting is tagged.
  final bool? isIndoor;
  final VoidCallback? onOpen;

  /// The clock; tests pin it.
  final DateTime? now;

  @override
  ConsumerState<MeetupListingCard> createState() => _MeetupListingCardState();
}

class _MeetupListingCardState extends ConsumerState<MeetupListingCard> {
  bool _busy = false;

  /// The favourite as the viewer sees it right now: set optimistically on a
  /// tap, then to the server's answer, or back on failure. Null: the list's.
  MeetupFavourite? _favourite;
  bool _favouriteBusy = false;

  Future<void> _toggleFavourite(MeetupFavourite current) async {
    if (_favouriteBusy) return;
    setState(() {
      _favouriteBusy = true;
      _favourite = (
        count: current.mine
            ? (current.count > 0 ? current.count - 1 : 0)
            : current.count + 1,
        mine: !current.mine,
      );
    });
    MeetupFavourite? result;
    try {
      result = await ref.read(meetupFavouriteToggleProvider)(widget.meetup.id);
    } catch (_) {
      result = null;
    }
    if (!mounted) return;
    setState(() {
      _favouriteBusy = false;
      // The server's state, or the state before the tap on an error.
      _favourite = result ?? current;
    });
    showFavouriteToast(context, FavouriteKind.meetup, added: result?.mine);
  }

  Future<void> _share() {
    final l = AppLocalizations.of(context);
    final headline = l.meetups_share_headline(
      context.isolate(widget.meetup.title),
    );
    return ref.read(meetupShareProvider)(
      RoutePaths.meetupLink(
        widget.meetup.id,
        sharerProfileId: ref.read(myProfileIdProvider).valueOrNull,
      ),
      context.isolateTrailing(headline, 'Dabbler'),
    );
  }

  Future<void> _run(RsvpAction action) async {
    if (_busy) return;
    setState(() => _busy = true);
    // KAN-1060: a join first makes sure the sport is in My sports.
    if (action == RsvpAction.going || action == RsvpAction.request) {
      final bool go = await confirmSportForJoin(
        context: context,
        ref: ref,
        sportKey: widget.meetup.sportKey,
        sportName: widget.meetup.sportNameEn,
      );
      if (!go || !mounted) {
        if (mounted) setState(() => _busy = false);
        return;
      }
    }
    // The Action Area reports a failure with Retry (feedback center); the
    // button keeps its own local busy state. Success stays silent, as before.
    await rsvpWithFeedback(
      ProviderScope.containerOf(context, listen: false),
      widget.meetup.id,
      action,
      AppLocalizations.of(context),
    );
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final m = widget.meetup;
    final now = widget.now ?? DateTime.now();
    final state = rsvpStateFromListItem(m, now);
    final action = rsvpActionFor(state);
    // KAN-932: the edited meeting point wins over the venue's own name.
    final place = m.locationName ?? m.venueName ?? m.areaName;
    final distance = widget.distanceMeters;
    final skill = gamesSkillTierFor(m.minSkill, m.maxSkill);
    final fav =
        _favourite ??
        ref.watch(meetupFavouritesProvider).valueOrNull?[m.id] ??
        (count: 0, mine: false);
    return DabblerCardGame(
      // QA RTL: a Latin title in an Arabic layout keeps its own order.
      title: context.isolate(m.title),
      // `Listings.dc.html:526`: activity in info, then the skill in its tone
      // (the meetup has no setting or requirement fields to tag).
      tags: <Widget>[
        if (m.sportNameEn != null)
          DabblerListingTag(
            label: sportChipLabel(
              context,
              Localizations.localeOf(context).languageCode == 'ar' &&
                      (m.sportNameAr?.trim().isNotEmpty ?? false)
                  ? m.sportNameAr!
                  : m.sportNameEn!,
              key: m.sportNameEn,
            ),
          ),
        // Busy meetup (CEO 2026-10-08): half the places gone, or 20 going when
        // there is no cap.
        if (meetupIsPopular(goingCount: m.goingCount, capacity: m.capacity))
          DabblerListingTag(
            label: l.listing_popular,
            tone: DabblerListingTagTone.warning,
          ),
        // The setting, as the venue card tags it (`Listings.dc.html:605`).
        if (widget.isIndoor != null)
          DabblerListingTag(
            label: widget.isIndoor! ? l.listing_indoor : l.listing_outdoor,
            tone: DabblerListingTagTone.brandTint,
          ),
        if (skill != null)
          DabblerListingTag(
            label: gamesSkillTierLabel(l, skill),
            tone: switch (skill) {
              GamesSkillFilter.beginner => DabblerListingTagTone.success,
              GamesSkillFilter.intermediate => DabblerListingTagTone.warning,
              _ => DabblerListingTagTone.error,
            },
          ),
      ],
      dayLabel: meetupDayLabel(l, m.startAt, now, locale),
      timeLabel: clockFormat(
        locale,
        use24h: use24HourClock(context),
      ).format(m.startAt),
      meta: <String>[
        ?place,
        if (distance != null)
          l.meetups_distance_km((distance / 1000).toStringAsFixed(1)),
      ],
      progress: DabblerMeetupAttendees(
        // The frame's card draws three faces (`Listings.dc.html:618`).
        maxAvatars: 3,
        people: <String>[
          for (final a in m.attendeeAvatars) a.displayName ?? a.avatarUrl ?? '',
        ],
        imageUrls: <String?>[
          for (final a in m.attendeeAvatars) avatarImageUrl(a.avatarUrl),
        ],
        goingLabel: l.meetups_going_count(m.goingCount),
        capacityLabel: m.capacity == null
            ? null
            : (m.isFull ? l.listing_full : l.meetups_max(m.capacity!)),
        full: m.isFull,
      ),
      price: DabblerCardEventPrice(
        price: l.listing_free,
        note: l.meetups_free_note,
        free: true,
      ),
      action:
          !showsItemActions(
            ref,
            isOrganiser: false,
            hasPlace: meetupHasPlace(m.myRsvpStatus),
          )
          ? null
          : DabblerRsvpCta(
              state: state,
              label: rsvpLabel(l, state),
              size: DabblerRsvpCtaSize.card,
              loading: _busy,
              onPressed: action == null ? widget.onOpen : () => _run(action),
            ),
      // The heart is the favourite, with its count; share has no count.
      trailing: DabblerListingSocial(
        favourited: fav.mine,
        onFavourite: _favouriteBusy ? null : () => _toggleFavourite(fav),
        favouriteLabel: fav.mine ? l.meetups_unfavourite : l.meetups_favourite,
        favouriteCount: '${fav.count}',
        onShare: _share,
        shareLabel: l.meetups_share,
      ),
      onTap: widget.onOpen,
      semanticLabel: m.title,
    );
  }
}
