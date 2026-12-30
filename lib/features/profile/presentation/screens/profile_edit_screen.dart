import 'package:dabbler/core/navigation/form_close.dart';
import 'package:dabbler/utils/logger.dart';
import 'package:dabbler/core/errors/error_text.dart';
import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/core/fp/result.dart';
import 'package:dabbler/utils/transitions/app_sheet_route.dart';
import 'package:dabbler/utils/enums/game_enums.dart'
    show skillBandIndexForValue;
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/core/navigation/back_or_tab.dart';
import 'package:dabbler/core/services/auth_service.dart';
import 'package:image_picker/image_picker.dart';
import 'package:dabbler/features/auth_onboarding/presentation/widgets/birth_date_sheet.dart';
import 'package:dabbler/features/profile/services/image_upload_service.dart'
    hide Logger;
import 'package:dabbler/core/utils/avatar_url_resolver.dart';
import 'package:dabbler/core/utils/birth_date_limits.dart';
import 'package:dabbler/core/utils/validators.dart';
import 'package:dabbler/features/auth_onboarding/presentation/service_region_labels.dart';
import 'package:dabbler/data/models/profile/sports_profile.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile_edit/profile_edit_availability.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile_edit/profile_edit_avatar_sheet.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile_edit/profile_edit_fields.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile_edit/profile_edit_models.dart';
import 'package:dabbler/features/profile/presentation/widgets/profile_edit/profile_edit_sports.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/features/sports/data/my_sports_rpc.dart';

/// Screen for editing user profile information
class ProfileEditScreen extends StatefulWidget {
  const ProfileEditScreen({super.key});

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _displayNameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _bioController = TextEditingController();
  final _cityController = TextEditingController();
  final _countryController = TextEditingController();
  final _ageController = TextEditingController();

  String? _profileId;
  String? _avatarPath;
  String? _avatarUrl;
  bool _isUploadingAvatar = false;

  String? _selectedGender;
  String? _selectedLanguage;
  DateTime? _dateOfBirth;

  // Sports & Preferences state
  Set<String> _selectedInterests = {}; // sport UUIDs (profiles.interests)
  Map<String, SkillLevel> _selectedSports = {}; // sportKey -> skillLevel
  String? _primarySport; // UUID from sports.id (profiles.primary_sport)
  // KAN-1061: what was loaded, so a save only sends the changes.
  Set<String> _loadedInterests = {};
  String? _loadedPrimarySport;
  bool _isContributor = false;
  final Set<String> _changedLevels = {}; // sport keys set on this screen
  Map<String, SkillLevel> _loadedCardLevels = {}; // active cards only
  List<Sport> _availableSports = []; // Loaded from Supabase
  Map<String, Sport> _sportsByKey = {}; // sport_key -> Sport lookup
  Map<String, Sport> _sportsById = {}; // sports.id -> Sport lookup
  List<ProfileEditTimeSlot> _weeklyAvailability = [];

  List<String> get _genderOptions {
    const base = ['male', 'female'];
    final current = _selectedGender;
    if (current != null && current.isNotEmpty && !base.contains(current)) {
      return [...base, current];
    }
    return base;
  }

  List<String> get _languageOptions => ['en', 'ar', 'fr', 'es', 'de'];

  void _toast(String message, DabblerToastTone tone) {
    DabblerToastProvider.of(
      context,
    ).show(DabblerToastSpec(message: message, tone: tone));
  }

  String get _currentAvatarDisplayName {
    final displayName = _displayNameController.text.trim();
    return displayName.isNotEmpty ? displayName : 'User';
  }

  bool get _supportsCamera =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  bool _isLoading = false;
  late AuthService _authService;

  Future<Map<String, dynamic>?> _fetchPreferredProfileRow(String userId) async {
    final activeRows = await Supabase.instance.client
        .from(SupabaseConfig.usersTable)
        .select()
        .eq('user_id', userId)
        .eq('is_active', true)
        .order('updated_at', ascending: false)
        .limit(1);

    if (activeRows.isNotEmpty) {
      return activeRows.first;
    }

    final playerRows = await Supabase.instance.client
        .from(SupabaseConfig.usersTable)
        .select()
        .eq('user_id', userId)
        .eq('persona_type', 'player')
        .order('updated_at', ascending: false)
        .limit(1);

    if (playerRows.isNotEmpty) {
      return playerRows.first;
    }

    final fallbackRows = await Supabase.instance.client
        .from(SupabaseConfig.usersTable)
        .select()
        .eq('user_id', userId)
        .order('updated_at', ascending: false)
        .limit(1);

    if (fallbackRows.isEmpty) {
      return null;
    }

    return fallbackRows.first;
  }

