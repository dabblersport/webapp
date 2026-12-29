import 'package:dabbler/core/system_ui/system_chrome_sync.dart';
import 'package:dabbler/core/utils/avatar_url_resolver.dart';
import 'package:dabbler/core/utils/sport_background_assets.dart';
import 'package:dabbler/core/services/auth_service.dart';
import 'package:dabbler/features/auth_onboarding/domain/models/onboarding_intention.dart';
import 'package:dabbler/features/auth_onboarding/presentation/providers/onboarding_data_provider.dart';
import 'package:dabbler/features/auth_onboarding/presentation/providers/auth_providers.dart'
    show routerRefreshNotifier;
import 'package:dabbler/features/auth_onboarding/presentation/welcome_persona_words.dart';
import 'package:dabbler/features/auth_onboarding/presentation/welcome_sport_poster.dart';
import 'package:dabbler/features/location/location_intro/location_intro.dart';
import 'package:dabbler/features/profile/utils/persona_label.dart'
    show isPartnerPersona;
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// The welcome that closes onboarding (and follows adding a persona): who the
/// user is, the persona's principle, and what to remember — the "Complete"
/// frame of `Auth and Onboarding.dc.html`.
class WelcomeScreen extends StatefulWidget {
  final String displayName;

  /// The persona, or null when the route carried none: it is then read from
  /// the saved profile, and never assumed (KAN-1105).
  final String? personaType;
  final bool
  isFirstTime; // true = onboarding, false = returning user or add persona
  final bool isConversion; // true = converting from one persona type to another

  /// The DS key of the user's primary sport; its artwork fills the page when
  /// the design system has one.
  final String? primarySportKey;

  /// The [OnboardingIntention.key] chosen at sign-up, when the route has it.
  final String? onboardingIntention;

  /// Test seam: how the saved profile is read (default: the signed-in user's).
  @visibleForTesting
  final Future<Map<String, dynamic>?> Function()? savedProfileLoader;

  /// Test seam: how the saved primary sport is read when the route carried
  /// none (default: the signed-in user's profile).
  @visibleForTesting
  final WelcomeSavedSportLoader? savedSportLoader;

  const WelcomeScreen({
    super.key,
    required this.displayName,
    this.personaType,
    this.isFirstTime = true,
    this.isConversion = false,
    this.primarySportKey,
    this.onboardingIntention,
    this.savedProfileLoader,
    this.savedSportLoader,
  });

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  late final Future<Map<String, dynamic>?> _profileFuture;

  /// The primary sport whose poster fills the page. Null until it is known, so
  /// the normal background shows meanwhile and a wrong sport never flashes.
  String? _posterSportKey;

