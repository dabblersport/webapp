// KAN-1091: Step 0 "Choose your sport" (Creation design, "Step 0 · Padel ·
// rest", "swipe transition", "selected", "Running → meetup", "3 sports").
// A full-width swipe slider of the viewer's sports, the current one large
// with its neighbours peeking, a page indicator, and Continue, which opens
// the existing Create game or Create meet-up flow with the sport chosen.

import 'package:dabbler/core/navigation/browser_back.dart';
import 'package:dabbler/core/navigation/form_close.dart';
import 'package:dabbler/widgets/load_error.dart';
import 'package:dabbler/core/utils/calendar_labels.dart';
import 'package:dabbler/app/app_router.dart' show rootNavigatorKey;
import 'package:dabbler/core/utils/sport_keys.dart';
import 'package:dabbler/data/models/social/sport.dart';
import 'package:dabbler/features/create_play/presentation/providers/create_play_providers.dart';
import 'package:dabbler/features/games/presentation/screens/game_composer_screen.dart';
import 'package:dabbler/features/meetups/presentation/providers/meetup_create_entry.dart';
import 'package:dabbler/features/meetups/presentation/screens/meetup_composer_screen.dart';
import 'package:dabbler/features/social/providers/post_providers.dart';
import 'package:dabbler/features/sports/presentation/widgets/sport_artwork.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Opens Step 0, the one entry to Create game and Create meet-up.
void openCreatePlay(BuildContext context) =>
    GoRouter.of(context).push(RoutePaths.createPlay);

/// Opens [sport]'s create flow (game or meet-up) with it preselected.
void openCreateFlow(BuildContext context, Sport sport, CreatePlayFlow flow) {
  switch (flow) {
    case CreatePlayFlow.meetup:
      showMeetupComposerSheet(context, initialSportId: sport.id);
    case CreatePlayFlow.game:
      showGameComposerSheet(context, initialSportId: sport.id);
  }
}

/// A page that already knows the sport (the Sport Overview page): skips
/// Step 0. A can-solo sport opens Create meet-up; any other sport, or one
/// missing from the active catalogue, opens the Create game route with it.
Future<void> openCreateForSportId(
  BuildContext context,
  WidgetRef ref,
  String sportId,
) async {
  final router = GoRouter.of(context);
  List<Sport> catalogue;
  try {
    catalogue = await ref.read(sportsProvider.future);
  } catch (_) {
    catalogue = const <Sport>[];
  }
  if (!context.mounted) return;
  final meetupsEnabled = ref.read(meetupsEnabledProvider);
  for (final s in catalogue) {
    if (s.id == sportId &&
        createPlayFlowFor(s, meetupsEnabled: meetupsEnabled) ==
            CreatePlayFlow.meetup) {
      return openCreateFlow(context, s, CreatePlayFlow.meetup);
    }
  }
  router.push(
    '${RoutePaths.createGame}?sport=${Uri.encodeQueryComponent(sportId)}',
  );
}

/// Called with the chosen sport and the flow it opens.
typedef CreatePlayContinue =
    void Function(BuildContext context, Sport sport, CreatePlayFlow flow);

/// Step 0: choose the sport, then the matching create flow opens.
class CreatePlayScreen extends ConsumerStatefulWidget {
  const CreatePlayScreen({
    super.key,
    this.onContinue,
    this.initialSportId,
    this.openFlow = openCreateFlow,
  });

  /// The sport to open on (a composer's "Change"); the first when null or
  /// not offered.
  final String? initialSportId;

  /// Replaces the default (close Step 0, open the flow's sheet). Tests.
  final CreatePlayContinue? onContinue;

  /// Opens the chosen flow's sheet once Step 0 has closed. Tests.
  final CreatePlayContinue openFlow;

  static const Key continueKey = ValueKey<String>('create_play_continue');

  @override
  ConsumerState<CreatePlayScreen> createState() => _CreatePlayScreenState();
}

class _CreatePlayScreenState extends ConsumerState<CreatePlayScreen> {
  /// The neighbours peek on both sides, as the frames draw them.
  static const double _viewport = 0.8;