  @override
  void initState() {
    super.initState();
    _authService = AuthService();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    setState(() => _isLoading = true);

    try {
      // Load available sports from Supabase
      final sportsRows = await Supabase.instance.client
          .from(SupabaseConfig.sportsTable)
          .select()
          .eq('is_active', true)
          .order('name_en');
      _availableSports = sportsRows.map((r) => Sport.fromMap(r)).toList();
      _sportsByKey = {
        for (final s in _availableSports)
          if (s.sportKey != null) s.sportKey!: s,
      };
      _sportsById = {for (final s in _availableSports) s.id: s};

      final user = _authService.getCurrentUser();
      if (user?.id == null) return;

      final response = await _fetchPreferredProfileRow(user!.id);

      if (!mounted) return;

      if (response != null) {
        _profileId = response['id'] as String?;
        _displayNameController.text =
            (response['display_name'] as String?) ?? '';
        _usernameController.text = (response['username'] as String?) ?? '';
        _bioController.text = (response['bio'] as String?) ?? '';
        _cityController.text = (response['city'] as String?) ?? '';
        var storedCountry = (response['country'] as String?) ?? '';
        // If stored as ISO code, resolve to display name
        if (storedCountry.length == 2) {
          try {
            final rows = await Supabase.instance.client
                .from(SupabaseConfig.refCountriesTable)
                .select('name_en')
                .eq('code', storedCountry.toUpperCase())
                .limit(1);
            if (rows.isNotEmpty) {
              storedCountry = rows.first['name_en'] as String? ?? storedCountry;
            }
          } catch (_) {}
          if (!mounted) return;
        }
        _countryController.text = countryName(
          AppLocalizations.of(context),
          storedCountry,
        );
        _ageController.text = response['age'] != null
            ? response['age'].toString()
            : '';

        // Load interests (uuid[])
        final rawInterests = response['interests'];
        if (rawInterests is List) {
          _selectedInterests = rawInterests.cast<String>().toSet();
          _loadedInterests = {..._selectedInterests};
        }
        _selectedGender = (response['gender'] as String?)?.toLowerCase();
        _selectedLanguage = response['language'] as String?;
        _avatarPath = response['avatar_url'] as String?;
        _avatarUrl = resolveAvatarUrl(_avatarPath) ?? _avatarPath;

        // Load primary sport (KAN-1061: preferred_sport is never read)
        _primarySport = response['primary_sport'] as String?;
        _loadedPrimarySport = _primarySport;
        _isContributor = response['persona_type'] == 'contributor';

        // Load sports profiles
        if (_profileId != null) {
          await _loadSportsProfiles(_profileId!);
          await _loadUserPreferences(user.id);
        }
      }
    } catch (e) {
      if (mounted) {
        debugPrint('[profile] edit load failed: $e');
        _toast(
          AppLocalizations.of(context).profile_edit_load_failed,
          DabblerToastTone.error,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loadSportsProfiles(String profileId) async {
    try {
      final sportsResponse = await Supabase.instance.client
          .from(SupabaseConfig.sportProfilesTable)
          .select()
          .eq('profile_id', profileId)
          .isFilter('hidden_at', null);

      final sportsMap = <String, SkillLevel>{};
      for (final sport in sportsResponse) {
        final sportKey = sport['sport'] as String?;
        final skillLevelInt = sport['skill_level'] as int?;
        if (sportKey != null && skillLevelInt != null) {
          final skillLevel = _intToSkillLevel(skillLevelInt);
          // sport column is a text key; use _sportsByKey to resolve
          final resolvedSport = _sportsByKey[sportKey];
          final normalizedSportKey = resolvedSport?.sportKey ?? sportKey;
          sportsMap[normalizedSportKey] = skillLevel;
        }
      }
      if (mounted) {
        setState(() {
          _selectedSports = sportsMap;
          _loadedCardLevels = {...sportsMap};
        });
      }
    } catch (e) {
      // Sports loading failed - not critical
      debugPrint('Error loading sports profiles: $e');
    }
  }

  Future<void> _loadUserPreferences(String userId) async {
    try {
      final prefsResponse = await Supabase.instance.client
          .from(SupabaseConfig.userPreferencesTable)
          .select()
          .eq('user_id', userId)
          .maybeSingle();

      if (prefsResponse != null) {
        // Load weekly availability
        final weeklyAvailJson = prefsResponse['weekly_availability'];
        if (weeklyAvailJson != null && weeklyAvailJson is List) {
          final slots = <ProfileEditTimeSlot>[];
          for (final slot in weeklyAvailJson) {
            if (slot is Map) {
              final dayOfWeek = slot['dayOfWeek'] as int?;
              final startHour = slot['startHour'] as int?;
              final endHour = slot['endHour'] as int?;
              if (dayOfWeek != null && startHour != null && endHour != null) {
                slots.add(
                  ProfileEditTimeSlot(
                    dayOfWeek: dayOfWeek,
                    startHour: startHour,
                    endHour: endHour,
                  ),
                );
              }
            }
          }
          if (mounted) {
            setState(() {
              _weeklyAvailability = slots;
            });
          }
        }
      }
    } catch (_) {
      // user_preferences table does not exist in this environment — non-critical
      debugPrint('[profile] user_preferences unavailable, skipping load');
    }
  }

  SkillLevel _intToSkillLevel(int level) {
    // The app's one three-level scale: 1-3, 4-6, 7-10.
    return <SkillLevel>[
      SkillLevel.beginner,
      SkillLevel.intermediate,
      SkillLevel.advanced,
    ][skillBandIndexForValue(level)];
  }

  int _skillLevelToInt(SkillLevel level) {
    switch (level) {
      case SkillLevel.beginner:
        return 2;
      case SkillLevel.intermediate:
        return 5;
      case SkillLevel.advanced:
      case SkillLevel.expert:
        return 7;
    }
  }

  Sport? _resolveSport(String sportReference) {
    return _sportsByKey[sportReference] ?? _sportsById[sportReference];
  }

  String _sportDisplayName(String sportReference) {
    final sport = _resolveSport(sportReference);
    if (sport == null) {
      return ProfileEditSports.formatSportKey(sportReference);
    }

    return ProfileEditSports.label(context, sport);
  }

  void _toggleInterestSportSelection(Sport sport, bool selected) {
    if (selected) {
      _selectedInterests.add(sport.id);
      final key =
          sport.sportKey ?? sport.nameEn.toLowerCase().replaceAll(' ', '_');
      if (!_selectedSports.containsKey(key)) {
        _selectedSports[key] = SkillLevel.beginner;
      }
      if (_selectedInterests.length == 1) {
        _primarySport ??= sport.id;
      }
      return;
    }

    _selectedInterests.remove(sport.id);
    final key =
        sport.sportKey ?? sport.nameEn.toLowerCase().replaceAll(' ', '_');
    _selectedSports.remove(key);
    _changedLevels.remove(key);
  }

  Future<void> _showCategorySportsDrawer(
    BuildContext context, {
    required String category,
    required List<Sport> sports,
  }) async {
    await showAppSheet<void>(
      context: context,
      title: ProfileEditSports.categoryTitle(context, category),
      detent: DabblerSheetDetent.content,
      builder: (_) => ProfileEditCategorySportsSheet(
        sports: sports,
        isSelected: (sport) => _selectedInterests.contains(sport.id),
        isPrimary: (sport) => _primarySport == sport.id,
        isPreferred: (sport) => false,
        onToggle: (sport, selected) {
          // As in Manage sports (and on the server): the primary sport cannot
          // be removed, another one is chosen first.
          if (!selected && sport.id == _primarySport) {
            _toast(
              AppLocalizations.of(context).manage_sports_remove_primary,
              DabblerToastTone.neutral,
            );
            return;
          }
          setState(() {
            _toggleInterestSportSelection(sport, selected);
          });
        },
      ),
    );
  }

  List<String> _buildAvatarChoices(String userId, {int generation = 0}) {
    final profileSeed = _profileId ?? 'draft';
    return List.generate(
      12,
      (index) => buildDsAvatarReference(
        'profile:$profileSeed:user:$userId:gen:$generation:option:${index + 1}',
      ),
    );
  }

  Future<void> _showAvatarOptionsDrawer() async {
    final user = _authService.getCurrentUser();
    if (user == null) {
      if (mounted) {
        _toast(
          AppLocalizations.of(context).profile_edit_avatar_sign_in,
          DabblerToastTone.neutral,
        );
      }
      return;
    }

    await showAppSheet<void>(
      context: context,
      title: AppLocalizations.of(context).profile_edit_avatar_title,
      detent: DabblerSheetDetent.content,
      builder: (_) => ProfileEditAvatarSheet(
        choicesFor: (generation) =>
            _buildAvatarChoices(user.id, generation: generation),
        currentReference: _avatarPath,
        displayName: _currentAvatarDisplayName,
        uploading: _isUploadingAvatar,
        onPickGenerated: _selectDsAvatar,
        onFromFile: _pickAndUploadAvatarFromFile,
        onFromGallery: () =>
            _pickAndUploadAvatarFromSource(ImageSource.gallery),
        onFromCamera: _supportsCamera
            ? () => _pickAndUploadAvatarFromSource(ImageSource.camera)
            : null,
      ),
    );
  }

  Future<void> _selectDsAvatar(String avatarReference) async {
    if (_isUploadingAvatar) return;

    final user = _authService.getCurrentUser();
    if (user == null) {
      if (mounted) {
        _toast(
          AppLocalizations.of(context).profile_edit_avatar_sign_in,
          DabblerToastTone.neutral,
        );
      }
      return;
    }

    setState(() => _isUploadingAvatar = true);

    try {
      await _authService.updateUserProfile(
        avatarUrl: avatarReference,
        profileId: _profileId,
      );

      if (!mounted) return;
      setState(() {
        _avatarPath = avatarReference;
        _avatarUrl = avatarReference;
      });

      _toast(
        AppLocalizations.of(context).profile_edit_avatar_updated,
        DabblerToastTone.success,
      );
    } catch (e) {
      if (mounted) {
        debugPrint('[profile] avatar update failed: $e');
        _toast(
          AppLocalizations.of(context).profile_edit_avatar_failed,
          DabblerToastTone.error,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isUploadingAvatar = false);
      }
    }
  }

  Future<void> _pickAndUploadAvatarFromFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      Uint8List? bytes = file.bytes;
      if (bytes == null && file.path != null) {
        bytes = await XFile(file.path!).readAsBytes();
      }
      if (bytes == null) {
        throw Exception('Could not read the selected file');
      }

      await _uploadAvatarBytes(bytes: bytes, originalFileName: file.name);
    } catch (e, st) {
      Logger.error('pickAndUploadAvatarFromFile failed', e, st);
      if (mounted) {
        _toast(
          errorText(
            AppLocalizations.of(context),
            e,
            fallback: AppLocalizations.of(context).profile_edit_avatar_failed,
          ),
          DabblerToastTone.error,
        );
      }
    }
  }

  Future<void> _pickAndUploadAvatarFromSource(ImageSource source) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 90,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      await _uploadAvatarBytes(bytes: bytes, originalFileName: picked.name);
    } catch (e, st) {
      Logger.error('pickAndUploadAvatarFromSource failed', e, st);
      if (mounted) {
        _toast(
          errorText(
            AppLocalizations.of(context),
            e,
            fallback: AppLocalizations.of(context).profile_edit_avatar_failed,
          ),
          DabblerToastTone.error,
        );
      }
    }
  }

