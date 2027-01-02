import 'package:dabbler/core/navigation/form_close.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:dabbler/core/utils/clock_format.dart';
import 'package:dabbler/utils/transitions/app_sheet_route.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/foundation.dart' show ValueListenable, listEquals;
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter/widgets.dart';
import 'package:dabbler/core/config/feature_flags.dart';
import 'package:dabbler/core/config/supabase_config.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:dabbler/core/services/analytics/analytics_service.dart';
import 'package:dabbler/core/services/connectivity_service.dart';
import 'package:dabbler/core/utils/calendar_labels.dart';
import 'package:dabbler/core/utils/create_request_id.dart';
import 'package:dabbler/core/utils/instant.dart';
import 'package:dabbler/core/utils/sport_keys.dart';
import 'package:dabbler/core/widgets/composer_drawer_kit.dart';
import 'package:dabbler/core/widgets/fitted_emoji_tile.dart';
import 'package:dabbler/features/games/domain/models/game_recurrence.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart'
    show activePersonaProvider;
import 'package:dabbler/features/location/providers/area_names_provider.dart';
import 'package:dabbler/features/location/providers/profile_location_providers.dart'
    show profileLocationRepositoryProvider;
import 'package:dabbler/features/games/presentation/widgets/game_composer_error.dart';
import 'package:dabbler/features/games/presentation/widgets/game_composer_formats.dart';
import 'package:dabbler/features/games/presentation/widgets/game_composer_names.dart';
import 'package:dabbler/features/games/presentation/widgets/game_composer_parts.dart';
import 'package:dabbler/features/games/presentation/widgets/game_composer_repeat.dart';
import 'package:dabbler/features/games/presentation/widgets/game_composer_sheet_page.dart';
import 'package:dabbler/features/games/presentation/widgets/game_create_gate.dart';
import 'package:dabbler/features/games/presentation/widgets/game_create_guard.dart';
import 'package:dabbler/features/games/presentation/widgets/game_composer_sheets.dart';
import 'package:dabbler/core/widgets/sport_selection_sheet.dart';
import 'package:dabbler/core/utils/search_fold.dart';
import 'package:dabbler/features/create_play/presentation/widgets/create_play_sport_summary.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/social/providers/post_providers.dart'
    show activeChallengeSportsByProfileCountryProvider;
import 'package:dabbler/services/moderation_service.dart';
import 'package:dabbler/l10n/app_localizations.dart';

export 'package:dabbler/features/games/presentation/widgets/game_composer_error.dart';

// ─── The sheet ────────────────────────────────────────────────────────────────

/// Opens Create game (or, with [editGameId], Edit game) as the design's sheet,
/// exactly as Create meet-up's `showMeetupComposerSheet` does: the DS sheet on
/// the page colour, content-sized up to 94% over the scrim, a scrim tap or
/// Cancel closing it (KAN-475). Every entry point calls this; the routes remain
/// for deep links and draw the same sheet (`GameComposerSheetPage`).
///
/// Create is guarded as the routes' redirects were: a profile the feature
/// flags refuse (`gameCreationAllowed`) gets the generic refusal and the form
/// never opens; the persona rule is `GameCreateGate`'s, inside the sheet.
/// Editing has no gate, as its route had none (the server stays the authority).
/// Resolves to true once the game was saved.
Future<bool?> showGameComposerSheet(
  BuildContext context, {
  String? editGameId,
  String? initialSportId,
}) {
  final l = AppLocalizations.of(context);
  final editing = editGameId != null;
  if (!editing &&
      !gameCreationAllowedFor(
        ProviderScope.containerOf(context, listen: false),
      )) {
    DabblerToastProvider.maybeOf(context)?.show(
      DabblerToastSpec(
        message: l.game_err_create_refused,
        tone: DabblerToastTone.error,
      ),
    );
    return Future<bool?>.value();
  }
  return showAppSheet<bool>(
    context: context,
    wide: DabblerSheetWide.form,
    // `max-height: 94%`, `height: auto` (`sheetP94`), as Create meet-up.
    detent: DabblerSheetDetent.content,
    contentMaxFraction: DabblerSheet.contentMaxFractionFull,
    pageBackground: true,
    showCloseButton: false,
    title: editing ? l.game_edit : l.game_create,
    titleWidget: GameComposerSheetTitle(editing: editing),
    headerActionBuilder: (sheetContext) => GameComposerCancel(
      onPressed: () => Navigator.of(sheetContext).maybePop(),
    ),
    builder: (_) => editing
        ? GameComposerScreen(editGameId: editGameId)
        : GameCreateGate(
            child: GameComposerScreen(initialSportId: initialSportId),
          ),
  );
}

// ─── State ────────────────────────────────────────────────────────────────────

class _ComposerState {
  const _ComposerState({
    this.editingGameId,
    this.expectedUpdatedAt,
    this.sports = const [],
    this.sportsLoaded = false,
    this.sportId,
    this.sportNameEn,
    this.sportEmoji,
    this.sportColorCode,
    this.variantId,
    this.variantKey,
    this.variantNameEn,
    this.variantNameAr,
    this.requiredPlayers,
    this.selectedDate,
    this.selectedTime,
    this.durationMinutes = 60,
    this.venueSpaceId,
    this.venueName,
    this.venueSpaceName,
    this.venueNameAr,
    this.venueSpaceNameAr,
    this.venueGeoLocationId,
    this.venueAreaId,
    this.venueJoiningRule,
    this.repeat = GameRepeat.none,
    this.repeatEnd,
    this.repeatSwitchedOffForPrice = false,
    this.joinPolicy = 'open',
    this.listingVisibility = 'public',
    this.allowWaitlist = false,
    this.allowSpectators = false,
    this.title,
    this.description,
    this.skillLevel,
    this.minSkill,
    this.maxSkill,
    this.minPlayers,
    this.maxPlayers,
    this.priceText = '',
    this.priceError = false,
    this.isSubmitting = false,
    this.error,
  });

  /// Non-null when the composer edits an existing game instead of creating.
  final String? editingGameId;

  /// Edit mode: the game's `updated_at` exactly as read (`v_game_card`, which
  /// carries `events.updated_at`), sent back as `p_expected_updated_at` so
  /// `rpc_update_game` refuses a save over a newer edit (KAN-935). Kept as the
  /// server's string so no precision is lost.
  final String? expectedUpdatedAt;

  /// Sport rows loaded from `public.sports`. Cached in state so chip
  /// rendering is reactive without a separate FutureProvider.
  final List<Map<String, dynamic>> sports;
  final bool sportsLoaded;

  final String? sportId;
  final String? sportNameEn;
  final String? sportEmoji;
  final String? sportColorCode;
  final String? variantId;

  /// `sport_variants.variant_key` — matched with `venue_spaces.sport_variant_keys`.
  final String? variantKey;
  final String? variantNameEn;

  /// The Arabic names, for display only; null when the database has none.
  final String? variantNameAr;
  final int? requiredPlayers;
  final DateTime? selectedDate;
  final TimeOfDay? selectedTime;
  final int durationMinutes;
  final String? venueSpaceId;
  final String? venueName;
  final String? venueSpaceName;
  final String? venueNameAr;
  final String? venueSpaceNameAr;

  /// The chosen venue's own place (KAN-697): where a series is created.
  final String? venueGeoLocationId;
  final String? venueAreaId;

  /// KAN-934: the chosen space's `venue_spaces.joining_rule` ('paid' / 'free').
  /// At a paid space the price must be above 0.
  final String? venueJoiningRule;

  /// KAN-697: how the game repeats, and the optional last date of the series.
  final GameRepeat repeat;
  final DateTime? repeatEnd;

  /// Shown once Repeat was turned off because the price became non-zero.
  final bool repeatSwitchedOffForPrice;
  final String joinPolicy;
  final String listingVisibility;
  final bool allowWaitlist;
  final bool allowSpectators;
  final String? title;
  final String? description;
  final String? skillLevel;
  final int? minSkill;
  final int? maxSkill;
  final int? minPlayers;
  final int? maxPlayers;

  /// What the host typed in the price field (AED per player). Required: the
  /// game cannot be created or saved without a value, 0 meaning free.
  final String priceText;

  /// Shown once a submit was refused for a missing / invalid price.
  final bool priceError;
  final bool isSubmitting;
  final GameComposerError? error;

  bool get isEditing => editingGameId != null;

  /// The typed price, or null when empty / not a non-negative number.
  double? get priceAed {
    final v = double.tryParse(priceText.trim().replaceAll(',', '.'));
    return v == null || v.isNaN || v.isInfinite || v < 0 ? null : v;
  }

  /// A paid game cannot repeat (epic KAN-692 v1).
  bool get isPaid => (priceAed ?? 0) > 0;

  bool get isRepeating => repeat != GameRepeat.none;

  /// KAN-934 (rule decided): a paid space takes a price above 0.
  bool get freePriceAtPaidSpace =>
      venueJoiningRule == 'paid' && priceAed != null && priceAed! <= 0;

  bool get canSubmit =>
      sportId != null &&
      // A save never sends the format, so a game whose format was deleted
      // (KAN-1149) can still be edited.
      (variantId != null || isEditing) &&
      selectedDate != null &&
      selectedTime != null &&
      !isSubmitting;

