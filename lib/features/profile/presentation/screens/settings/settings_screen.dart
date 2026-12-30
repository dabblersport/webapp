import 'package:dabbler/core/navigation/list_detail_section.dart';
import 'package:dabbler/utils/logger.dart';
import 'package:dabbler/core/errors/error_text.dart';
import 'package:dabbler/core/services/app_version_provider.dart';
import 'package:dabbler/core/utils/avatar_url_resolver.dart';
import 'package:dabbler/core/config/feature_flags.dart';
import 'package:dabbler/features/bench/presentation/widgets/bench_entry_points.dart';
import 'package:dabbler/features/profile/presentation/screens/settings/setting_sync_hint.dart';
import 'package:dabbler/core/sync/settings_sync_handlers.dart' show SettingKeys;
import 'package:dabbler/features/auth_onboarding/presentation/providers/auth_providers.dart';
import 'package:dabbler/core/services/auth_service.dart';
import 'package:dabbler/data/models/profile/user_profile.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/profile/presentation/screens/settings/header_collapse.dart';
import 'package:dabbler/features/profile/presentation/screens/settings/settings_profiles.dart';
import 'package:dabbler/features/profile/presentation/screens/settings/settings_search.dart';
import 'package:dabbler/features/profile/presentation/screens/settings/settings_sheets.dart';
import 'package:dabbler/features/profile/presentation/screens/settings/settings_tiles.dart';
import 'package:dabbler/features/auth_onboarding/presentation/providers/auth_profile_providers.dart'
    show currentUserIdProvider;
import 'package:dabbler/l10n/app_localizations.dart';