  Future<void> _uploadAvatarBytes({
    required Uint8List bytes,
    required String originalFileName,
  }) async {
    if (_isUploadingAvatar) return;

    final user = _authService.getCurrentUser();
    if (user == null) {
      if (mounted) {
        _toast(
          AppLocalizations.of(context).profile_edit_avatar_sign_in,
          DabblerToastTone.neutral,
        );
      }
      return;
    }

    try {
      setState(() => _isUploadingAvatar = true);

      final uploadService = ImageUploadService();
      final uploadResult = await uploadService.uploadProfileImageBytes(
        userId: user.id,
        bytes: bytes,
        originalFileName: originalFileName,
      );

      await _authService.updateUserProfile(
        avatarUrl: uploadResult.path,
        profileId: _profileId,
      );

      if (!mounted) return;
      setState(() {
        _avatarPath = uploadResult.path;
        _avatarUrl = uploadResult.url;
      });

      _toast(
        AppLocalizations.of(context).profile_edit_avatar_updated,
        DabblerToastTone.success,
      );
    } catch (e) {
      if (mounted) {
        debugPrint('[profile] avatar update failed: $e');
        _toast(
          AppLocalizations.of(context).profile_edit_avatar_failed,
          DabblerToastTone.error,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isUploadingAvatar = false);
      }
    }
  }