  _ComposerState copyWith({
    String? editingGameId,
    String? expectedUpdatedAt,
    List<Map<String, dynamic>>? sports,
    bool? sportsLoaded,
    String? sportId,
    String? sportNameEn,
    String? sportEmoji,
    String? sportColorCode,
    String? variantId,
    String? variantKey,
    String? variantNameEn,
    String? variantNameAr,
    int? requiredPlayers,
    DateTime? selectedDate,
    TimeOfDay? selectedTime,
    int? durationMinutes,
    String? venueSpaceId,
    String? venueName,
    String? venueSpaceName,
    String? venueNameAr,
    String? venueSpaceNameAr,
    String? venueGeoLocationId,
    String? venueAreaId,
    String? venueJoiningRule,
    GameRepeat? repeat,
    DateTime? repeatEnd,
    bool? repeatSwitchedOffForPrice,
    String? joinPolicy,
    String? listingVisibility,
    bool? allowWaitlist,
    bool? allowSpectators,
    String? title,
    String? description,
    String? skillLevel,
    int? minSkill,
    int? maxSkill,
    int? minPlayers,
    int? maxPlayers,
    String? priceText,
    bool? priceError,
    bool? isSubmitting,
    GameComposerError? error,
    bool clearError = false,
    bool clearVenue = false,
    bool clearRepeatEnd = false,
    bool clearVariant = false,
    bool clearSkill = false,
    bool clearPlayers = false,
  }) {
    return _ComposerState(
      editingGameId: editingGameId ?? this.editingGameId,
      expectedUpdatedAt: expectedUpdatedAt ?? this.expectedUpdatedAt,
      sports: sports ?? this.sports,
      sportsLoaded: sportsLoaded ?? this.sportsLoaded,
      sportId: sportId ?? this.sportId,
      sportNameEn: sportNameEn ?? this.sportNameEn,
      sportEmoji: sportEmoji ?? this.sportEmoji,
      sportColorCode: sportColorCode ?? this.sportColorCode,
      variantId: clearVariant ? null : variantId ?? this.variantId,
      variantKey: clearVariant ? null : variantKey ?? this.variantKey,
      variantNameEn: clearVariant ? null : variantNameEn ?? this.variantNameEn,
      variantNameAr: clearVariant ? null : variantNameAr ?? this.variantNameAr,
      requiredPlayers: clearVariant
          ? null
          : requiredPlayers ?? this.requiredPlayers,
      selectedDate: selectedDate ?? this.selectedDate,
      selectedTime: selectedTime ?? this.selectedTime,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      venueSpaceId: clearVenue ? null : venueSpaceId ?? this.venueSpaceId,
      venueName: clearVenue ? null : venueName ?? this.venueName,
      venueSpaceName: clearVenue ? null : venueSpaceName ?? this.venueSpaceName,
      venueNameAr: clearVenue ? null : venueNameAr ?? this.venueNameAr,
      venueSpaceNameAr: clearVenue
          ? null
          : venueSpaceNameAr ?? this.venueSpaceNameAr,
      venueGeoLocationId: clearVenue
          ? null
          : venueGeoLocationId ?? this.venueGeoLocationId,
      venueAreaId: clearVenue ? null : venueAreaId ?? this.venueAreaId,
      venueJoiningRule: clearVenue
          ? null
          : venueJoiningRule ?? this.venueJoiningRule,
      repeat: repeat ?? this.repeat,
      repeatEnd: clearRepeatEnd ? null : repeatEnd ?? this.repeatEnd,
      repeatSwitchedOffForPrice:
          repeatSwitchedOffForPrice ?? this.repeatSwitchedOffForPrice,
      joinPolicy: joinPolicy ?? this.joinPolicy,
      listingVisibility: listingVisibility ?? this.listingVisibility,
      allowWaitlist: allowWaitlist ?? this.allowWaitlist,
      allowSpectators: allowSpectators ?? this.allowSpectators,
      title: title ?? this.title,
      description: description ?? this.description,
      skillLevel: clearSkill ? null : skillLevel ?? this.skillLevel,
      minSkill: clearSkill ? null : minSkill ?? this.minSkill,
      maxSkill: clearSkill ? null : maxSkill ?? this.maxSkill,
      minPlayers: clearPlayers ? null : minPlayers ?? this.minPlayers,
      maxPlayers: clearPlayers ? null : maxPlayers ?? this.maxPlayers,
      priceText: priceText ?? this.priceText,
      priceError: priceError ?? this.priceError,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      error: clearError ? null : error ?? this.error,
    );
  }
}

// ─── Notifier ─────────────────────────────────────────────────────────────────

class _ComposerNotifier extends StateNotifier<_ComposerState> {
  _ComposerNotifier() : super(const _ComposerState());

  /// KAN-612: the request id whose attempt already used a creation-cooldown
  /// slot. A retry of the same attempt does not use a second one.
  String? _cooldownRequestId;

  final _db = Supabase.instance.client;

  // Variant + venue caches live on the notifier (only read by picker sheets).
  List<Map<String, dynamic>> _variants = [];
  // Every active space of the sport, whatever format it carries.
  List<Map<String, dynamic>> _sportSpaces = [];
  bool _spacesFailed = false;

  List<Map<String, dynamic>> get variants => _variants;

  /// The spaces the venue sheet lists for the chosen format.
  List<Map<String, dynamic>> get venueSpaces {
    final key = state.variantKey;
    return key == null ? const [] : spacesForFormat(_sportSpaces, key);
  }

  /// True when the last read of the spaces failed (not the same as none).
  bool get venueSpacesFailed => _spacesFailed;

  Future<void> ensureSports() async {
    if (state.sportsLoaded) return;
    try {
      final rows = await _db
          .from(SupabaseConfig.sportsTable)
          .select('id, sport_key, name_en, name_ar, emoji, color_code')
          .eq('is_active', true)
          .eq('is_challenge_sport', true)
          .order('name_en');
      state = state.copyWith(
        sports: List<Map<String, dynamic>>.from(rows as List),
        sportsLoaded: true,
      );
    } catch (_) {
      state = state.copyWith(sportsLoaded: true);
    }
  }

  /// Prefills the composer from an existing game (edit mode). Reads the same
  /// `v_game_card` view the detail screen uses — the raw `games` table is not
  /// client-readable (RLS with no policies).
  Future<void> initForEdit(String gameId) async {
    await ensureSports();
    try {
      final row = await _db
          .from(SupabaseConfig.vGameCardTable)
          .select()
          .eq('id', gameId)
          .single();

      final rules = (row['rules'] as Map?)?.cast<String, dynamic>() ?? const {};
      // KAN-927: timestamptz -> viewer-local; submit sends the UTC instant.
      final startAt = parseInstantLocal(row['start_at'])!;
      final endAt = parseInstantLocal(row['end_at'])!;
      final duration =
          rules['duration_minutes'] as int? ??
          endAt.difference(startAt).inMinutes;

      // Emoji/colour aren't on the view — resolve from the loaded sports.
      final sport = state.sports.firstWhere(
        (s) => s['id'] == row['sport_id'],
        orElse: () => const <String, dynamic>{},
      );

      final minSkill = row['min_skill'] as int?;
      final maxSkill = row['max_skill'] as int?;
      final title = (row['title'] as String?)?.trim();

      state = state.copyWith(
        editingGameId: gameId,
        expectedUpdatedAt: row['updated_at'] as String?,
        sportId: row['sport_id'] as String?,
        sportNameEn: row['sport_name_en'] as String?,
        sportEmoji: sport['emoji'] as String?,
        sportColorCode: sport['color_code'] as String?,
        variantId: row['sport_variant_id'] as String?,
        variantKey: row['variant_key'] as String?,
        variantNameEn: row['variant_name_en'] as String?,
        variantNameAr: row['variant_name_ar'] as String?,
        requiredPlayers: row['required_players'] as int?,
        selectedDate: DateTime(startAt.year, startAt.month, startAt.day),
        selectedTime: TimeOfDay(hour: startAt.hour, minute: startAt.minute),
        durationMinutes: duration,
        venueSpaceId: row['venue_space_id'] as String?,
        venueName: row['venue_name'] as String?,
        venueSpaceName: row['venue_space_name'] as String?,
        joinPolicy: row['join_policy'] as String? ?? 'open',
        listingVisibility: row['listing_visibility'] as String? ?? 'public',
        allowWaitlist: row['allows_waitlist'] as bool? ?? false,
        allowSpectators: row['allow_spectators'] as bool? ?? false,
        title: (title == null || title.isEmpty) ? null : title,
        description: rules['notes'] as String?,
        minSkill: minSkill,
        maxSkill: maxSkill,
        skillLevel: _skillLabelFor(minSkill, maxSkill),
        // Create mirrors these into rules; capacity is the fallback for
        // games created before max_players was stored there.
        minPlayers: rules['min_players'] as int?,
        maxPlayers: rules['max_players'] as int? ?? row['capacity'] as int?,
        priceText: _priceTextFor(row['price_aed'] as num?),
      );

      // Warm the picker caches so format/venue sheets open populated.
      await loadVariants(row['sport_id'] as String);
      await loadVenueSpaces();
      // The view carries no Arabic venue or space name: take them from the
      // loaded space the game is booked on (display only).
      for (final sp in _sportSpaces) {
        if (sp['id'] != state.venueSpaceId) continue;
        final venue = sp['venue'] as Map<String, dynamic>? ?? const {};
        state = state.copyWith(
          venueNameAr: venue['name_ar'] as String?,
          venueSpaceNameAr: sp['name_ar'] as String?,
          venueJoiningRule: sp['joining_rule'] as String?,
        );
        break;
      }
    } catch (_) {
      state = state.copyWith(
        error: const GameComposerError(GameComposerErrorCode.loadFailed),
      );
    }
  }

  /// Reverse of [selectSkillLevel]'s (min, max) mapping.
  String? _skillLabelFor(int? min, int? max) => switch ((min, max)) {
    (1, 3) => 'Beginner',
    (4, 6) => 'Intermediate',
    // (7, 10) is what the picker writes; (7, 8) and (9, 10) are the old
    // Advanced and Pro rows, which open as Advanced.
    (7, 10) || (7, 8) || (9, 10) => 'Advanced',
    _ => null,
  };