// ─── Screen ───────────────────────────────────────────────────────────────────

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
    with SettingsProfilesMixin<SettingsScreen> {
  final TextEditingController _searchController = TextEditingController();
  late final ScrollController _scroll = ScrollController(
    initialScrollOffset: sectionListOffset(context),
  );
  final FocusNode _searchFocus = FocusNode();
  late final HeaderCollapseController _collapse;
  String _searchQuery = '';
  String get _appVersion => ref.watch(appVersionProvider).valueOrNull ?? '';

  @override
  void initState() {
    super.initState();
    // KAN-601: the bar's reveal point is the hero's measured height, with
    // hysteresis; a focused search holds the compact bar
    // (`Settings.dc.html:1190-1192`).
    _collapse = HeaderCollapseController(_scroll);
    _searchFocus.addListener(
      () => _collapse.pinnedCompact = _searchFocus.hasFocus,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // The profile's own load asks for the privacy settings too.
      if (!mounted ||
          _loadedBeside() ||
          ref.read(currentUserProfileProvider) == null &&
              ref.read(initializeProfileDataProvider).isLoading) {
        return;
      }
      final uid = ref.read(currentUserIdProvider);
      if (uid != null) {
        ref.read(privacyControllerProvider.notifier).loadPrivacySettings(uid);
      }
    });
  }

  /// Beside an open item the privacy settings may be on screen already, or be
  /// loading for it: the menu does not ask for them a second time.
  bool _loadedBeside() => switch (sectionOpenItem(context)) {
    null => false,
    '/settings/privacy' || '/settings/account' => true,
    _ => ref.read(privacyControllerProvider).settings != null,
  };

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocus.dispose();
    _collapse.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final email = AuthService().getCurrentUser()?.email ?? '';
    // The same active-profile source the Profile header reads, so both
    // surfaces show one avatar (KAN-600).
    final activeProfile = ref.watch(currentUserProfileProvider);
    // Opened by its address, no page before it loaded the profile, and the row
    // showed a stand-in portrait (KAN-1137).
    if (activeProfile == null) ref.watch(initializeProfileDataProvider);
    final avatarName = activeProfile?.getDisplayName() ?? '';
    final searching = _searchQuery.isNotEmpty;
    return ListenableBuilder(
      listenable: _collapse,
      builder: (context, _) => _buildPage(
        context,
        l10n,
        email,
        activeProfile,
        avatarName,
        searching,
      ),
    );
  }

  Widget _buildPage(
    BuildContext context,
    AppLocalizations l10n,
    String email,
    UserProfile? activeProfile,
    String avatarName,
    bool searching,
  ) {
    return DabblerPage(
      maxContentWidth: DabblerPageLayout.contentWidthOf(
        DabblerWindowSize.of(context),
        DabblerPageType.listAndDetail,
        phoneColumn: true,
      ),
      topBar: DabblerNavigationTopBar.titled(
        title: l10n.settings_header_title,
        backLabel: AppLocalizations.of(context).auth_back,
        onBack: sectionBack(context, () => context.pop()),
        scrollController: _scroll,
        titleRevealOffset: _collapse.revealOffset,
        heroTint: true,
        actions: [
          DabblerNavigationAction(
            icon: 'information',
            label: l10n.settings_header_help_tooltip,
            onPressed: () => openInSection(context, '/help/contact'),
          ),
        ],
      ),
      body: CustomScrollView(
        controller: _scroll,
        slivers: [
          SliverToBoxAdapter(
            child: MeasuredHeader(
              onHeight: _collapse.measure,
              child: DabblerSettingsHeader(
                versionLabel: l10n.settings_version_label(_appVersion),
                title: l10n.settings_header_title,
                subtitle: l10n.settings_hero_subtitle,
                identity: DabblerInputRow(
                  flat: true,
                  showDivider: false,
                  onTap: () => openInSection(context, '/settings/account'),
                  leading: DabblerAvatar(
                    seed: avatarName.isNotEmpty ? avatarName : 'User',
                    imageUrl: avatarImageUrl(activeProfile?.avatarUrl),
                    size: DabblerAvatarSize.md,
                  ),
                  title: email.isEmpty
                      ? l10n.settings_item_account_management_title
                      : email,
                  subtitle: l10n.settings_identity_subtitle,
                  trailing: const DabblerChevron(circled: true),
                ),
              ),
            ),
          ),
          // The search stays under the bar while the list scrolls.
          PinnedMeasuredSliver(
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                DabblerSpacing.space5,
                DabblerSpacing.space6,
                DabblerSpacing.space5,
                DabblerSpacing.space3,
              ),
              child: DabblerSearchField(
                clearLabel: AppLocalizations.of(context).sfx_clear,
                controller: _searchController,
                focusNode: _searchFocus,
                placeholder: l10n.settings_search_hint,
                onChanged: (value) {
                  setState(() => _searchQuery = value.trim().toLowerCase());
                },
                onCleared: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                DabblerSpacing.space5,
                DabblerSpacing.space3,
                DabblerSpacing.space5,
                DabblerSpacing.space10,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (searching)
                    SettingsSearchResults(
                      results: _searchEntries(
                        context,
                      ).where((e) => e.matches(_searchQuery)).toList(),
                    )
                  else ...[
                    const SettingSyncHint([
                      SettingKeys.theme,
                      SettingKeys.language,
                      SettingKeys.region,
                    ]),
                    SettingsTiles(
                      onLanguageRegion: () =>
                          showSettingsLanguageRegionSheet(context, ref),
                    ),
                    if (FeatureFlags.benchMode) ...[
                      const DabblerGap.v(DabblerSpacing.space6),
                      const BenchSettingsRow(),
                    ],
                    const DabblerGap.v(DabblerSpacing.space6),
                    buildProfileSection(context),
                    _buildAboutSection(context),
                    const DabblerGap.v(DabblerSpacing.space6),
                    _buildSignOutSection(context),
                    _buildVersionInfo(context),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Everything the root can reach, for the search list.
  List<SettingsSearchEntry> _searchEntries(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    SettingsSearchEntry route(
      String icon,
      String label,
      String path,
      String to, [
      List<String> terms = const [],
    ]) => SettingsSearchEntry(
      icon: icon,
      label: label,
      path: path,
      terms: terms,
      onTap: () => openInSection(context, to),
    );
    return [
      route(
        'edit',
        l10n.profile_btn_edit,
        l10n.settings_path_profiles,
        '/profile/edit',
        ['profile', 'name', 'photo', 'avatar', 'bio'],
      ),
      route(
        'profile-circle',
        l10n.settings_item_account_management_title,
        l10n.settings_path_account,
        '/settings/account',
        ['email', 'password', 'security', 'login'],
      ),
      route(
        'shield-tick',
        l10n.settings_tile_privacy_preset,
        l10n.settings_path_privacy,
        '/settings/privacy',
        ['privacy', 'safety'],
      ),
      route(
        'slash',
        l10n.settings_tile_blocked,
        l10n.settings_path_privacy_safety,
        '/settings/privacy',
        ['block', 'blocked', 'users'],
      ),
      route(
        'notification',
        l10n.settings_tile_notifications,
        l10n.settings_tile_notifications,
        '/settings/notifications',
        ['push', 'email', 'alerts'],
      ),
      route(
        'colorfilter',
        l10n.settings_item_theme_title,
        l10n.settings_path_appearance,
        '/settings/theme',
        ['dark', 'light', 'appearance'],
      ),
      route(
        'location',
        l10n.settings_tile_location,
        l10n.settings_path_root,
        '/settings/location',
        ['saved', 'places', 'home', 'work', 'gym', 'city', 'area', 'gps'],
      ),
      SettingsSearchEntry(
        icon: 'translate',
        label: l10n.settings_item_language_title,
        path: l10n.settings_tile_language_region,
        terms: const ['locale', 'arabic', 'english'],
        onTap: () => showSettingsLanguageRegionSheet(context, ref),
      ),
      SettingsSearchEntry(
        icon: 'clock',
        label: l10n.settings_time_format_title,
        path: l10n.settings_tile_language_region,
        terms: const ['time', 'clock', '12', '24', 'hour'],
        onTap: () => showSettingsLanguageRegionSheet(context, ref),
      ),
      SettingsSearchEntry(
        icon: 'global',
        label: l10n.settings_item_country_title,
        path: l10n.settings_tile_language_region,
        terms: const ['country', 'region', 'egypt', 'uae', 'saudi', 'morocco'],
        onTap: () => showSettingsLanguageRegionSheet(context, ref),
      ),
      route(
        'document-text',
        l10n.settings_item_terms_title,
        l10n.settings_about_title,
        '/about/terms',
        ['legal', 'conditions'],
      ),
      route(
        'shield-tick',
        l10n.settings_item_privacy_policy_title,
        l10n.settings_about_title,
        '/about/privacy',
        ['legal', 'data'],
      ),
      route(
        'code',
        l10n.settings_item_licenses_title,
        l10n.settings_about_title,
        '/about/licenses',
        ['legal', 'open', 'source'],
      ),
      SettingsSearchEntry(
        icon: 'logout',
        label: l10n.settings_sign_out_title,
        path: l10n.settings_path_root,
        onTap: _showSignOutDialog,
      ),
    ];
  }

  Widget _buildAboutSection(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: DabblerSpacing.space6),
      child: DabblerRowGroup(
        header: l10n.settings_section_about,
        children: [
          DabblerInputRow(
            flat: true,
            showDivider: false,
            onTap: () => showSettingsAboutSheet(context),
            leading: leadingIcon('information'),
            title: l10n.settings_about_title,
            subtitle: l10n.settings_about_subtitle,
            value: l10n.settings_version_label(_appVersion),
            trailing: const DabblerChevron(circled: true),
          ),
        ],
      ),
    );
  }

  Widget _buildSignOutSection(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DabblerRowGroup(
      children: [
        DabblerInputRow(
          flat: true,
          showDivider: false,
          onTap: _showSignOutDialog,
          leading: const DabblerIcon('logout'),
          tone: DabblerInputRowTone.destructive,
          title: l10n.settings_sign_out_title,
          subtitle: l10n.settings_sign_out_subtitle,
        ),
      ],
    );
  }

  Widget _buildVersionInfo(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.all(DabblerSpacing.space8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DabblerText(
            l10n.settings_version_app_name,
            style: DabblerType.subheadline,
            weight: DabblerTextWeight.semibold,
            tone: DabblerTextTone.secondary,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: DabblerSpacing.space1),
          DabblerText(
            l10n.settings_version_label(_appVersion),
            style: DabblerType.caption1,
            tone: DabblerTextTone.secondary,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: DabblerSpacing.space1),
          DabblerText(
            l10n.settings_version_copyright,
            style: DabblerType.caption1,
            tone: DabblerTextTone.tertiary,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  void _showSignOutDialog() => showSettingsSignOutSheet(context, _signOut);

  Future<void> _signOut() async {
    try {
      // Show loading indicator
      showDabblerDialog<void>(
        context: context,
        builder: (_) => const Center(child: DabblerSpinner()),
      );

      // Prefer SimpleAuthNotifier (independent of unimplemented AuthRepository).
      try {
        await ref.read(simpleAuthProvider.notifier).signOut();
      } on UnimplementedError catch (_) {
        // Fallback: direct AuthService sign out if provider path not ready
        await AuthService().signOut();
        routerRefreshNotifier.notifyAuthStateChanged();
      }

      // Both signOut paths above already notify the router, which redirects
      // to /landing. Dismiss the loading dialog on the next frame (KAN-99).
      _dismissLoadingDialog();
    } catch (e, st) {
      Logger.error('signOut failed', e, st);
      _dismissLoadingDialog();
      if (mounted) {
        toast(
          errorText(
            AppLocalizations.of(context),
            e,
            fallback: AppLocalizations.of(context).settings_sign_out_error,
          ),
          tone: DabblerToastTone.error,
        );
      }
    }
  }

  void _dismissLoadingDialog() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final navigator = Navigator.of(context, rootNavigator: true);
      if (navigator.canPop()) navigator.pop();
    });
  }
}