  /// A neighbour sits a little smaller than the current sport.
  static const double _restScale = 0.92;

  /// Mouse and trackpad drags slide the cards too (desktop web), so the
  /// PageView's drag wins the gesture and a drag never reads as a tap.
  static const Set<PointerDeviceKind> _dragDevices = <PointerDeviceKind>{
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
    PointerDeviceKind.invertedStylus,
    PointerDeviceKind.unknown,
  };

  /// Made with the first list, so it can start on [initialSportId].
  PageController? _controller;
  int _index = 0;

  PageController get _pages => _controller!;

  PageController _ensurePages(List<Sport> list) {
    final existing = _controller;
    if (existing != null) return existing;
    final start = list.indexWhere((s) => s.id == widget.initialSportId);
    _index = start < 0 ? 0 : start;
    return _controller = PageController(
      viewportFraction: _viewport,
      initialPage: _index,
    );
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  /// Step 0 reached directly (a deep link, a bookmark, a reload) is the only
  /// route: there is nothing to pop back to, so Close goes home.
  void _close() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      GoRouter.of(context).go(RoutePaths.home);
    }
  }

  void _continue(Sport sport) {
    final flow = createPlayFlowFor(
      sport,
      meetupsEnabled: ref.read(meetupsEnabledProvider),
    );
    final custom = widget.onContinue;
    if (custom != null) return custom(context, sport, flow);
    // The flow's sheet opens over the page under Step 0, which closes first.
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      final host = rootNavigatorKey.currentContext ?? context;
      navigator.pop();
      widget.openFlow(host, sport, flow);
      sheetFollowsBack(navigator);
      return;
    }
    // Step 0 is the only route (reached directly): go home first, then open
    // the sheet over it once home is built, so the stack is never empty.
    final router = GoRouter.of(context);
    final open = widget.openFlow;
    final fallback = navigator.context;
    router.go(RoutePaths.home);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final host = rootNavigatorKey.currentContext ?? fallback;
      if (!host.mounted) return;
      open(host, sport, flow);
      sheetFollowsBack(Navigator.of(host, rootNavigator: true));
    });
  }

  String _name(BuildContext context, Sport s) => localizedSportName(
    AppLocalizations.of(context),
    languageCode: Localizations.localeOf(context).languageCode,
    key: s.sportKey,
    nameEn: s.nameEn,
    nameAr: s.nameAr,
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sports = ref.watch(createPlaySportsProvider(widget.initialSportId));
    // On a medium or wide window the form's panel is the width.
    return DabblerPageLayout(
      type: DabblerPageType.form,
      phoneColumn: true,
      topBar: DabblerNavigationTopBar.titled(
        title: l.create_play_header,
        backLabel: l.create_play_close,
        onBack: () => closeForm(context, _close),
      ),
      child: sports.when(
        loading: () =>
            const Center(child: DabblerSpinner(size: DabblerSpinnerSize.sm)),
        error: (e, _) => Center(
          child: LoadError(
            error: e,
            title: l.listing_load_sports_failed,
            onRetry: () => ref.invalidate(sportsProvider),
          ),
        ),
        data: (list) => list.isEmpty
            ? Center(
                child: DabblerText(
                  l.create_play_no_sports,
                  style: DabblerType.footnote,
                  tone: DabblerTextTone.secondary,
                ),
              )
            : _slider(context, list),
      ),
    );
  }

  Widget _slider(BuildContext context, List<Sport> list) {
    final l = AppLocalizations.of(context);
    final pages = _ensurePages(list);
    final index = _index.clamp(0, list.length - 1);
    final current = list[index];
    final meetup =
        createPlayFlowFor(
          current,
          meetupsEnabled: ref.watch(meetupsEnabledProvider),
        ) ==
        CreatePlayFlow.meetup;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: DabblerSpacing.screenGutter,
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: DabblerText(
                  l.create_play_title,
                  style: DabblerType.title1,
                ),
              ),
              Directionality(
                textDirection: TextDirection.ltr,
                child: DabblerText(
                  '${index + 1}/${list.length}',
                  style: DabblerType.footnote,
                  tone: DabblerTextTone.secondary,
                ),
              ),
            ],
          ),
        ),
        const DabblerGap.v(DabblerSpacing.space6),
        Expanded(
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(
              context,
            ).copyWith(dragDevices: _dragDevices),
            // An arrow moves the row by a card: its step is the cards' share.
            child: DabblerRailArrows(
              child: PageView.builder(
                controller: pages,
                itemCount: list.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, i) => AnimatedScale(
                  scale: i == index ? 1 : _restScale,
                  duration: DabblerMotion.reduceMotion(context)
                      ? Duration.zero
                      : DabblerMotion.slow,
                  curve: DabblerMotion.easeOut,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: DabblerSpacing.space2,
                    ),
                    child: _SportCard(
                      key: ValueKey<String>('create_play_sport_${list[i].id}'),
                      name: _name(context, list[i]),
                      sport: list[i],
                      meetup:
                          createPlayFlowFor(
                            list[i],
                            meetupsEnabled: ref.watch(meetupsEnabledProvider),
                          ) ==
                          CreatePlayFlow.meetup,
                      onTap: () => i == index
                          ? _continue(list[i])
                          : _pages.animateToPage(
                              i,
                              duration: DabblerMotion.pageTransition,
                              curve: DabblerMotion.easeOut,
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const DabblerGap.v(DabblerSpacing.space6),
        Center(
          child: DabblerPageDots(
            count: list.length,
            index: index,
            compactHitArea: true,
            semanticLabelBuilder: (i, n) => pageDotLabelOf(context, i, n),
            onSelected: (i) => _pages.animateToPage(
              i,
              duration: DabblerMotion.pageTransition,
              curve: DabblerMotion.easeOut,
            ),
          ),
        ),
        const DabblerGap.v(DabblerSpacing.space3),
        DabblerText(
          l.create_play_swipe_hint,
          style: DabblerType.caption1,
          tone: DabblerTextTone.tertiary,
          textAlign: TextAlign.center,
        ),
        const DabblerGap.v(DabblerSpacing.space6),
        Padding(
          padding: const EdgeInsetsDirectional.only(
            start: DabblerSpacing.space7,
            end: DabblerSpacing.space7,
            bottom: DabblerSpacing.space8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              DabblerText(
                meetup ? l.create_play_next_meetup : l.create_play_next_game,
                style: DabblerType.caption1,
                tone: DabblerTextTone.secondary,
                textAlign: TextAlign.center,
              ),
              const DabblerGap.v(DabblerSpacing.space3),
              DabblerButton(
                key: CreatePlayScreen.continueKey,
                label: l.create_play_continue(_name(context, current)),
                size: DabblerButtonSize.full,
                fullWidth: true,
                onPressed: () => _continue(current),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One sport in the slider: its art large, the flow badge and its name.
class _SportCard extends StatelessWidget {
  const _SportCard({
    super.key,
    required this.sport,
    required this.name,
    required this.meetup,
    required this.onTap,
  });

  final Sport sport;
  final String name;
  final bool meetup;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DabblerCard(
      variant: DabblerCardVariant.white,
      radius: DabblerRadius.xl,
      onTap: onTap,
      semanticLabel: name,
      padding: const EdgeInsetsDirectional.all(DabblerSpacing.space8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Center(
              child: SportArtwork(
                sportKey: sport.sportKey,
                size: DabblerSizing.iconXl * DabblerSpacing.space1,
              ),
            ),
          ),
          DabblerBadge(
            label: meetup ? l.create_play_meetup : l.create_play_team_game,
            tone: DabblerBadgeTone.primary,
            icon: DabblerIcon(
              meetup ? 'routing-2' : 'people',
              size: DabblerSizing.iconXs,
            ),
          ),
          const DabblerGap.v(DabblerSpacing.space3),
          DabblerText(
            name,
            style: DabblerType.displayScreen,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