  @override
  void dispose() {
    _displayNameController.dispose();
    _usernameController.dispose();
    _bioController.dispose();
    _cityController.dispose();
    _countryController.dispose();
    _ageController.dispose();
    super.dispose();
  }

  Widget _buildGenderSelect(BuildContext context) {
    // Gender is not editable from this screen: the select is disabled and
    // shows the stored value.
    return DabblerSelect<String>(
      label: AppLocalizations.of(context).profile_edit_gender,
      placeholder: AppLocalizations.of(context).profile_edit_gender,
      value: _selectedGender,
      enabled: false,
      options: [
        for (final gender in _genderOptions)
          DabblerSelectOption<String>(
            value: gender,
            label: switch (gender) {
              'male' => AppLocalizations.of(context).onb_gender_male,
              'female' => AppLocalizations.of(context).onb_gender_female,
              _ => gender[0].toUpperCase() + gender.substring(1),
            },
          ),
      ],
    );
  }

  Widget _buildLanguageSelect(BuildContext context) {
    return DabblerSelect<String>(
      label: AppLocalizations.of(context).region_language,
      placeholder: AppLocalizations.of(context).profile_edit_select_language,
      value: _selectedLanguage,
      options: [
        for (final lang in _languageOptions)
          DabblerSelectOption<String>(
            value: lang,
            label: AppLocalizations.of(
              context,
            ).profile_edit_language_name(lang),
          ),
      ],
      onChanged: (value) {
        setState(() => _selectedLanguage = value);
      },
    );
  }

