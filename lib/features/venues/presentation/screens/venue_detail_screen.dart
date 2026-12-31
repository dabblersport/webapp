import 'package:dabbler/core/errors/error_text.dart';
import 'package:dabbler/widgets/load_error.dart';
import 'package:dabbler/features/games/presentation/utils/favourite_toast.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:dabbler/core/maps/dabbler_map.dart';
import 'package:dabbler/core/navigation/back_or_tab.dart';
import 'package:dabbler/data/models/games/venue.dart' as games_venue;
import 'package:latlong2/latlong.dart';
import 'package:dabbler/features/auth_onboarding/presentation/providers/auth_profile_providers.dart'
    show currentUserIdProvider;
import 'package:dabbler/features/games/providers/games_providers.dart'
    as games_providers;
import 'package:dabbler/core/utils/sport_background_assets.dart';
import 'package:dabbler/core/utils/sport_keys.dart';
import 'package:dabbler/features/auth_onboarding/presentation/service_region_labels.dart';
import 'package:dabbler/features/location/presentation/city_name.dart';
import 'package:dabbler/features/location/providers/area_names_provider.dart';
import 'package:dabbler/features/venues/domain/venue_address.dart';
import 'package:dabbler/features/venues/domain/venue_rating_display.dart';
import 'package:dabbler/features/venues/providers.dart';
import 'package:dabbler/features/venues/presentation/widgets/venue_amenity_chips.dart';
import 'package:dabbler/features/venues/presentation/widgets/venue_hours_tile.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart'
    show myProfileIdProvider;
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/helpers/share_links.dart';

/// Venue details (D03), drawn from `Details.dc.html` "Venue details".
///
/// A [DabblerDetailPage]: a [DabblerGalleryHero] (one slide per sport — the
/// venue record carries no photographs), the name, fact tiles, the spaces
/// rail, facilities, where, contact and about, over a [DabblerActionBar] with
/// the hourly price. Booking, rating and photo galleries are not app features
/// and are not built. Same providers, favourite toggle and directions / call /
/// website actions as before.

String _labelFor(AppLocalizations l10n, String sport) =>
    sportLabel(l10n, sport);

/// KAN-1075 D6: the lowest listed space price for [sport] at [venue].
double? _spacePrice(games_venue.Venue venue, String sport) =>
    venue.sportPrices[sport.trim().toLowerCase()] ??
    venue.sportPrices[canonicalSportKey(sport)] ??
    venue.sportPrices[designSportKey(sport)];

/// The design-system key for [sport] (KAN-1081: every DB spelling resolves).
String _sportKey(String sport) => designSportKey(sport) ?? sport;

/// A Spaces card's media: the card photo (assets/images/card) for the space's own sport key
/// or the plain placeholder with the sport icon when the key has none.
class _SpaceMedia extends StatelessWidget {
  final String sportKey;
  const _SpaceMedia({required this.sportKey});

  @override
  Widget build(BuildContext context) {
    final icon = DabblerSportIcon.fromKey(
      sportKey,
      size: DabblerSizing.iconRow,
    );
    final background = sportCardWidget(
      sportKey,
      widgetKey: ValueKey<String>('space-background-$sportKey'),
    );
    if (background == null) {
      return DabblerImage(
        height: DabblerSizing.railCardHeight,
        radius: BorderRadius.zero,
        overlay: icon,
      );
    }
    // The artwork names the sport, so the icon overlay is not repeated on it.
    return SizedBox(
      height: DabblerSizing.railCardHeight,
      width: double.infinity,
      child: background,
    );
  }
}

class VenueDetailScreen extends ConsumerStatefulWidget {
  final String venueId;
  const VenueDetailScreen({super.key, required this.venueId});

  @override
  ConsumerState<VenueDetailScreen> createState() => _VenueDetailScreenState();
}

class _VenueDetailScreenState extends ConsumerState<VenueDetailScreen> {
  bool? _favoriteOptimistic;
  bool _favoriteBusy = false;