  Future<void> loadVariants(String sportId) async {
    try {
      final rows = await _db
          .from(SupabaseConfig.sportVariantsTable)
          .select(
            'id, variant_key, name_en, name_ar, required_players, players_per_side',
          )
          .eq('sport_id', sportId)
          .eq('is_active', true)
          .order('name_en');
      _variants = formatsBySize(List<Map<String, dynamic>>.from(rows as List));
    } catch (_) {
      _variants = [];
    }
  }

  /// Loads the sport's active venue spaces; [venueSpaces] picks the ones for
  /// the chosen format. `venue_spaces` has no `sport_variant_id`: a space
  /// names its formats in `sport_variant_keys` (text[] of `variant_key`).
  Future<void> loadVenueSpaces() async {
    final sportId = state.sportId;
    _spacesFailed = false;
    if (sportId == null || state.variantKey == null) {
      _sportSpaces = [];
      return;
    }
    try {
      final rows = await _db
          .from(SupabaseConfig.venueSpacesTable)
          .select(
            'id, name_en, name_ar, sport_id, sport_variant_keys, joining_rule, '
            'venue:venues(id, name_en, name_ar, area, geo_location_id, area_id)',
          )
          .eq('sport_id', sportId)
          .eq('is_active', true);
      _sportSpaces = List<Map<String, dynamic>>.from(rows as List);
    } catch (_) {
      _sportSpaces = [];
      _spacesFailed = true;
    }
  }

  void selectSport(Map<String, dynamic> sport) {
    state = state.copyWith(
      sportId: sport['id'] as String,
      sportNameEn: sport['name_en'] as String,
      sportEmoji: sport['emoji'] as String?,
      sportColorCode: sport['color_code'] as String?,
      clearVariant: true,
      clearVenue: true,
      clearPlayers: true,
    );
    loadVariants(sport['id'] as String);
  }

  void selectVariant(Map<String, dynamic> variant) {
    final required = variant['required_players'] as int?;
    state = state.copyWith(
      variantId: variant['id'] as String,
      variantKey: variant['variant_key'] as String?,
      variantNameEn: variant['name_en'] as String,
      variantNameAr: variant['name_ar'] as String?,
      requiredPlayers: required,
      // Default min/max to the variant's `required_players` so the row reads
      // out something immediately; user can still tap to override.
      minPlayers: required,
      maxPlayers: required,
      clearVenue: true,
    );
    loadVenueSpaces();
  }

  void selectDate(DateTime date) {
    final end = state.repeatEnd;
    // An end date that is no longer after the first game is dropped.
    final dropEnd = end != null && !seriesEndIsValid(date, end);
    state = state.copyWith(selectedDate: date, clearRepeatEnd: dropEnd);
  }

  void selectTime(TimeOfDay time) => state = state.copyWith(selectedTime: time);
  void setDuration(int minutes) =>
      state = state.copyWith(durationMinutes: minutes);

  void selectVenueSpace(Map<String, dynamic> space) {
    final venue = space['venue'] as Map<String, dynamic>? ?? {};
    state = state.copyWith(
      venueSpaceId: space['id'] as String,
      venueName: venue['name_en'] as String?,
      venueSpaceName: space['name_en'] as String?,
      venueNameAr: venue['name_ar'] as String?,
      venueSpaceNameAr: space['name_ar'] as String?,
      venueGeoLocationId: venue['geo_location_id'] as String?,
      venueAreaId: venue['area_id'] as String?,
      venueJoiningRule: space['joining_rule'] as String?,
    );
  }

  void clearVenue() => state = state.copyWith(clearVenue: true);

  void setJoinPolicy(String policy) =>
      state = state.copyWith(joinPolicy: policy);
  void setVisibility(String v) => state = state.copyWith(listingVisibility: v);
  void toggleWaitlist() =>
      state = state.copyWith(allowWaitlist: !state.allowWaitlist);
  void toggleSpectators() =>
      state = state.copyWith(allowSpectators: !state.allowSpectators);
  void setTitle(String v) =>
      state = state.copyWith(title: v.isEmpty ? null : v);
  void setDescription(String v) =>
      state = state.copyWith(description: v.isEmpty ? null : v);

  void selectSkillLevel(String level) {
    final (min, max) = switch (level) {
      'Beginner' => (1, 3),
      'Intermediate' => (4, 6),
      'Advanced' => (7, 10),
      _ => (1, 10),
    };
    state = state.copyWith(skillLevel: level, minSkill: min, maxSkill: max);
  }

  void clearSkill() => state = state.copyWith(clearSkill: true);

  /// A stored price as the field shows it: `50`, `12.5`; empty when never set.
  static String _priceTextFor(num? v) {
    if (v == null) return '';
    final d = v.toDouble();
    return d == d.roundToDouble() ? d.round().toString() : d.toString();
  }

  /// Live check: an emptied or non-numeric price shows its error at once.
  void setPriceText(String v) {
    final next = state.copyWith(priceText: v);
    // KAN-697: a paid game cannot repeat, so Repeat turns itself off.
    final dropRepeat = next.isPaid && next.isRepeating;
    final clearPaidSpace =
        next.error?.code == GameComposerErrorCode.paidSpacePrice &&
        !next.freePriceAtPaidSpace;
    state = next.copyWith(
      clearError: clearPaidSpace,
      priceError: next.priceAed == null,
      repeat: dropRepeat ? GameRepeat.none : null,
      clearRepeatEnd: dropRepeat,
      repeatSwitchedOffForPrice: dropRepeat ? true : null,
    );
  }

  /// False (and the field shows its error) while the price is missing.
  bool validatePrice() {
    if (state.priceAed == null) {
      state = state.copyWith(priceError: true);
      return false;
    }
    if (state.freePriceAtPaidSpace) {
      state = state.copyWith(
        error: const GameComposerError(GameComposerErrorCode.paidSpacePrice),
      );
      return false;
    }
    return true;
  }

  void setRepeat(GameRepeat v) {
    if (v != GameRepeat.none && state.isPaid) return;
    state = state.copyWith(
      repeat: v,
      clearRepeatEnd: v == GameRepeat.none,
      repeatSwitchedOffForPrice: false,
      clearError: true,
    );
  }

  /// A null [v] removes the end date. An end date that is not after the first
  /// game is refused by the picker, so it never reaches the state.
  void setRepeatEnd(DateTime? v) => state = v == null
      ? state.copyWith(clearRepeatEnd: true)
      : state.copyWith(repeatEnd: v);

  void setMinPlayers(int v) => state = state.copyWith(minPlayers: v);
  void setMaxPlayers(int v) => state = state.copyWith(maxPlayers: v);
  void clearPlayers() => state = state.copyWith(clearPlayers: true);