  @override
  void initState() {
    super.initState();
    _profileFuture = _readProfile();
    _resolvePosterSport();
    // KAN-597: a shared-link entry (including a first sign-up) does not stop on Welcome; it continues straight to the
    // item once this screen is up.
    if (routerRefreshNotifier.hasPendingDeepLink) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _continue();
      });
    }
  }

  /// The sign-up's selected sport arrives with the route; otherwise (Welcome
  /// Back, or extras missing) the saved primary sport is read from the
  /// profile. Adding a persona keeps its previous look.
  void _resolvePosterSport() {
    final fromRoute = welcomePosterAsset(widget.primarySportKey) == null
        ? null
        : widget.primarySportKey;
    if (fromRoute != null) {
      _posterSportKey = fromRoute;
      return;
    }
    if (widget.isConversion) return;
    final load = widget.savedSportLoader ?? loadSavedPrimarySportKey;
    load()
        .then((key) {
          if (!mounted || welcomePosterAsset(key) == null) return;
          setState(() => _posterSportKey = key);
        })
        .catchError((_) {});
  }

  /// The saved profile, or null when it cannot be read.
  Future<Map<String, dynamic>?> _readProfile() async {
    try {
      return await (widget.savedProfileLoader ?? _loadSavedProfile)();
    } catch (_) {
      return null;
    }
  }

  static Future<Map<String, dynamic>?> _loadSavedProfile() =>
      AuthService().getUserProfile(
        fields: const [
          'avatar_url',
          'display_name',
          'username',
          'persona_type',
          'onboarding_intention',
        ],
      );

  /// [type] when it names a persona, else null.
  static String? _knownPersona(String? type) {
    final t = type?.trim().toLowerCase();
    return const {
          'contributor',
          'player',
          'organiser',
          'socialiser',
          'partner',
          'host',
        }.contains(t)
        ? t
        : null;
  }

  /// The route's persona, else the saved profile's, else null.
  String? _persona(Map<String, dynamic>? profile) =>
      _knownPersona(widget.personaType) ??
      _knownPersona(profile?['persona_type'] as String?);

  /// The active persona's existing principle line, or null for an unknown
  /// persona (then the card shows the greeting alone).
  String? _returningQuote(AppLocalizations l, String? persona) {
    switch (persona) {
      case 'contributor':
      case 'player':
      case 'organiser':
      case 'socialiser':
        return l.persona_contributor_principle;
      case 'partner':
      case 'host':
        return l.persona_host_principle;
      default:
        return null;
    }
  }

  /// First word of the display name — presentation only.
  static String _firstName(String name) {
    final trimmed = name.trim();
    final space = trimmed.indexOf(RegExp(r'\s'));
    return space < 0 ? trimmed : trimmed.substring(0, space);
  }

  bool _continuing = false;

  /// Continue from Welcome / Welcome Back: the location introduction first
  /// (once per user on this device, never when the permission is already
  /// granted; the check reads the permission without requesting it), else Home.
  Future<void> _continue() async {
    if (_continuing) return;
    _continuing = true;
    // Decide first, while this screen is still the current route; then drop
    // the welcome guard and navigate in one step, so no router refresh sends
    // the user Home in between.
    final container = ProviderScope.containerOf(context, listen: false);
    // KAN-597: someone who came in through a shared link goes straight to the item: no location introduction.
    if (routerRefreshNotifier.hasPendingDeepLink) {
      routerRefreshNotifier.clearPostLoginWelcome(notify: false);
      context.go(RoutePaths.home);
      return;
    }
    // KAN-1105: a new partner's button opens Home, with no introduction first. A
    // persona still being read gets a bounded wait, so the button always works.
    var persona = _persona(null);
    if (persona == null) {
      persona = _persona(
        await _profileFuture.timeout(
          DabblerMotion.timeoutShort,
          onTimeout: () => null,
        ),
      );
      if (!mounted) return;
    }
    if (widget.isFirstTime && isPartnerPersona(persona)) {
      routerRefreshNotifier.clearPostLoginWelcome(notify: false);
      context.go(RoutePaths.home);
      return;
    }
    final show = await shouldShowLocationIntro(
      userId: container.read(locationIntroUserIdProvider),
      gateway: container.read(locationPermissionGatewayProvider),
      store: container.read(locationIntroStoreProvider),
      hasManualSetup: () =>
          deviceHasManualLocation(container.read(locationIntroUserIdProvider)),
    );
    if (!mounted) return;
    routerRefreshNotifier.clearPostLoginWelcome(notify: false);
    context.go(show ? RoutePaths.locationIntro : RoutePaths.home);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final returning = !widget.isFirstTime && !widget.isConversion;
    final Widget? background = welcomePosterBackground(_posterSportKey);

    return SystemChromeSurface.picture(
      top: sportBackgroundTopBrightness(_posterSportKey),
      child: FutureBuilder<Map<String, dynamic>?>(
        future: _profileFuture,
        builder: (context, snapshot) {
          final profile = snapshot.data;
          final avatarUrl = profile?['avatar_url'] as String?;
          final profileName = (profile?['display_name'] as String?)?.trim();
          final username = (profile?['username'] as String?)?.trim();
          final personaType = _persona(profile);
          final name = (profileName != null && profileName.isNotEmpty)
              ? profileName
              : widget.displayName;
          final identity = _identityPill(
            name: name,
            username: username,
            avatarUrl: avatarUrl,
            emoji: returning ? '\u{1F44B}' : '\u{1F389}',
          );

          // "Poster welcome back" / "Poster welcome": a pill with who is signed
          // in at the top, text cards resting on the sport poster, and the one
          // action inside the last card.
          if (returning) {
            final quote = _returningQuote(l10n, personaType);
            return DabblerFlowPage(
              leading: identity,
              background: background,
              spreadChildren: true,
              bodyTopPadding: DabblerSpacing.space4,
              bodyBottomPadding: DabblerSpacing.space9,
              content: <Widget>[
                const SizedBox.shrink(),
                _posterCard(
                  children: <Widget>[
                    // The frame greets by first name only.
                    DabblerText(
                      name.trim().isEmpty
                          ? l10n.welcome_screen_title_returning
                          : l10n.auth_welcome_back_title(_firstName(name)),
                      style: DabblerType.displayWelcome,
                    ),
                    if (quote != null) ...<Widget>[
                      const DabblerGap.v(DabblerSpacing.space3),
                      DabblerText(
                        quote,
                        style: DabblerType.leadLarge,
                        tone: DabblerTextTone.secondary,
                      ),
                    ],
                    const DabblerGap.v(DabblerSpacing.space4),
                    _action(l10n.auth_welcome_continue),
                  ],
                ),
              ],
            );
          }

          // KAN-1105: the persona is not known (yet, or its read failed): words
          // that are right for everyone, never another persona's.
          if (personaType == null) {
            return DabblerFlowPage(
              leading: identity,
              background: background,
              spreadChildren: true,
              bodyTopPadding: DabblerSpacing.space4,
              bodyBottomPadding: DabblerSpacing.space9,
              content: <Widget>[
                const SizedBox.shrink(),
                _posterCard(
                  children: <Widget>[
                    DabblerText(
                      l10n.welcome_screen_title_first_time,
                      style: DabblerType.displayWelcome,
                    ),
                    const DabblerGap.v(DabblerSpacing.space4),
                    _action(l10n.auth_welcome_continue),
                  ],
                ),
              ],
            );
          }

          final persona = welcomePersonaWords(
            l10n,
            personaType,
            _onboardingIntention(profile),
          );
          return DabblerFlowPage(
            leading: identity,
            background: background,
            spreadChildren: true,
            bodyTopPadding: DabblerSpacing.space4,
            bodyBottomPadding: DabblerSpacing.space9,
            content: <Widget>[
              _posterCard(
                vertical: DabblerSpacing.space6,
                gap: DabblerSpacing.space2,
                children: <Widget>[
                  DabblerText(
                    persona.headline,
                    style: DabblerType.displayWelcome,
                  ),
                  DabblerText(
                    persona.principle,
                    style: DabblerType.leadLarge,
                    tone: DabblerTextTone.secondary,
                  ),
                ],
              ),
              _posterCard(
                children: <Widget>[
                  DabblerIconList(
                    title: persona.listTitle,
                    items: persona.items,
                  ),
                  const DabblerGap.v(DabblerSpacing.space4),
                  _action(persona.cta),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  /// A white poster card: 24 corner, 21 padding, [gap] between its children.
  Widget _posterCard({
    required List<Widget> children,
    double vertical = DabblerSpacing.space7,
    double gap = DabblerSpacing.space3,
  }) {
    return DabblerCard(
      variant: DabblerCardVariant.white,
      borderOutside: true,
      radius: DabblerRadius.xxl,
      padding: EdgeInsets.symmetric(
        horizontal: DabblerSpacing.space7,
        vertical: vertical,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (int i = 0; i < children.length; i++) ...<Widget>[
            if (i > 0 && children[i] is! DabblerGap) DabblerGap.v(gap),
            children[i],
          ],
        ],
      ),
    );
  }

  Widget _action(String label) => DabblerButton(
    label: label,
    size: DabblerButtonSize.full,
    fullWidth: true,
    onPressed: _continue,
  );

  /// The pill at the top: avatar, name, @username and the greeting emoji.
  Widget _identityPill({
    required String name,
    required String? username,
    required String? avatarUrl,
    required String emoji,
  }) {
    return DabblerCard(
      variant: DabblerCardVariant.white,
      borderOutside: true,
      radius: DabblerRadius.pill,
      padding: const EdgeInsetsDirectional.fromSTEB(
        DabblerSpacing.space3,
        DabblerSpacing.space3,
        DabblerSpacing.space6,
        DabblerSpacing.space3,
      ),
      child: Row(
        children: <Widget>[
          DabblerAvatar(
            size: DabblerAvatarSize.lg,
            seed: name,
            imageUrl: avatarImageUrl(avatarUrl),
          ),
          const DabblerGap.h(DabblerSpacing.space5),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                DabblerText(
                  name,
                  style: DabblerType.rowTitle,
                  weight: DabblerTextWeight.medium,
                  tone: DabblerTextTone.primary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (username != null && username.isNotEmpty) ...<Widget>[
                  const DabblerGap.v(DabblerSpacing.space1),
                  // KAN-1074 D14: an LRM keeps "@" before the Latin handle
                  // in an Arabic line (isolates draw as a glyph on web).
                  DabblerText(
                    '\u200E@$username',
                    style: DabblerType.subheadline,
                    tone: DabblerTextTone.secondary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          const DabblerGap.h(DabblerSpacing.space3),
          ExcludeSemantics(
            child: DabblerText(emoji, style: DabblerType.title1),
          ),
        ],
      ),
    );
  }

  /// The intention chosen on step 2. Onboarding clears its data before it
  /// navigates here, so the route carries it; the saved profile answers when
  /// the persona came from it too, and the held onboarding data is the
  /// fallback. Null for a returning user.
  OnboardingIntention? _onboardingIntention(Map<String, dynamic>? profile) {
    final carried = OnboardingIntention.fromKey(
      widget.onboardingIntention ??
          (_knownPersona(widget.personaType) == null
              ? (profile?['onboarding_intention'] as String?)
              : null),
    );
    if (carried != null) return carried;
    try {
      final extra = GoRouterState.of(context).extra;
      final key = extra is Map ? extra['onboardingIntention'] : null;
      if (key is String) {
        for (final i in OnboardingIntention.values) {
          if (i.key == key) return i;
        }
      }
    } catch (_) {}
    try {
      return ProviderScope.containerOf(
        context,
        listen: false,
      ).read(onboardingDataProvider)?.onboardingIntention;
    } catch (_) {
      return null;
    }
  }
}