  @override
  Widget build(BuildContext context) {
    final venueAsync = ref.watch(venueDetailProvider(widget.venueId));
    final favoriteIdsAsync = ref.watch(favoriteVenueIdsForCurrentUserProvider);
    final fromProvider = favoriteIdsAsync.maybeWhen(
      data: (ids) => ids.contains(widget.venueId),
      orElse: () => false,
    );
    final isFavorited = _favoriteOptimistic ?? fromProvider;
    return venueAsync.when(
      skipError: isConnectionError(venueAsync.error),
      data: (venue) => _content(venue, isFavorited),
      loading: _loading,
      error: (e, _) => _error(e),
    );
  }

  Widget _back() => DabblerOnColorIconButton(
    onSurface: true,
    icon: 'arrow-circle-left',
    mirrorInRtl: true,
    semanticLabel: AppLocalizations.of(context).auth_back,
    onPressed: () => backOrTab(context),
  );

  Widget _content(games_venue.Venue venue, bool isFavorited) {
    final l10n = AppLocalizations.of(context);
    final ratingDisplay = VenueRatingDisplay.resolve(
      dabblerAverage: venue.rating,
      dabblerCount: venue.totalRatings,
      googleRating: venue.googleRating,
    );
    // A venue cached by an older version can still carry a retired sport.
    final sports = liveSports(venue.supportedSports);
    // KAN-1075 D11: the Arabic name in Arabic, as the listing card shows it.
    final venueName = venue.localizedName(
      Localizations.localeOf(context).languageCode,
    );
    // KAN-1075 D6: the lowest listed space price ("starting from"), the same
    // venue_spaces data the listing card reads; null when none is listed.
    final double? fromPrice = venue.pricePerHour > 0
        ? venue.pricePerHour
        : null;
    final hasHours = venueHasHours(venue);
    // KAN-1145: a part that is an area's name or a city's name reads in Arabic, as
    // in the Venues list; a street address stays as it was written.
    final areaNames = watchAreaNames(context, ref);
    String place(String part) =>
        areaNames.arabic(part) ?? localizedCityName(l10n, part);
    // KAN-1143: the Arabic address in Arabic, and no area it already names.
    final lang = Localizations.localeOf(context).languageCode;
    final address = venuePlaceParts(
      venue,
      languageCode: lang,
      localize: place,
    ).join(' · ');
    final fullAddress = venuePlaceParts(
      venue,
      languageCode: lang,
      localize: (p) => p == venue.country ? countryName(l10n, p) : place(p),
      after: (v) => <String>[v.city, v.state, v.country],
    ).join(lang == 'ar' ? '، ' : ', ');

    final contacts =
        <({String icon, String label, String value, VoidCallback? onTap})>[
          if (venue.phone?.isNotEmpty ?? false)
            (
              icon: 'call',
              label: l10n.venue_phone,
              // KAN-1075 D11: an LTR isolate keeps "+971 50 …" in order in RTL.
              value: '\u2066${venue.phone!}\u2069',
              onTap: () => _callVenue(venue.phone!),
            ),
          if (venue.email?.isNotEmpty ?? false)
            (
              icon: 'sms',
              label: AppLocalizations.of(context).auth_email_label,
              value: venue.email!,
              onTap: null,
            ),
          if (venue.website?.isNotEmpty ?? false)
            (
              icon: 'global',
              label: l10n.venue_website,
              value: venue.website!,
              onTap: () => _openWebsite(venue.website!),
            ),
        ];

    return DabblerDetailPage(
      phoneColumn: true,
      header: DabblerGalleryHero(
        slides: [
          if (sports.isEmpty)
            DabblerGallerySlide(label: venue.name)
          else
            for (final s in sports)
              DabblerGallerySlide(
                label: _labelFor(l10n, s),
                child: DabblerSportIcon.fromKey(
                  _sportKey(s),
                  size: DabblerSizing.illustrationMd,
                ),
              ),
        ],
        leading: _back(),
        actions: [
          DabblerOnColorIconButton(
            onSurface: true,
            icon: 'heart',
            weight: isFavorited
                ? DabblerIconWeight.bold
                : DabblerIconWeight.linear,
            color: isFavorited ? DabblerColors.of(context).error.base : null,
            selected: isFavorited,
            semanticLabel: isFavorited ? l10n.venue_unsave : l10n.venue_save,
            onPressed: _favoriteBusy
                ? null
                : () => _toggleFavorite(isFavorited),
          ),
          DabblerOnColorIconButton(
            onSurface: true,
            icon: 'share',
            semanticLabel: l10n.venue_share,
            onPressed: _shareVenue,
          ),
        ],
      ),
      // KAN-1102: the price in the venues list's own AED format ("د.إ" in
      // Arabic); with no listed price the bar has nothing to show (it holds
      // no action), so it is left out instead of showing a lone "—".
      bottomBar: fromPrice == null
          ? null
          : DabblerActionBar(
              price: l10n.listing_price_aed(fromPrice.toStringAsFixed(0)),
              caption: '${l10n.listing_starting_from} · ${l10n.venue_per_hour}',
            ),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // KAN-1102: the name and address read in their own direction.
            DabblerContentDirection(
              text: venueName,
              child: DabblerText(venueName, style: DabblerType.title1),
            ),
            if (address.isNotEmpty) ...[
              const DabblerGap.v(DabblerSpacing.space3),
              DabblerContentDirection(
                text: address,
                child: DabblerText(
                  address,
                  style: DabblerType.footnote,
                  tone: DabblerTextTone.secondary,
                ),
              ),
            ],
          ],
        ),
        DabblerStatGrid(
          rowExtent: DabblerStatGrid.detailsRowHeight,
          children: [
            DabblerStatTile(
              size: DabblerStatTileSize.detail,
              tone: DabblerStatTileTone.amber,
              icon: const DabblerIcon('star', size: DabblerSizing.iconSm),
              // KAN-1067: Dabbler's rating, else Google's, else none.
              value: ratingDisplay.starsLabel ?? '—',
              label: switch (ratingDisplay) {
                VenueRatingDabbler(:final count) => l10n.venue_rating_count(
                  count,
                ),
                VenueRatingGoogle() => l10n.venue_rating_google,
                VenueRatingNone() => l10n.venue_rating_none,
              },
            ),
            DabblerStatTile(
              size: DabblerStatTileSize.detail,
              tone: DabblerStatTileTone.brand,
              icon: const DabblerIcon('building', size: DabblerSizing.iconSm),
              value: sports.isNotEmpty
                  ? l10n.venue_spaces_count(sports.length)
                  : '—',
              label: l10n.venue_bookable_areas,
              fitValue: true,
            ),
            if (hasHours) venueHoursTile(context, venue),
          ],
        ),
        if (sports.isNotEmpty)
          DabblerSection(
            style: DabblerSectionStyle.label,
            title: l10n.venue_spaces_title,
            subtitle: l10n.venue_spaces_subtitle(sports.length),
            children: [
              SizedBox(
                height: DabblerSizing.heroCoverHeight - DabblerSpacing.space11,
                child: DabblerRailArrows(
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: sports.length,
                    separatorBuilder: (_, __) =>
                        const DabblerGap.h(DabblerSpacing.space4),
                    itemBuilder: (_, i) => DabblerCard(
                      width: DabblerSizing.railCardWidth,
                      media: _SpaceMedia(sportKey: _sportKey(sports[i])),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DabblerText(
                            _labelFor(l10n, sports[i]),
                            style: DabblerType.smallTight,
                            weight: DabblerTextWeight.semibold,
                          ),
                          const DabblerGap.v(DabblerSpacing.space2),
                          // KAN-1075 D6: this sport's own lowest space price;
                          // nothing when no price is listed (unknown, not free).
                          if (_spacePrice(venue, sports[i]) case final price?)
                            DabblerText(
                              price == 0
                                  ? l10n.venue_free
                                  : l10n.listing_price_per_hour(
                                      price.toStringAsFixed(0),
                                    ),
                              style: DabblerType.smallTight,
                              weight: DabblerTextWeight.bold,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        if (venue.amenities.isNotEmpty)
          DabblerSection(
            style: DabblerSectionStyle.label,
            title: l10n.venue_facilities,
            children: [VenueAmenityChips(amenities: venue.amenities)],
          ),
        DabblerSection(
          style: DabblerSectionStyle.label,
          title: l10n.venue_where,
          children: [
            DabblerCard(
              padding: EdgeInsets.zero,
              // KAN-1075 D11: the map was an empty image with no source.
              // It is now the OSM map (tiles allowed by the CSP), pinned on
              // the venue; a venue with no coordinates keeps the placeholder.
              media: (venue.latitude == 0 && venue.longitude == 0)
                  ? DabblerImage(
                      height:
                          DabblerSizing.illustrationMd + DabblerSpacing.space11,
                      radius: BorderRadius.zero,
                      semanticLabel: l10n.venue_map_semantic,
                    )
                  : Semantics(
                      label: l10n.venue_map_semantic,
                      child: SizedBox(
                        height:
                            DabblerSizing.illustrationMd +
                            DabblerSpacing.space11,
                        child: DabblerMap(
                          showUserLocation: false,
                          initialCenter: LatLng(
                            venue.latitude,
                            venue.longitude,
                          ),
                          initialZoom: 15,
                          markers: [
                            DabblerMapMarker(
                              id: venue.id,
                              point: LatLng(venue.latitude, venue.longitude),
                            ),
                          ],
                        ),
                      ),
                    ),
              child: Padding(
                padding: const EdgeInsets.all(DabblerSpacing.space6),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DabblerContentDirection(
                            text: venueName,
                            child: DabblerText(
                              venueName,
                              style: DabblerType.smallTight,
                              weight: DabblerTextWeight.semibold,
                            ),
                          ),
                          if (fullAddress.isEmpty)
                            DabblerText(
                              l10n.venue_address_unavailable,
                              style: DabblerType.footnote,
                              tone: DabblerTextTone.secondary,
                            )
                          else
                            DabblerContentDirection(
                              text: fullAddress,
                              child: DabblerText(
                                fullAddress,
                                style: DabblerType.footnote,
                                tone: DabblerTextTone.secondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    DabblerTextLink(
                      label: l10n.venue_open_map,
                      onPressed: _getDirections,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        if (contacts.isNotEmpty)
          DabblerListGroup(
            tone: DabblerListGroupTone.info,
            children: [
              for (final c in contacts)
                DabblerListRow(
                  leading: DabblerIcon(c.icon, size: DabblerSizing.iconRow),
                  overline: c.label,
                  title: c.value,
                  showChevron: c.onTap != null,
                  onTap: c.onTap,
                ),
            ],
          ),
        if (venue.description.isNotEmpty)
          DabblerSection(
            style: DabblerSectionStyle.label,
            title: AppLocalizations.of(context).meetups_about,
            children: [
              DabblerContentDirection(
                text: venue.description,
                child: DabblerText(
                  venue.description,
                  style: DabblerType.footnoteRelaxed,
                  tone: DabblerTextTone.secondary,
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _loading() {
    return DabblerDetailPage(
      phoneColumn: true,
      loading: true,
      header: DabblerImage(
        height: DabblerSizing.heroCoverHeight,
        radius: BorderRadius.zero,
      ),
      children: [
        DabblerSkeleton.rect(
          width: DabblerSizing.skeletonWidthLong,
          height: DabblerSizing.skeletonTitleHeight,
        ),
        DabblerSkeleton.rect(
          width: double.infinity,
          height: DabblerSizing.skeletonBlockHeight,
        ),
        DabblerSkeleton.rect(
          width: double.infinity,
          height: DabblerSizing.skeletonBlockHeight,
        ),
      ],
    );
  }

  Widget _error(Object error) {
    final l10n = AppLocalizations.of(context);
    return DabblerPageLayout(
      type: DabblerPageType.details,
      phoneColumn: true,
      topBar: DabblerNavigationTopBar.titled(
        backLabel: AppLocalizations.of(context).auth_back,
        onBack: () => backOrTab(context),
      ),
      child: LoadError(
        error: error,
        title: l10n.venue_load_failed,
        text: l10n.venue_load_failed_text,
        retryLabel: l10n.venue_retry,
        onRetry: () => ref.refresh(venueDetailProvider(widget.venueId)),
      ),
    );
  }

  Future<void> _toggleFavorite(bool currentlyFavorited) async {
    if (_favoriteBusy) return;
    final userId = ref.read(currentUserIdProvider);
    if (userId == null || userId.isEmpty) {
      _snack(AppLocalizations.of(context).venue_sign_in_to_save);
      return;
    }
    setState(() {
      _favoriteBusy = true;
      _favoriteOptimistic = !currentlyFavorited;
    });
    final repository = ref.read(games_providers.venuesRepositoryProvider);
    final result = await repository.toggleVenueFavorite(widget.venueId);
    if (!mounted) return;
    result.fold(
      (_) {
        setState(() {
          _favoriteBusy = false;
          _favoriteOptimistic = currentlyFavorited;
        });
        showFavouriteToast(context, FavouriteKind.venue, added: null);
      },
      (favourited) {
        ref.invalidate(favoriteVenuesForCurrentUserProvider);
        ref.invalidate(favoriteVenueIdsForCurrentUserProvider);
        setState(() {
          _favoriteBusy = false;
          _favoriteOptimistic = null;
        });
        showFavouriteToast(context, FavouriteKind.venue, added: favourited);
      },
    );
  }

  /// KAN-597: shares the full venue web link for the running environment. On web (no reliable share sheet) the link
  /// is copied instead; the sharing profile id rides along as attribution only.
  Future<void> _shareVenue() async {
    final link = ShareLinks.venue(
      widget.venueId,
      sharerProfileId: ref.read(myProfileIdProvider).valueOrNull,
    );
    if (kIsWeb) {
      await Clipboard.setData(ClipboardData(text: link));
      if (mounted) _snack(AppLocalizations.of(context).sfx_link_copied);
      return;
    }
    final name = ref
        .read(venueDetailProvider(widget.venueId))
        .valueOrNull
        ?.name;
    try {
      await SharePlus.instance.share(
        ShareParams(uri: Uri.parse(link), title: name, subject: name),
      );
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: link));
      if (mounted) _snack(AppLocalizations.of(context).sfx_link_copied);
    }
  }

  void _getDirections() {
    final async = ref.read(venueDetailProvider(widget.venueId));
    async.whenData(
      (venue) => _launchUrl(
        'https://www.google.com/maps?q=${venue.latitude},${venue.longitude}',
      ),
    );
  }

  void _callVenue(String phone) => _launchPhoneDialer(phone);

  void _openWebsite(String url) =>
      _launchUrl(url.startsWith('http') ? url : 'https://$url');

  Future<void> _launchUrl(String url) async {
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {
      if (mounted) _snack(AppLocalizations.of(context).venue_link_failed);
    }
  }

  Future<void> _launchPhoneDialer(String phone) async {
    final normalized = _normalizePhone(phone);
    if (normalized.isEmpty) {
      _snack(AppLocalizations.of(context).venue_phone_unavailable);
      return;
    }
    try {
      final launched = await launchUrl(
        Uri(scheme: 'tel', path: normalized),
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        _snack(AppLocalizations.of(context).venue_call_unsupported);
      }
    } catch (_) {
      if (mounted) _snack(AppLocalizations.of(context).venue_dialer_failed);
    }
  }

  String _normalizePhone(String input) {
    final buf = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      final code = ch.codeUnitAt(0);
      if (code >= 48 && code <= 57) {
        buf.write(ch);
        continue;
      }
      if (ch == '+' && buf.isEmpty) buf.write(ch);
    }
    return buf.toString();
  }

  void _snack(String message) {
    final toasts = DabblerToastProvider.maybeOf(context);
    if (toasts == null) return;
    toasts
      ..clear()
      ..show(DabblerToastSpec(message: message));
  }
}