  /// [requestId] is the create attempt's client request id (KAN-612); it is
  /// sent to `rpc_create_game` so a retry never makes a second game. Saving
  /// an edit sends none.
  ///
  /// [profileLocation] is read only for a repeating game with no usable venue
  /// place: the signed-in profile's saved location (KAN-697).
  Future<bool> submit({
    String? requestId,
    Future<SeriesLocation?> Function()? profileLocation,
    String actorType = 'player',
  }) async {
    if (!state.canSubmit) return false;
    state = state.copyWith(isSubmitting: true, clearError: true);

    try {
      // KAN-697: resolve the series place before anything is spent or sent.
      // Neither a venue nor a saved location: nothing is invented, the RPC is
      // not called and the form says what to do.
      SeriesLocation? seriesPlace;
      if (!state.isEditing && state.isRepeating) {
        seriesPlace = resolveSeriesLocation(
          venueGeoLocationId: state.venueGeoLocationId,
          venueAreaId: state.venueAreaId,
        );
        seriesPlace ??= await profileLocation?.call();
        if (seriesPlace == null) {
          state = state.copyWith(
            isSubmitting: false,
            error: const GameComposerError(
              GameComposerErrorCode.seriesLocationRequired,
            ),
          );
          return false;
        }
      }

      // Creation cooldown only — editing your own game is not rate-limited.
      if (!state.isEditing &&
          !(requestId != null && requestId == _cooldownRequestId)) {
        final moderation = ModerationService();
        final cooldown = await moderation.checkAndBumpCooldown(
          'game.create',
          windowSeconds: 86400,
          limitCount: 5,
        );
        if (!cooldown.allowed) {
          state = state.copyWith(
            isSubmitting: false,
            error: GameComposerError(
              GameComposerErrorCode.dailyLimit,
              resetAt: cooldown.resetAt,
            ),
          );
          return false;
        }
        _cooldownRequestId = requestId;
      }

      final date = state.selectedDate!;
      final t = state.selectedTime!;
      final startAt = DateTime(
        date.year,
        date.month,
        date.day,
        t.hour,
        t.minute,
      );
      final endAt = startAt.add(Duration(minutes: state.durationMinutes));

      final rules = <String, dynamic>{
        'duration_minutes': state.durationMinutes,
        if (state.description != null && state.description!.isNotEmpty)
          'notes': state.description,
      };

      if (state.isEditing) {
        final params = <String, dynamic>{
          'p_game_id': state.editingGameId!,
          // KAN-935: the stale-update guard (KAN-862 P4 overload).
          if (state.expectedUpdatedAt != null)
            'p_expected_updated_at': state.expectedUpdatedAt,
          'p_start_at': toWireInstant(startAt),
          'p_end_at': toWireInstant(endAt),
          'p_listing_visibility': state.listingVisibility,
          'p_join_policy': state.joinPolicy,
          'p_allow_spectators': state.allowSpectators,
          'p_allows_waitlist': state.allowWaitlist,
          'p_rules': rules,
          if (state.title != null && state.title!.isNotEmpty)
            'p_title': state.title,
          if (state.venueSpaceId != null)
            'p_venue_space_id': state.venueSpaceId
          else
            'p_clear_venue': true,
          if (state.minSkill != null) 'p_min_skill': state.minSkill,
          if (state.maxSkill != null) 'p_max_skill': state.maxSkill,
          if (state.minSkill == null && state.maxSkill == null)
            'p_clear_skill': true,
          if (state.minPlayers != null) 'p_min_players': state.minPlayers,
          if (state.maxPlayers != null) 'p_max_players': state.maxPlayers,
          'p_price_aed': state.priceAed,
        };

        await _db.rpc(SupabaseConfig.rpcUpdateGameFn, params: params);
        state = state.copyWith(isSubmitting: false);
        return true;
      }

      if (seriesPlace != null) {
        final capacity = state.maxPlayers ?? state.requiredPlayers;
        if (capacity == null) {
          state = state.copyWith(
            isSubmitting: false,
            error: const GameComposerError(
              GameComposerErrorCode.playerCountMin,
            ),
          );
          return false;
        }
        final end = state.repeatEnd;
        String two(int n) => n.toString().padLeft(2, '0');
        String ymd(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';
        await _db.rpc(
          SupabaseConfig.rpcCreateGameSeriesFn,
          params: <String, dynamic>{
            'p_actor_type': actorType,
            'p_sport_id': state.sportId!,
            'p_sport_variant_id': state.variantId!,
            'p_geo_location_id': seriesPlace.geoLocationId,
            'p_area_id': seriesPlace.areaId,
            'p_starts_on': ymd(date),
            'p_start_time_local': '${two(t.hour)}:${two(t.minute)}:00',
            'p_duration_minutes': state.durationMinutes,
            'p_timezone': SupabaseConfig.defaultSeriesTimezone,
            'p_frequency': state.repeat.rpcFrequency!,
            'p_capacity': capacity,
            if (state.title != null && state.title!.isNotEmpty)
              'p_title': state.title,
            if (state.venueSpaceId != null)
              'p_venue_space_id': state.venueSpaceId,
            if (end != null) 'p_ends_on': ymd(end),
            'p_listing_visibility': state.listingVisibility,
            'p_join_policy': state.joinPolicy,
            'p_price_aed': 0,
          },
        );
        state = state.copyWith(isSubmitting: false);
        return true;
      }

      final params = <String, dynamic>{
        'p_actor_type': actorType,
        'p_sport_id': state.sportId!,
        'p_sport_variant_id': state.variantId!,
        'p_start_at': toWireInstant(startAt),
        'p_end_at': toWireInstant(endAt),
        'p_bench_slots': 0,
        'p_listing_visibility': state.listingVisibility,
        'p_join_policy': state.joinPolicy,
        'p_allow_spectators': state.allowSpectators,
        'p_allows_waitlist': state.allowWaitlist,
        'p_rules': rules,
        if (state.title != null && state.title!.isNotEmpty)
          'p_title': state.title,
        if (state.venueSpaceId != null) 'p_venue_space_id': state.venueSpaceId,
        if (state.minSkill != null) 'p_min_skill': state.minSkill,
        if (state.maxSkill != null) 'p_max_skill': state.maxSkill,
        // Editable Min/Max players — only sent when set. Back-end follow-up:
        // extend rpc_create_game to accept p_min_players / p_max_players.
        if (state.minPlayers != null) 'p_min_players': state.minPlayers,
        if (state.maxPlayers != null) 'p_max_players': state.maxPlayers,
        'p_price_aed': state.priceAed,
        if (requestId != null) 'p_request_id': requestId,
      };

      final created = await _db.rpc(
        SupabaseConfig.rpcCreateGameFn,
        params: params,
      );
      // Launch event: this composer is the app's create path, so the event
      // is sent here, once, after the create RPC succeeded.
      unawaited(
        const AnalyticsService().trackGameCreated(
          gameId: created?.toString() ?? '',
          sportType: (state.sportNameEn ?? state.sportId ?? 'unknown')
              .toLowerCase(),
          playerCount: state.requiredPlayers ?? 0,
          price: state.priceAed,
          venueType: state.venueSpaceId != null ? 'venue' : 'unspecified',
          duration: '${state.durationMinutes}m',
        ),
      );
      state = state.copyWith(isSubmitting: false);
      return true;
    } on PostgrestException catch (e) {
      final msg = GameComposerError.fromServer(e.message);
      if (state.isEditing && msg.code == GameComposerErrorCode.staleUpdate) {
        // KAN-935: someone saved first. Reload the current values from a
        // clean form (so a field they cleared stays cleared), then say why.
        final gameId = state.editingGameId!;
        state = _ComposerState(
          sports: state.sports,
          sportsLoaded: state.sportsLoaded,
        );
        await initForEdit(gameId);
        state = state.copyWith(isSubmitting: false, error: msg);
        return false;
      }
      final sportId = state.sportId;
      if (!state.isEditing &&
          sportId != null &&
          msg.code == GameComposerErrorCode.invalidFormat) {
        // KAN-1149: the format was closed or deleted while the form was open.
        // Drop it and read the list again, so the picker offers live ones.
        await loadVariants(sportId);
        state = state.copyWith(
          clearVariant: true,
          clearVenue: true,
          clearPlayers: true,
        );
      }
      state = state.copyWith(isSubmitting: false, error: msg);
      return false;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        error: GameComposerError(
          GameComposerErrorCode.unknown,
          raw: e.toString().replaceFirst('Exception: ', ''),
        ),
      );
      return false;
    }
  }
}

final _gameComposerProvider =
    StateNotifierProvider.autoDispose<_ComposerNotifier, _ComposerState>(
      (_) => _ComposerNotifier(),
    );

// ─── Screen ───────────────────────────────────────────────────────────────────

class GameComposerScreen extends ConsumerStatefulWidget {
  const GameComposerScreen({
    super.key,
    this.editGameId,
    this.requestId,
    this.initialSportId,
  });

  /// KAN-622: a sport to preselect when creating (the Sport Overview page's
  /// Create game). Ignored when editing, or when the sport is not one the
  /// composer offers.
  final String? initialSportId;

  /// KAN-618: the holder of this create attempt's request id. A test passes
  /// its own to read the id; by default the screen makes one.
  final CreateRequestId? requestId;

  /// When set, the composer opens prefilled and saves changes to this game
  /// instead of creating a new one. Sport & format are locked in edit mode.
  final String? editGameId;

  @override
  ConsumerState<GameComposerScreen> createState() => _GameComposerScreenState();
}