  /// Preferred or primary sport: only sports in the interests, sorted by
  /// category. Disabled until at least one interest is selected.
  Widget _buildInterestSportSelect({
    required String label,
    required String placeholder,
    required String? current,
    required ValueChanged<String> onSelected,
  }) {
    final interestSports = ProfileEditSports.sortByCategory(
      _availableSports.where((s) => _selectedInterests.contains(s.id)),
    );
    // Grouped under category headers, as the original select was.
    final byCategory = ProfileEditSports.groupByCategory(interestSports);
    return DabblerSelect<String>(
      label: label,
      placeholder: placeholder,
      value: interestSports.any((s) => s.id == current) ? current : null,
      enabled: interestSports.isNotEmpty,
      helperText: interestSports.isEmpty
          ? AppLocalizations.of(context).profile_edit_interest_first
          : null,
      searchable: interestSports.length >= 8,
      sheetTitle: label,
      groups: [
        for (final entry in byCategory.entries)
          DabblerSelectGroup<String>(
            label: ProfileEditSports.categoryTitle(context, entry.key),
            options: [
              for (final sport in entry.value)
                DabblerSelectOption<String>(
                  value: sport.id,
                  label: ProfileEditSports.label(context, sport),
                ),
            ],
          ),
      ],
      onChanged: onSelected,
    );
  }

  List<Object?> _typed() => <Object?>[
    _displayNameController.text,
    _usernameController.text,
    _bioController.text,
    _cityController.text,
    _countryController.text,
    _ageController.text,
    _selectedGender,
    _selectedLanguage,
    _dateOfBirth,
    _selectedInterests,
    _selectedSports,
    _primarySport,
    for (final slot in _weeklyAvailability)
      (slot.dayOfWeek, slot.startHour, slot.endHour),
  ];