class _GameComposerScreenState extends ConsumerState<GameComposerScreen> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _priceController = TextEditingController();

  /// The Repeat panel is open (KAN-697).
  bool _repeatOpen = false;

  /// KAN-618: one request id per create attempt. It is kept across failed
  /// retries and cleared on success, on a form edit and when the drawer
  /// closes. Sent to `rpc_create_game` (KAN-612). Saving an edit of an
  /// existing game is not a create and takes none.
  late final CreateRequestId _requestId = widget.requestId ?? CreateRequestId();

  bool get _isEditing => widget.editGameId != null;

  /// The game being edited is loaded into the form; a new one starts empty.
  late bool _seeded = !_isEditing;

  /// Opened with a sport (Step 0, a sport page) that is now selected.
  bool _sportFromStep0(_ComposerState s) =>
      !_isEditing &&
      widget.initialSportId != null &&
      s.sportId == widget.initialSportId;

  @override
  void initState() {
    super.initState();
    ref.listenManual(_gameComposerProvider, (prev, next) {
      if (prev == null || next.isSubmitting || prev.isSubmitting) return;
      if (!listEquals(_formOf(prev), _formOf(next))) _requestId.clear();
    });
    if (_isEditing) {
      Future.microtask(() async {
        await ref
            .read(_gameComposerProvider.notifier)
            .initForEdit(widget.editGameId!);
        if (!mounted) return;
        final s = ref.read(_gameComposerProvider);
        _titleController.text = s.title ?? '';
        _descController.text = s.description ?? '';
        _priceController.text = s.priceText;
        setState(() => _seeded = true);
      });
    } else {
      // Kick off sport load so the chips appear as soon as the drawer opens.
      Future.microtask(() async {
        final notifier = ref.read(_gameComposerProvider.notifier);
        await notifier.ensureSports();
        final id = widget.initialSportId;
        if (!mounted || id == null) return;
        final s = ref.read(_gameComposerProvider);
        if (s.sportId != null) return;
        for (final sport in s.sports) {
          if (sport['id'] == id) {
            notifier.selectSport(sport);
            break;
          }
        }
      });
    }
  }

  @override
  void dispose() {
    _requestId.clear();
    _titleController.dispose();
    _descController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  /// The fields the user edits. A change in any of them, while no request is
  /// in flight, ends the current attempt, so the next Create gets a new id
  /// even when the old value is put back.
  static List<Object?> _formOf(dynamic s) => <Object?>[
    s.sportId,
    s.variantId,
    s.selectedDate,
    s.selectedTime,
    s.durationMinutes,
    s.venueSpaceId,
    s.joinPolicy,
    s.listingVisibility,
    s.allowWaitlist,
    s.allowSpectators,
    s.title,
    s.description,
    s.minSkill,
    s.maxSkill,
    s.minPlayers,
    s.maxPlayers,
    s.priceText,
  ];

  /// What the host has put in; the sport may be preselected, so it is left out.
  List<Object?> _typed() {
    final s = ref.read(_gameComposerProvider);
    return <Object?>[..._formOf(s).skip(1), s.repeat, s.repeatEnd];
  }

  /// The signed-in profile's saved place for a series (KAN-697): the primary
  /// one, else the newest, that carries both ids. Read-only.
  Future<SeriesLocation?> _profileSeriesLocation() async {
    final result = await ref
        .read(profileLocationRepositoryProvider)
        .getLocations();
    return result.fold((_) => null, (list) {
      final ordered = [...list.where((e) => e.isPrimary), ...list];
      for (final loc in ordered) {
        final place = resolveSeriesLocation(
          profileGeoLocationId: loc.geoLocationId,
          profileAreaId: loc.areaId,
        );
        if (place != null) return place;
      }
      return null;
    });
  }

  Future<void> _submit() async {
    // KAN-618: a second tap while one is in flight is dropped, so two taps
    // make one submission and one id.
    if (ref.read(_gameComposerProvider).isSubmitting) return;
    // KAN-612: creating offline is refused up front. Nothing is sent, no id
    // is made and the form stays exactly as typed.
    if (!_isEditing &&
        ref.read(connectivityProvider) == ConnectionStatus.offline) {
      DabblerToastProvider.of(context).show(
        DabblerToastSpec(
          message: AppLocalizations.of(context).offline_create_refused,
          tone: DabblerToastTone.error,
        ),
      );
      return;
    }
    if (!ref.read(_gameComposerProvider.notifier).validatePrice()) {
      final err = ref.read(_gameComposerProvider).error;
      if (err != null) {
        DabblerToastProvider.of(context).show(
          DabblerToastSpec(
            message: _errorText(context, err),
            tone: DabblerToastTone.error,
          ),
        );
      }
      return;
    }
    final requestId = _isEditing ? null : _requestId.begin();
    final ok = await ref
        .read(_gameComposerProvider.notifier)
        .submit(
          requestId: requestId,
          profileLocation: _profileSeriesLocation,
          actorType: gameComposerActorFor(ref.read(activePersonaProvider)),
        );
    if (ok && !_isEditing) {
      _requestId.clear();
    }
    if (!mounted) return;
    if (ok) {
      closeComposerRoute<bool>(context, true);
    } else {
      final err = ref.read(_gameComposerProvider).error;
      DabblerToastProvider.of(context).show(
        DabblerToastSpec(
          message: err != null
              ? _errorText(context, err)
              : (_isEditing
                    ? AppLocalizations.of(context).game_save_failed
                    : AppLocalizations.of(context).game_create_failed),
          tone: DabblerToastTone.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_gameComposerProvider);
    final notifier = ref.read(_gameComposerProvider.notifier);
    final l = AppLocalizations.of(context);
    final shownMin = state.minPlayers ?? state.requiredPlayers ?? 2;
    final shownMax = state.maxPlayers ?? state.requiredPlayers ?? 10;

    // The Create game frame's scroller (`Home Feed.dc.html:934-1061`): one
    // column, `gap:12px`; the DS sheet supplies the 18 gutters and the 18 at
    // the foot, the header is the sheet's sticky title row.
    //
    // KAN-473: the sub-sheets open from inside the composer frame scope, so
    // [showGamePickSheet] draws the design's pick-sheet frame (header
    // hairline, framed search, brand-ink chosen rows); the body below uses no
    // frame-aware kit widget, so it is unchanged.
    return UnsavedInput(
      ready: _seeded,
      values: _typed,
      child: ComposerFrameScope(
        child: Builder(
          builder: (context) => DabblerSheetBody(
            children: <Widget>[
              // KAN-1091: a sport chosen on Step 0 is not asked again; the
              // picker stays for an entry that brought no sport (or one the
              // composer does not offer).
              // KAN-1091 QA (D1): the chosen sport, with Change back to Step 0.
              if (_sportFromStep0(state))
                _ChosenSportSummary(
                  state: state,
                  onChange: () =>
                      changeSportFromComposer(context, state.sportId),
                ),
              if (!_sportFromStep0(state)) ...<Widget>[
                GameSectionLabel(l.game_sport, first: true),
                // Sport is locked in edit mode — capacity and the roster derive
                // from the sport/format chosen at creation.
                DabblerInert(
                  inert: _isEditing,
                  child: _SportTiles(
                    sports: state.sports,
                    loaded: state.sportsLoaded,
                    selectedSportId: state.sportId,
                    onSelect: notifier.selectSport,
                  ),
                ),
              ],
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  DabblerComposerRow(
                    icon: 'grid-2',
                    title: l.game_format,
                    subtitle: l.game_format_sub,
                    // Locked until a sport is picked (`formatLabel`, `:3413`), and
                    // in edit mode.
                    trailing: GameSelectPill(
                      label:
                          _variantLabel(state) ??
                          (state.sportId == null
                              ? l.game_format_locked
                              : l.game_select_format),
                      state: state.sportId == null || _isEditing
                          ? GamePillState.locked
                          : state.variantNameEn == null
                          ? GamePillState.idle
                          : GamePillState.chosen,
                      onTap: () => _openVariantPicker(context),
                    ),
                  ),
                  DabblerComposerRow(
                    icon: 'location',
                    title: l.composer_venue,
                    subtitle: l.game_venue_sub,
                    // A venue SPACE (ruling 4): disabled until a format is picked,
                    // then the venue name in ink.
                    trailing: GameSelectPill(
                      label: _venueLabel(state),
                      state: state.variantId == null
                          ? GamePillState.locked
                          : state.venueSpaceId == null
                          ? GamePillState.idle
                          : GamePillState.chosen,
                      onTap: () => _openVenuePicker(context),
                    ),
                  ),
                  DabblerComposerRow(
                    icon: 'calendar',
                    title: l.game_date_time,
                    subtitle: l.game_date_time_sub,
                    trailing: Wrap(
                      spacing: DabblerSpacing.space2,
                      runSpacing: DabblerSpacing.space2,
                      children: <Widget>[
                        GameSelectPill(
                          label: _formatDateChip(state.selectedDate),
                          state: state.selectedDate == null
                              ? GamePillState.idle
                              : GamePillState.chosen,
                          onTap: () => _pickDate(context),
                        ),
                        GameSelectPill(
                          label: _formatTimeChip(context, state.selectedTime),
                          state: state.selectedTime == null
                              ? GamePillState.idle
                              : GamePillState.chosen,
                          onTap: () => _pickTime(context),
                        ),
                      ],
                    ),
                  ),
                  DabblerComposerRow(
                    icon: 'timer',
                    title: l.game_duration,
                    subtitle: l.game_duration_sub,
                    trailing: GameOptionPills<int>(
                      options: <(int, String)>[
                        for (final m in {30, 60, 120, state.durationMinutes})
                          (m, _formatDurationChip(m)),
                      ],
                      selected: state.durationMinutes,
                      onSelect: notifier.setDuration,
                    ),
                  ),
                  if (FeatureFlags.enableRecurringGames && !_isEditing)
                    ..._repeatRows(context, state, notifier, l),
                ],
              ),
              GameSectionLabel(l.game_join_policy),
              GameOptionPills<String>(
                options: <(String, String)>[
                  ('open', l.game_join_open),
                  ('request', l.game_join_request),
                  ('invite', l.game_join_invite),
                  ('link', l.game_join_link),
                ],
                selected: state.joinPolicy,
                onSelect: notifier.setJoinPolicy,
              ),
              GameSectionLabel(l.game_visibility),
              GameOptionPills<String>(
                options: <(String, String)>[
                  ('public', l.composer_vis_public),
                  ('followers', l.composer_vis_followers),
                  ('private', l.composer_vis_private),
                ],
                selected: state.listingVisibility,
                onSelect: notifier.setVisibility,
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  DabblerComposerRow(
                    icon: 'medal-star',
                    title: l.game_skill_level,
                    subtitle: l.game_skill_sub,
                    // Ruling 5: the 3-level picker, "Any level" while unset.
                    trailing: GameSelectPill(
                      label: _skillText(l, state.skillLevel),
                      trailingIcon: 'arrow-circle-down',
                      state: state.skillLevel == null
                          ? GamePillState.idle
                          : GamePillState.chosen,
                      onTap: () => _openSkillPicker(context),
                    ),
                  ),
                  DabblerComposerRow(
                    icon: 'people',
                    title: l.game_players,
                    subtitle: l.game_players_sub,
                    trailing: Wrap(
                      spacing: DabblerSpacing.space2,
                      runSpacing: DabblerSpacing.space2,
                      children: <Widget>[
                        DabblerStepperPill(
                          value: shownMin,
                          min: 1,
                          max: shownMax,
                          valueLabel: (v) => '${l.game_players_min} $v',
                          decreaseLabel: l.game_fewer_min,
                          increaseLabel: l.game_more_min,
                          onChanged: notifier.setMinPlayers,
                        ),
                        DabblerStepperPill(
                          value: shownMax,
                          min: math.min(shownMin, shownMax),
                          // KAN-1152: a saved maximum above the format's
                          // limit stays, and can only go down.
                          max: math.max(
                            maxPlayersForFormat(state.requiredPlayers),
                            shownMax,
                          ),
                          valueLabel: (v) => '${l.game_players_max} $v',
                          decreaseLabel: l.game_fewer_max,
                          increaseLabel: l.game_more_max,
                          onChanged: notifier.setMaxPlayers,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              // Price (ruling 1, retained from 0f1cce48): required, 0 is free.
              GameSectionLabel(l.game_price),
              GamePriceField(
                controller: _priceController,
                showError: state.priceError,
                onChanged: notifier.setPriceText,
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  DabblerComposerRow(
                    icon: 'people',
                    title: l.game_waitlist,
                    subtitle: l.game_waitlist_sub,
                    trailing: DabblerToggle(
                      checked: state.allowWaitlist,
                      compactHitArea: true,
                      semanticLabel: l.game_waitlist,
                      onChanged: (_) => notifier.toggleWaitlist(),
                    ),
                  ),
                  DabblerComposerRow(
                    icon: 'eye',
                    title: l.game_spectators,
                    subtitle: l.game_spectators_sub,
                    trailing: DabblerToggle(
                      checked: state.allowSpectators,
                      compactHitArea: true,
                      semanticLabel: l.game_spectators,
                      onChanged: (_) => notifier.toggleSpectators(),
                    ),
                  ),
                ],
              ),
              GameSectionLabel(l.game_details),
              DabblerComposerField(
                controller: _titleController,
                placeholder: l.game_title_hint,
                onChanged: notifier.setTitle,
              ),
              DabblerComposerField(
                controller: _descController,
                placeholder: l.game_note_hint,
                multiline: true,
                onChanged: notifier.setDescription,
              ),
              if (state.error != null &&
                  _errorText(context, state.error!).isNotEmpty)
                DabblerBanner(
                  tone: DabblerBannerTone.error,
                  message: _errorText(context, state.error!),
                ),
              // The Create button scrolls at the end of the form (`:1060`).
              DabblerComposerSubmit(
                key: const ValueKey<String>('game-composer-submit'),
                label: _isEditing ? l.game_save_changes : l.game_create,
                enabled: state.canSubmit,
                loading: state.isSubmitting,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Repeat (KAN-697) ──────────────────────────────────────────────────────

  /// The Repeat block: the row with the current value, and the panel it opens
  /// (options, Ends card, hint). A paid game cannot repeat: the row is locked
  /// and says why.
  List<Widget> _repeatRows(
    BuildContext context,
    _ComposerState state,
    _ComposerNotifier notifier,
    AppLocalizations l,
  ) {
    final locale = Localizations.localeOf(context).toString();
    final first = state.selectedDate;
    final String value;
    if (first != null && state.isRepeating) {
      final weekday = DateFormat.EEEE(locale).format(first);
      value = state.repeat == GameRepeat.weekly
          ? l.recurring_summary_weekly(weekday)
          : l.recurring_summary_biweekly(weekday);
    } else {
      value = l.recurring_option_none;
    }
    final end = state.repeatEnd;
    // An open-ended series is capped silently; the card is for a chosen end
    // date that runs into the cap.
    final reached =
        state.isRepeating &&
        end != null &&
        seriesOccurrenceCount(state.repeat, first ?? DateTime.now(), end) >=
            kMaxSeriesOccurrences;
    return <Widget>[
      GameRepeatSection<GameRepeat>(
        label: l.recurring_repeat_label,
        valueText: value,
        open: _repeatOpen,
        onToggle: () => setState(() => _repeatOpen = !_repeatOpen),
        options: <(GameRepeat, String)>[
          (GameRepeat.none, l.recurring_option_none),
          (GameRepeat.weekly, l.recurring_option_weekly),
          (GameRepeat.biweekly, l.recurring_option_biweekly),
        ],
        selected: state.repeat,
        onSelect: notifier.setRepeat,
        endLabel: l.recurring_end_date_label,
        endValue: end == null
            ? l.recurring_end_date_none
            : l.recurring_end_date_value(end),
        onPickEnd: () => _pickRepeatEnd(context),
        hint: l.recurring_limit_hint(kMaxSeriesOccurrences),
        showEnds: state.isRepeating,
        locked: state.isPaid,
        lockedTitle: l.recurring_paid_disabled,
        lockedMessage: l.recurring_paid_free_hint,
        limitReached: reached,
        limitTitle: l.recurring_limit_reached_title,
        limitMessage: l.recurring_limit_reached(kMaxSeriesOccurrences),
        limitAction: l.recurring_end_date_pick,
      ),
      if (state.repeatSwitchedOffForPrice && !state.isPaid)
        DabblerBanner(
          tone: DabblerBannerTone.info,
          message: l.recurring_paid_switched_off,
        ),
    ];
  }

  Future<void> _pickRepeatEnd(BuildContext context) async {
    final l = AppLocalizations.of(context);
    final state = ref.read(_gameComposerProvider);
    final notifier = ref.read(_gameComposerProvider.notifier);
    final start = state.selectedDate ?? DateTime.now();
    final startDay = DateTime(start.year, start.month, start.day);
    // The calendar only offers dates after the first game and no later than
    // the 52nd game, so the date-before-start and the cap can't be picked.
    final firstEnd = startDay.add(const Duration(days: 1));
    final lastEnd = startDay.add(
      Duration(days: state.repeat.intervalDays * (kMaxSeriesOccurrences - 1)),
    );
    final pending = ValueNotifier<DateTime?>(state.repeatEnd);
    final canContinue = ValueNotifier<bool>(pending.value != null);
    pending.addListener(() => canContinue.value = pending.value != null);
    await showGamePickSheet<void>(
      context,
      wide: DabblerSheetWide.menu,
      title: l.recurring_end_date_label,
      subtitle: l.recurring_limit_hint(kMaxSeriesOccurrences),
      secondary: ComposerSheetConfirm(
        label: l.recurring_end_date_none,
        onTap: () {
          notifier.setRepeatEnd(null);
          Navigator.of(context).maybePop();
        },
      ),
      confirm: ComposerSheetConfirm(
        label: l.composer_done,
        enabledWhen: canContinue,
        onTap: () {
          final d = pending.value;
          if (d == null) return;
          notifier.setRepeatEnd(d);
          Navigator.of(context).maybePop();
        },
      ),
      builder: (_) => Padding(
        padding: const EdgeInsetsDirectional.only(top: DabblerSpacing.space8),
        child: ComposerDateSheet(
          first: firstEnd,
          last: lastEnd,
          pending: pending,
        ),
      ),
    );
  }

  // ─── Format helpers ────────────────────────────────────────────────────────

  String _formatDateChip(DateTime? date) {
    if (date == null) return AppLocalizations.of(context).game_date;
    final now = DateTime.now();
    if (date.year == now.year &&
        date.month == now.month &&
        date.day == now.day) {
      return AppLocalizations.of(context).game_today;
    }
    final tomorrow = now.add(const Duration(days: 1));
    if (date.year == tomorrow.year &&
        date.month == tomorrow.month &&
        date.day == tomorrow.day) {
      return AppLocalizations.of(context).game_tomorrow;
    }
    return localeDateChip(context, date);
  }

  String _formatTimeChip(BuildContext context, TimeOfDay? time) {
    if (time == null) return AppLocalizations.of(context).game_time;
    return localeTimeChip(context, time);
  }

  String _formatDurationChip(int minutes) {
    final l = AppLocalizations.of(context);
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h > 0 && m > 0) return l.game_duration_chip_hours_minutes(h, m);
    if (h > 0) return l.game_duration_chip_hours(h);
    return l.game_duration_chip_minutes(m);
  }

  String _venueLabel(_ComposerState state) {
    if (state.venueSpaceId == null) {
      return AppLocalizations.of(context).composer_select;
    }
    final lang = Localizations.localeOf(context).languageCode;
    return [
      gameLocalizedName(
        languageCode: lang,
        nameEn: state.venueName,
        nameAr: state.venueNameAr,
      ),
      gameLocalizedName(
        languageCode: lang,
        nameEn: state.venueSpaceName,
        nameAr: state.venueSpaceNameAr,
      ),
    ].whereType<String>().join(' · ');
  }

  /// The chosen format's name in the viewer's language (null: none chosen).
  String? _variantLabel(_ComposerState state) => gameLocalizedName(
    languageCode: Localizations.localeOf(context).languageCode,
    nameEn: state.variantNameEn,
    nameAr: state.variantNameAr,
  );

  // ─── Pickers ───────────────────────────────────────────────────────────────

  Future<void> _openVariantPicker(BuildContext context) async {
    final state = ref.read(_gameComposerProvider);
    if (state.sportId == null) {
      // Sport must be picked first — silently open the sport picker instead.
      return _openSportPicker(context);
    }
    final notifier = ref.read(_gameComposerProvider.notifier);
    if (notifier.variants.isEmpty) {
      await notifier.loadVariants(state.sportId!);
    }
    if (!context.mounted) return;

    final l = AppLocalizations.of(context);
    final pending = ValueNotifier<Map<String, dynamic>?>(
      notifier.variants.where((v) => v['id'] == state.variantId).firstOrNull,
    );
    await showGamePickSheet<void>(
      context,
      title: l.composer_format_title(
        composerSportName(
          context,
          state.sports.where((s) => s['id'] == state.sportId).firstOrNull ??
              <String, dynamic>{'name_en': state.sportNameEn},
        ),
      ),
      confirm: ComposerSheetConfirm(
        label: l.composer_confirm,
        onTap: () {
          final v = pending.value;
          if (v != null) notifier.selectVariant(v);
          Navigator.of(context).maybePop();
        },
      ),
      builder: (_) =>
          ComposerVariantSheet(variants: notifier.variants, pending: pending),
    );
  }

  Future<void> _openSportPicker(BuildContext context) async {
    final notifier = ref.read(_gameComposerProvider.notifier);
    final state = ref.read(_gameComposerProvider);
    final selectedSport = state.sportId != null
        ? Sport(
            id: state.sportId!,
            nameEn: state.sportNameEn ?? '',
            emoji: state.sportEmoji,
          )
        : null;
    if (!context.mounted) return;

    await showComposerSportSheet(
      context,
      title: AppLocalizations.of(context).composer_which_sport,
      sportsProvider: activeChallengeSportsByProfileCountryProvider,
      selected: selectedSport,
      onConfirm: (sport) => notifier.selectSport({
        'id': sport.id,
        'name_en': sport.nameEn,
        'emoji': sport.emoji,
        'sport_key': sport.sportKey,
        'color_code': sport.colorCode,
      }),
    );
  }

  /// Step 1 of the design's date and time flow
  /// (`Home Feed.dc.html:1070-1100`): the calendar, then — on Continue — the
  /// time step. [timeOnly] opens the time step directly ("Kickoff time").
  Future<void> _pickDate(BuildContext context) async {
    final l = AppLocalizations.of(context);
    final now = DateTime.now();
    final notifier = ref.read(_gameComposerProvider.notifier);
    final pending = ValueNotifier<DateTime?>(
      ref.read(_gameComposerProvider).selectedDate,
    );
    final canContinue = ValueNotifier<bool>(pending.value != null);
    pending.addListener(() => canContinue.value = pending.value != null);
    var advance = false;
    await showGamePickSheet<void>(
      context,
      wide: DabblerSheetWide.menu,
      title: l.composer_pick_date,
      subtitle: l.composer_step_1,
      confirm: ComposerSheetConfirm(
        label: l.composer_continue_time,
        enabledWhen: canContinue,
        onTap: () {
          final d = pending.value;
          if (d == null) return;
          notifier.selectDate(d);
          advance = true;
          Navigator.of(context).maybePop();
        },
      ),
      // The design's 12 gap under the header plus its body padding
      // (`padding:12px 18px 0`, `:1080`); the sheet supplies the 18 gutters.
      builder: (_) => Padding(
        padding: const EdgeInsetsDirectional.only(top: DabblerSpacing.space8),
        child: ComposerDateSheet(
          first: now,
          last: now.add(const Duration(days: 365)),
          pending: pending,
        ),
      ),
    );
    if (advance && context.mounted) {
      await _pickTime(context, step: 2);
    }
  }

  Future<void> _pickTime(BuildContext context, {int? step}) async {
    final l = AppLocalizations.of(context);
    final notifier = ref.read(_gameComposerProvider.notifier);
    final pending = ValueNotifier<TimeOfDay>(
      ref.read(_gameComposerProvider).selectedTime ??
          const TimeOfDay(hour: 18, minute: 0),
    );
    await showGamePickSheet<void>(
      context,
      wide: DabblerSheetWide.menu,
      title: l.composer_pick_time,
      subtitle: step == 2 ? l.composer_step_2 : l.composer_kickoff_time,
      confirm: ComposerSheetConfirm(
        label: l.composer_confirm,
        onTap: () {
          notifier.selectTime(pending.value);
          Navigator.of(context).maybePop();
        },
      ),
      builder: (_) => Padding(
        padding: const EdgeInsetsDirectional.only(top: DabblerSpacing.space8),
        child: ComposerTimeSheet(pending: pending),
      ),
    );
  }

  /// The venue SPACE picker (ruling 4) drawn in the design's place-sheet
  /// frame (`Home Feed.dc.html:961-964`, `sheetP74`): header hairline, framed
  /// search, picker rows with the chosen tick, a header Clear and a Confirm
  /// foot that applies the pending space. What it selects is unchanged
  /// ([_ComposerNotifier.selectVenueSpace] with the same space map).
  Future<void> _openVenuePicker(BuildContext context) async {
    final notifier = ref.read(_gameComposerProvider.notifier);
    await notifier.loadVenueSpaces();
    final spaces = notifier.venueSpaces;
    final failed = notifier.venueSpacesFailed;
    if (!context.mounted) return;

    final l = AppLocalizations.of(context);
    final state = ref.read(_gameComposerProvider);
    final pending = ValueNotifier<Map<String, dynamic>?>(
      spaces.where((sp) => sp['id'] == state.venueSpaceId).firstOrNull,
    );
    final confirm = ComposerSheetConfirm(
      label: l.composer_confirm,
      onTap: () {
        final sp = pending.value;
        if (sp != null) notifier.selectVenueSpace(sp);
        Navigator.of(context).maybePop();
      },
    );
    await showGamePickSheet<void>(
      context,
      title: l.game_select_venue,
      contentMaxFraction: DabblerSheet.contentMaxFractionMedium,
      // The place sheet's header has no border (`:820`).
      headerDivider: false,
      onClear: state.venueSpaceId != null ? notifier.clearVenue : null,
      confirm: confirm,
      builder: (_) => _VenuePickerSheet(
        spaces: spaces,
        failed: failed,
        pending: pending,
        onSelect: (sp) => pending.value = sp,
        onClear: notifier.clearVenue,
        canClear: false,
      ),
    );
  }

  /// The skill sheet (ruling 5): the three levels as choice pills in the
  /// same sheet frame as the format sheet, a header Clear and a Confirm foot.
  /// The stored key and its (min, max) mapping are unchanged
  /// ([_ComposerNotifier.selectSkillLevel]).
  Future<void> _openSkillPicker(BuildContext context) async {
    final notifier = ref.read(_gameComposerProvider.notifier);
    final current = ref.read(_gameComposerProvider).skillLevel;
    final pending = ValueNotifier<String?>(current);
    await showGamePickSheet<void>(
      context,
      title: AppLocalizations.of(context).game_skill_level,
      onClear: current != null ? notifier.clearSkill : null,
      confirm: ComposerSheetConfirm(
        label: AppLocalizations.of(context).composer_confirm,
        onTap: () {
          final v = pending.value;
          if (v != null && v != current) notifier.selectSkillLevel(v);
          Navigator.of(context).maybePop();
        },
      ),
      builder: (_) => GameSkillPickerSheet(
        selected: current,
        onSelect: (v) => pending.value = v,
        onClear: notifier.clearSkill,
        canClear: false,
      ),
    );
  }
}

// ─── Sport tiles ─────────────────────────────────────────────────────────────

/// The frame's sport tiles (`Home Feed.dc.html:936-942`): the database's
/// challenge sports with their `sports.emoji` (ruling 2), as Create meet-up.
class _SportTiles extends StatelessWidget {
  const _SportTiles({
    required this.sports,
    required this.loaded,
    required this.selectedSportId,
    required this.onSelect,
  });

  final List<Map<String, dynamic>> sports;
  final bool loaded;
  final String? selectedSportId;
  final ValueChanged<Map<String, dynamic>> onSelect;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (!loaded) {
      return const SizedBox(
        height: DabblerEmojiTile.side,
        child: Center(child: DabblerSpinner(size: DabblerSpinnerSize.sm)),
      );
    }
    if (sports.isEmpty) {
      return DabblerText(
        l.composer_sports_none,
        style: DabblerType.footnote,
        tone: DabblerTextTone.secondary,
      );
    }
    return Wrap(
      spacing: DabblerSpacing.space3,
      runSpacing: DabblerSpacing.space3,
      children: <Widget>[
        for (final sport in sports) _sportTile(context, l, sport),
      ],
    );
  }

  /// One sport tile: the name in the viewer's language, and the screen-reader
  /// sentence from the ARB ("Sport: Football, tap to select").
  Widget _sportTile(
    BuildContext context,
    AppLocalizations l,
    Map<String, dynamic> sport,
  ) {
    final name = composerSportName(context, sport);
    return FittedEmojiTile(
      emoji: sport['emoji'] as String? ?? '',
      label: name,
      semanticLabel: l.game_sport_tile_semantic(name),
      selected: (sport['id'] as String) == selectedSportId,
      onTap: () => onSelect(sport),
    );
  }
}

// ─── Picker sheets ────────────────────────────────────────────────────────────

class ComposerVariantSheet extends StatelessWidget {
  const ComposerVariantSheet({
    super.key,
    required this.variants,
    required this.pending,
  });

  final List<Map<String, dynamic>> variants;
  final ValueNotifier<Map<String, dynamic>?> pending;

  @override
  Widget build(BuildContext context) {
    if (variants.isEmpty) {
      return ComposerCenteredState.message(
        AppLocalizations.of(context).game_no_formats,
      );
    }
    return ValueListenableBuilder<Map<String, dynamic>?>(
      valueListenable: pending,
      // The design's 12 body gap plus the list's `padding-block:6px`
      // (`:1108`) above the rows, measured 31 from Cancel to row 0 (KAN-473
      // C1); below, the 30 to the pill is the DS footer's own spacing.
      builder: (context, current, _) => Padding(
        padding: const EdgeInsetsDirectional.only(
          top:
              DabblerSpacing.space4 +
              DabblerSpacing.space2 +
              DabblerSizing.borderDefault,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final v in variants)
              GameSheetOptionRow(
                title:
                    gameRowName(
                      v,
                      Localizations.localeOf(context).languageCode,
                    ) ??
                    '',
                subtitle: (v['required_players'] as int?) != null
                    ? AppLocalizations.of(
                        context,
                      ).composer_players_count(v['required_players'] as int)
                    : null,
                selected: current?['id'] == v['id'],
                onTap: () => pending.value = v,
              ),
          ],
        ),
      ),
    );
  }
}

class ComposerDateSheet extends StatefulWidget {
  const ComposerDateSheet({
    super.key,
    required this.first,
    required this.last,
    required this.pending,
  });

  final DateTime first;
  final DateTime last;
  final ValueNotifier<DateTime?> pending;

  @override
  State<ComposerDateSheet> createState() => _ComposerDateSheetState();
}

class _ComposerDateSheetState extends State<ComposerDateSheet> {
  late DateTime _month = DateTime(
    (widget.pending.value ?? widget.first).year,
    (widget.pending.value ?? widget.first).month,
  );

  @override
  Widget build(BuildContext context) {
    return DabblerCalendar(
      month: _month,
      selected: <DateTime>{
        if (widget.pending.value != null) widget.pending.value!,
      },
      minimum: widget.first,
      maximum: widget.last,
      showActions: false,
      monthLabels: calendarLabelsOf(context).months,
      weekdayLabels: calendarLabelsOf(context).weekdays,

      previousMonthLabel: calendarActionLabelsOf(context).previous,

      nextMonthLabel: calendarActionLabelsOf(context).next,
      onSelect: (d) => setState(() => widget.pending.value = d),
      onMonthChanged: (m) => setState(() => _month = m),
    );
  }
}

/// [error] for display: the viewer's language and time format, and Western
/// digits (the banner and the toast draw their text as given).
String _errorText(BuildContext context, GameComposerError error) =>
    DabblerType.toWesternDigits(
      error.text(
        AppLocalizations.of(context),
        Localizations.localeOf(context).toString(),
        use24h: use24HourClock(context),
      ),
    );

class ComposerTimeSheet extends StatefulWidget {
  const ComposerTimeSheet({
    super.key,
    required this.pending,
    this.minuteStep = DabblerTimeValues.defaultMinuteStep,
  });

  final ValueNotifier<TimeOfDay> pending;

  /// The minute column's step.
  final int minuteStep;

  @override
  State<ComposerTimeSheet> createState() => _ComposerTimeSheetState();
}

class _ComposerTimeSheetState extends State<ComposerTimeSheet> {
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final meridiem = localeMeridiem(context);
    return DabblerTimePicker(
      value: widget.pending.value,
      minuteStep: widget.minuteStep,
      // KAN-1095: the readout and AM/PM toggle match the time chip.
      amLabel: meridiem.am,
      pmLabel: meridiem.pm,
      formatter: (t) => localeTimeChip(context, t),
      use24HourFormat: use24HourClock(context),
      // KAN-1095: the columns' screen-reader names in the viewer's language.
      hourColumnLabel: l.time_picker_hour,
      minuteColumnLabel: l.time_picker_minute,
      periodLabel: l.time_picker_period,
      showActions: false,
      onChanged: (t) => setState(() => widget.pending.value = t),
    );
  }
}

class _VenuePickerSheet extends ConsumerStatefulWidget {
  const _VenuePickerSheet({
    required this.spaces,
    required this.onSelect,
    required this.onClear,
    required this.canClear,
    this.failed = false,
    this.pending,
  });

  final List<Map<String, dynamic>> spaces;

  /// The spaces could not be read: say so instead of "no venues".
  final bool failed;
  final void Function(Map<String, dynamic>) onSelect;
  final VoidCallback onClear;
  final bool canClear;

  /// The space picked but not yet confirmed; drawn with the chosen tick.
  final ValueListenable<Map<String, dynamic>?>? pending;

  @override
  ConsumerState<_VenuePickerSheet> createState() => _VenuePickerSheetState();
}

class _VenuePickerSheetState extends ConsumerState<_VenuePickerSheet> {
  /// KAN-1110: the Arabic area names; none in English.
  AreaNames _areaNames = AreaNames.none;

  String? _areaAr(Map<String, dynamic> venue) => _areaNames.arabic(
    venue['area'] as String?,
    id: venue['area_id'] as String?,
  );

  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _filtered() {
    if (_query.isEmpty) return widget.spaces;
    return widget.spaces.where((sp) {
      final venue = sp['venue'] as Map<String, dynamic>? ?? const {};
      return gameRowNameMatches(venue, _query) ||
          gameRowNameMatches(sp, _query) ||
          searchMatches(_query, [venue['area'] as String?, _areaAr(venue)]);
    }).toList();
  }

  Widget _row(BuildContext context, Map<String, dynamic> sp, Object? chosen) {
    final venue = sp['venue'] as Map<String, dynamic>? ?? const {};
    final lang = Localizations.localeOf(context).languageCode;
    final venueName =
        gameRowName(venue, lang) ?? AppLocalizations.of(context).composer_venue;
    final spaceName = gameRowName(sp, lang);
    return GameSheetOptionRow(
      key: ValueKey<String>('game-venue-space-${sp['id']}'),
      icon: 'location',
      verticalPadding: GameSheetOptionRow.placePadding,
      subtitleStyle: DabblerType.caption1,
      title: '$venueName${spaceName != null ? ' · $spaceName' : ''}',
      subtitle: _areaAr(venue) ?? venue['area'] as String?,
      selected: chosen != null && chosen == sp['id'],
      onTap: () => widget.onSelect(sp),
    );
  }

  @override
  Widget build(BuildContext context) {
    _areaNames = watchAreaNames(context, ref);
    final filtered = _filtered();
    final hasAnySpaces = widget.spaces.isNotEmpty;
    final pending =
        widget.pending ?? ValueNotifier<Map<String, dynamic>?>(null);

    // The place sheet's body (`Home Feed.dc.html:818-870`): the framed search
    // box, then the rows. A bounded list only when it would not fit.
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.canClear)
          ComposerClearRow(
            onClear: () {
              widget.onClear();
              Navigator.pop(context);
            },
          ),
        const SizedBox(height: DabblerSpacing.space4),
        // Search — only shown when there are spaces to filter
        if (hasAnySpaces)
          ComposerSearchField(
            controller: _searchController,
            placeholder: AppLocalizations.of(
              context,
            ).game_venue_search_placeholder,
            onChanged: (v) => setState(() => _query = v.trim()),
          ),
        // The 12 between the search and the list (`:840`).
        if (hasAnySpaces) const SizedBox(height: DabblerSpacing.space4),
        if (!hasAnySpaces)
          ComposerCenteredState.message(
            widget.failed
                ? AppLocalizations.of(context).listing_load_venues_failed
                : AppLocalizations.of(context).composer_no_venues,
          )
        else if (filtered.isEmpty)
          ComposerCenteredState.message(
            AppLocalizations.of(context).game_no_matches,
          )
        else
          ValueListenableBuilder<Map<String, dynamic>?>(
            valueListenable: pending,
            builder: (context, current, _) => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final sp in filtered) _row(context, sp, current?['id']),
              ],
            ),
          ),
      ],
    );
  }
}

/// The skill sheet (ruling 5): Beginner 1–3, Intermediate 4–6, Advanced
/// 7–10 as choice pills styled like the join-policy pills
/// (`Home Feed.dc.html:1001-1002`), each level's range and line under them.
class GameSkillPickerSheet extends StatefulWidget {
  const GameSkillPickerSheet({
    super.key,
    required this.onSelect,
    required this.onClear,
    required this.canClear,
    this.selected,
  });

  /// Called with the state key of the tapped pill.
  final void Function(String) onSelect;
  final VoidCallback onClear;
  final bool canClear;

  /// The level chosen when the sheet opens.
  final String? selected;

  /// (state key, range, localised title, localised subtitle). The state key
  /// stays the English word ([selectSkillLevel] and `_skillLabelFor` use it).
  static List<(String, String, String, String)> _levels(AppLocalizations l) => [
    ('Beginner', '1–3', l.listing_skill_beginner, l.skill_sub_beginner),
    (
      'Intermediate',
      '4–6',
      l.listing_skill_intermediate,
      l.skill_sub_intermediate,
    ),
    ('Advanced', '7–10', l.listing_skill_advanced, l.skill_sub_advanced),
  ];

  @override
  State<GameSkillPickerSheet> createState() => _GameSkillPickerSheetState();
}