  @override
  Widget build(BuildContext context) {
    // One layout at every width (a wide-screen shell is not a DS component).
    return DabblerPage(
      topBar: DabblerNavigationTopBar.titled(
        title: AppLocalizations.of(context).profile_btn_edit,
        backLabel: AppLocalizations.of(context).auth_back,
        onBack: () => closeForm(context, () => backOrTab(context)),
      ),
      body: UnsavedInput(
        ready: !_isLoading,
        values: _typed,
        child: _isLoading
            ? const Center(child: DabblerSpinner())
            : SingleChildScrollView(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  DabblerSpacing.screenGutter,
                  DabblerSpacing.space4,
                  DabblerSpacing.screenGutter,
                  DabblerSpacing.space8,
                ),
                child: Form(key: _formKey, child: _buildForm(context)),
              ),
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    const gap = DabblerGap.v(DabblerSpacing.space5);
    const sectionGap = DabblerGap.v(DabblerSpacing.sectionGap);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfileEditAvatarHeader(
          avatarUrl: _avatarUrl,
          displayName: _currentAvatarDisplayName,
          uploading: _isUploadingAvatar,
          onTap: _showAvatarOptionsDrawer,
        ),
        sectionGap,
        ProfileEditTextField(
          label: AppLocalizations.of(context).set_username_display_name_label,
          controller: _displayNameController,
          hintText: AppLocalizations.of(context).profile_edit_name_hint,
          validator: (value) =>
              AppValidators.validateName(AppLocalizations.of(context), value),
        ),
        gap,
        ProfileEditTextField(
          label: AppLocalizations.of(context).set_username_username_label,
          controller: _usernameController,
          hintText: AppLocalizations.of(context).profile_edit_username_hint,
          readOnly: true,
          helperText: AppLocalizations.of(context).profile_edit_username_locked,
        ),
        gap,
        ProfileEditTextField(
          label: AppLocalizations.of(context).priv_t_bio,
          controller: _bioController,
          hintText: AppLocalizations.of(context).profile_edit_bio_hint,
          maxLines: 3,
        ),
        gap,
        ProfileEditDobField(
          value: _dateOfBirth,
          minimum: _dobFirstDate,
          maximum: _dobLastDate,
          onOpenPicker: () => _showDatePicker(context),
          onChanged: _setDateOfBirth,
        ),
        gap,
        ProfileEditTextField(
          label: AppLocalizations.of(context).priv_t_age,
          controller: _ageController,
          hintText: AppLocalizations.of(context).profile_edit_age_hint,
          keyboardType: TextInputType.number,
          readOnly: true,
          helperText: _dateOfBirth != null
              ? AppLocalizations.of(context).profile_edit_age_from_dob
              : AppLocalizations.of(context).profile_edit_age_pick_dob,
        ),
        gap,
        _buildGenderSelect(context),
        gap,
        ProfileEditTextField(
          label: AppLocalizations.of(context).profile_edit_city,
          controller: _cityController,
          hintText: AppLocalizations.of(context).profile_edit_city_hint,
        ),
        gap,
        ProfileEditTextField(
          label: AppLocalizations.of(context).profile_edit_country,
          controller: _countryController,
          hintText: AppLocalizations.of(context).profile_edit_country_hint,
        ),
        gap,
        _buildLanguageSelect(context),
        sectionGap,
        ProfileEditInterestsSection(
          sportsByCategory: ProfileEditSports.groupByCategory(_availableSports),
          selectedIds: _selectedInterests,
          onOpenCategory: (category, sports) => _showCategorySportsDrawer(
            context,
            category: category,
            sports: sports,
          ),
        ),
        sectionGap,
        _buildInterestSportSelect(
          label: AppLocalizations.of(context).profile_edit_primary_sport,
          placeholder: AppLocalizations.of(
            context,
          ).profile_edit_primary_sport_hint,
          current: _primarySport,
          onSelected: (value) => setState(() => _primarySport = value),
        ),
        sectionGap,
        ProfileEditSkillLevels(
          entries: _interestSkillEntries(),
          labelOf: _sportDisplayName,
          onChanged: (sport, level) {
            setState(() {
              _selectedSports[sport] = level;
              _changedLevels.add(sport);
            });
          },
        ),
        sectionGap,
        ProfileEditAvailabilitySection(
          slots: _weeklyAvailability,
          onAdd: () => _showAddAvailabilityDialog(context),
          onRemove: (index) {
            setState(() {
              _weeklyAvailability.removeAt(index);
            });
          },
        ),
        sectionGap,
        DabblerButton(
          label: AppLocalizations.of(context).game_save_changes,
          size: DabblerButtonSize.full,
          fullWidth: true,
          disabled: _isLoading,
          onPressed: _isLoading ? null : _saveProfile,
        ),
      ],
    );
  }

  void _saveProfile() async {
    if (!_formKey.currentState!.validate()) return;

    final l10n = AppLocalizations.of(context);
    setState(() => _isLoading = true);

    try {
      // First, so a refused sport leaves nothing half saved.
      if (!await _addNewPrimaryToMySports()) {
        if (mounted) {
          _toast(
            AppLocalizations.of(context).profile_edit_save_failed,
            DabblerToastTone.error,
          );
        }
        return;
      }

      // Calculate age from date of birth
      int? age;
      if (_dateOfBirth != null) {
        age = BirthDateLimits.ageOn(_dateOfBirth!, DateTime.now());
      } else if (_ageController.text.trim().isNotEmpty) {
        age = int.tryParse(_ageController.text.trim());
      }

      await _authService.updateUserProfile(
        displayName: _displayNameController.text.trim().isEmpty
            ? null
            : _displayNameController.text.trim(),
        bio: _bioController.text.trim().isEmpty
            ? null
            : _bioController.text.trim(),
        profileId: _profileId,
        age: age,
        gender: _selectedGender,
        language: _selectedLanguage,
      );

      // Update city, country, preferred_sport, primary_sport, interests directly
      final user = _authService.getCurrentUser();
      if (user != null && _profileId != null) {
        // Resolve country name → ISO code before saving
        String? countryToSave;
        final rawCountry = storedCountryName(l10n, _countryController.text);
        if (rawCountry.isNotEmpty) {
          if (rawCountry.length == 2) {
            countryToSave = rawCountry.toUpperCase();
          } else {
            try {
              final rows = await Supabase.instance.client
                  .from(SupabaseConfig.refCountriesTable)
                  .select('code')
                  .eq('name_en', rawCountry)
                  .limit(1);
              countryToSave = rows.isNotEmpty
                  ? rows.first['code'] as String?
                  : null;
            } catch (_) {}
          }
        }

        await Supabase.instance.client
            .from(SupabaseConfig.usersTable)
            .update({
              'city': _cityController.text.trim().isEmpty
                  ? null
                  : _cityController.text.trim(),
              'country': countryToSave,
              // KAN-1061 compat: preferred_sport mirrors primary_sport.
              'preferred_sport': _primarySport,
              'primary_sport': _primarySport,
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', _profileId!);

        final sportsSaved = await _saveSportsProfiles(_profileId!);
        await _saveUserPreferences(user.id);
        if (!sportsSaved) {
          if (mounted) {
            _toast(
              AppLocalizations.of(context).profile_edit_save_failed,
              DabblerToastTone.error,
            );
          }
          return;
        }
      }

      if (mounted) {
        _toast(
          AppLocalizations.of(context).profile_edit_saved,
          DabblerToastTone.success,
        );
        backOrTab(context);
      }
    } catch (e) {
      if (mounted) {
        debugPrint('[profile] save failed: $e');
        _toast(
          AppLocalizations.of(context).profile_edit_save_failed,
          DabblerToastTone.error,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String? _sportKeyOf(String id) {
    final sport = _sportsById[id];
    if (sport == null) return null;
    return sport.sportKey ?? sport.nameEn.toLowerCase().replaceAll(' ', '_');
  }

  /// For a contributor the server refuses a primary sport that is only followed
  /// (`contributor_sports_incomplete`), so a newly chosen primary joins My
  /// sports before it is saved. False when that write was refused or failed.
  Future<bool> _addNewPrimaryToMySports() async {
    final profileId = _profileId;
    final id = _primarySport;
    if (!_isContributor ||
        profileId == null ||
        id == null ||
        id == _loadedPrimarySport) {
      return true;
    }
    final key = _sportKeyOf(id);
    if (_loadedCardLevels.containsKey(key)) return true;
    final level = _changedLevels.contains(key) ? _selectedSports[key] : null;
    final result = await MySportsRpc(Supabase.instance.client).add(
      profileId,
      id,
      skillLevel: level == null ? null : _skillLevelToInt(level),
    );
    return result.fold(
      (_) => false,
      (o) => o == SportOutcome.done || o == SportOutcome.unchanged,
    );
  }

  /// KAN-1061: interests are Following, cards are My sports; nothing is
  /// mirrored or deleted. Unticked sports leave My sports first (the card is
  /// hidden), then Following; new ones are followed; a level change on an
  /// active card goes through `rpc_set_sport_level`. Every change is tried;
  /// false when any was refused or failed. Trying again is safe: what landed
  /// comes back unchanged.
  Future<bool> _saveSportsProfiles(String profileId) async {
    final rpc = MySportsRpc(Supabase.instance.client);
    var saved = true;
    Future<void> send(Future<Result<SportOutcome, Failure>> write) async {
      final landed = (await write).fold(
        (_) => false,
        (o) => o == SportOutcome.done || o == SportOutcome.unchanged,
      );
      if (!landed) saved = false;
    }

    for (final id in _loadedInterests.difference(_selectedInterests)) {
      if (_loadedCardLevels.containsKey(_sportKeyOf(id))) {
        await send(rpc.remove(profileId, id));
      }
      await send(rpc.unfollow(profileId, id));
    }
    for (final id in _selectedInterests.difference(_loadedInterests)) {
      await send(rpc.follow(profileId, id));
    }
    for (final id in _selectedInterests) {
      final key = _sportKeyOf(id);
      final was = _loadedCardLevels[key];
      final now = _selectedSports[key];
      if (was == null || now == null || was == now) continue;
      await send(rpc.setLevel(profileId, id, _skillLevelToInt(now)));
    }
    return saved;
  }

  Future<void> _saveUserPreferences(String userId) async {
    try {
      // Prepare weekly availability JSON
      final weeklyAvailJson = _weeklyAvailability.map((slot) {
        return {
          'dayOfWeek': slot.dayOfWeek,
          'startHour': slot.startHour,
          'endHour': slot.endHour,
        };
      }).toList();

      // Prepare preferred game types (same as selected sports keys)
      final preferredGameTypes = _selectedSports.keys.toList();

      // Check if preferences exist
      final existing = await Supabase.instance.client
          .from(SupabaseConfig.userPreferencesTable)
          .select('id')
          .eq('user_id', userId)
          .maybeSingle();

      if (existing != null) {
        // Update existing
        await Supabase.instance.client
            .from(SupabaseConfig.userPreferencesTable)
            .update({
              'weekly_availability': weeklyAvailJson,
              'preferred_game_types': preferredGameTypes,
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('user_id', userId);
      } else {
        // Insert new
        await Supabase.instance.client
            .from(SupabaseConfig.userPreferencesTable)
            .insert({
              'user_id': userId,
              'weekly_availability': weeklyAvailJson,
              'preferred_game_types': preferredGameTypes,
              'created_at': DateTime.now().toIso8601String(),
              'updated_at': DateTime.now().toIso8601String(),
            });
      }
    } catch (_) {
      // user_preferences table does not exist in this environment — non-critical
      debugPrint('[profile] user_preferences unavailable, skipping save');
    }
  }

  // ============================================================================
  // SPORTS SECTION
  // ============================================================================

  /// Skill levels shown: only sports in the interests.
  Map<String, SkillLevel> _interestSkillEntries() {
    final interestSportEntries = <String, SkillLevel>{};
    for (final sport in _availableSports) {
      if (!_selectedInterests.contains(sport.id)) continue;
      final key = ProfileEditSports.keyOf(sport);
      interestSportEntries[key] = _selectedSports[key] ?? SkillLevel.beginner;
    }
    return interestSportEntries;
  }

  // ============================================================================
  // AVAILABILITY SECTION
  // ============================================================================

  void _showAddAvailabilityDialog(BuildContext context) {
    showAppSheet<void>(
      context: context,
      title: AppLocalizations.of(context).profile_edit_availability_add,
      detent: DabblerSheetDetent.content,
      builder: (_) => ProfileEditAddAvailabilitySheet(
        onAdd: (slot) {
          setState(() {
            _weeklyAvailability.add(slot);
            // Sort by day of week
            _weeklyAvailability.sort(
              (a, b) => a.dayOfWeek.compareTo(b.dayOfWeek),
            );
          });
        },
      ),
    );
  }

  // ============================================================================
  // DATE OF BIRTH
  // ============================================================================

  DateTime get _dobFirstDate => BirthDateLimits.earliest(DateTime.now());

  DateTime get _dobLastDate => BirthDateLimits.latest(DateTime.now());

  Future<void> _showDatePicker(BuildContext context) async {
    final now = DateTime.now();
    final initialDate =
        _dateOfBirth ?? DateTime(now.year - 25, now.month, now.day);

    final picked = await showBirthDateSheet(
      context: context,
      initialDate: initialDate,
      firstDate: _dobFirstDate,
      lastDate: _dobLastDate,
    );

    if (picked != null && mounted) {
      _setDateOfBirth(picked);
    }
  }

  /// Sets the date of birth and the age derived from it; null clears both.
  void _setDateOfBirth(DateTime? picked) {
    if (picked == null) {
      setState(() {
        _dateOfBirth = null;
        _ageController.clear();
      });
      return;
    }
    setState(() {
      _dateOfBirth = picked;
      _ageController.text = BirthDateLimits.ageOn(
        picked,
        DateTime.now(),
      ).toString();
    });
  }
}