class _GameSkillPickerSheetState extends State<GameSkillPickerSheet> {
  late String? _picked = widget.selected;

  @override
  Widget build(BuildContext context) {
    final levels = GameSkillPickerSheet._levels(AppLocalizations.of(context));
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.canClear)
          ComposerClearRow(
            onClear: () {
              widget.onClear();
              Navigator.pop(context);
            },
          ),
        Padding(
          padding: const EdgeInsetsDirectional.only(top: DabblerSpacing.space3),
          child: GameOptionPills<String>(
            options: <(String, String)>[for (final l in levels) (l.$1, l.$3)],
            selected: _picked ?? '',
            onSelect: (v) {
              setState(() => _picked = v);
              widget.onSelect(v);
            },
          ),
        ),
        const SizedBox(height: DabblerSpacing.space5),
        for (final l in levels)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              bottom: DabblerSpacing.space2,
            ),
            child: Row(
              children: [
                DabblerText(
                  // LTR isolate: "1–3" keeps its order inside Arabic text.
                  '\u2066${l.$2}\u2069',
                  style: DabblerType.caption1,
                  tone: l.$1 == _picked
                      ? DabblerTextTone.primary
                      : DabblerTextTone.secondary,
                ),
                const SizedBox(width: DabblerSpacing.space4),
                Expanded(
                  child: DabblerText(
                    l.$4,
                    style: DabblerType.footnote,
                    tone: DabblerTextTone.secondary,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// The localised name of a stored skill key ('Beginner', 'Intermediate',
/// 'Advanced'); the "any level" words when none is chosen.
String _skillText(AppLocalizations l, String? key) => switch (key) {
  'Beginner' => l.listing_skill_beginner,
  'Intermediate' => l.listing_skill_intermediate,
  'Advanced' => l.listing_skill_advanced,
  _ => key ?? l.game_any_level,
};

/// A `sports` row's name in the viewer's language (KAN-1081 D3/D5).
String composerSportName(BuildContext context, Map<String, dynamic> sport) =>
    localizedSportName(
      AppLocalizations.of(context),
      languageCode: Localizations.localeOf(context).languageCode,
      key: sport['sport_key'] as String?,
      nameEn: sport['name_en'] as String?,
      nameAr: sport['name_ar'] as String?,
    );

/// The sport Step 0 chose, as the Creation design's summary row.
class _ChosenSportSummary extends StatelessWidget {
  const _ChosenSportSummary({required this.state, required this.onChange});

  final _ComposerState state;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    Map<String, dynamic> row = <String, dynamic>{'name_en': state.sportNameEn};
    for (final s in state.sports) {
      if (s['id'] == state.sportId) row = s;
    }
    return CreatePlaySportSummary(
      name: composerSportName(context, row),
      sportKey: row['sport_key'] as String?,
      onChange: onChange,
    );
  }
}
