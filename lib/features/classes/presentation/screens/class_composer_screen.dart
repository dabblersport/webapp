import 'package:dabbler/core/navigation/form_close.dart';
import 'package:dabbler/core/constants/timing/class_timing.dart';
import 'package:dabbler/core/system_ui/system_chrome_sync.dart';
import 'package:dabbler/core/utils/create_request_id.dart';
import 'package:dabbler/features/location/data/point_geocoder.dart';
import 'package:dabbler/features/location/providers/active_location_provider.dart';
import 'package:dabbler/features/meetups/presentation/widgets/meetup_pickers.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../domain/class_draft.dart';
import '../../domain/class_draft_edit.dart';
import '../../domain/class_models.dart';
import '../providers/classes_providers.dart';
import '../widgets/class_min_age_controller.dart';
import '../widgets/class_create_copy.dart';
import '../widgets/class_create_host.dart';
import '../widgets/class_create_name.dart';
import '../widgets/class_create_price.dart';
import '../widgets/class_create_schedule.dart';
import '../widgets/class_create_title_fit.dart';
import '../widgets/class_create_steps.dart';
import '../widgets/class_formatters.dart';
import '../widgets/class_venue_sheet.dart';

/// Create a class or course (KAN-1093, Creation design): the dark seven-step
/// flow — step 0's sport carousel, then type, place and level, schedule,
/// spots and price, name and description, and review. Partners only; the
/// server refuses anyone else (`not_partner`).
///
/// With [edit] it edits a published class or course: it opens on Place and
/// level, prefilled, keeps what the update RPCs don't take read-only, and
/// saves through `rpc_update_class` / `rpc_update_course`.
class ClassComposerScreen extends ConsumerStatefulWidget {
  const ClassComposerScreen({
    super.key,
    this.onPublished,
    this.draft,
    this.edit,
    this.onSaved,
    this.initialStep,
  });

  /// The class or course being edited, or null to create one.
  final ClassEdit? edit;

  /// Called after an edit is saved; defaults to going back.
  final VoidCallback? onSaved;

  /// Called with the new class or course id; defaults to opening it.
  final void Function(String id, bool isCourse)? onPublished;

  /// A prefilled draft (tests).
  final ClassDraft? draft;

  /// The step to open on (tests); see [ClassStep].
  final int? initialStep;

  @override
  ConsumerState<ClassComposerScreen> createState() =>
      _ClassComposerScreenState();
}

class _ClassComposerScreenState extends ConsumerState<ClassComposerScreen>
    implements ClassCreateHost {
  @override
  late final ClassEdit? edit = widget.edit;
  @override
  late final ClassDraft draft = edit?.draft ?? widget.draft ?? ClassDraft();
  final CreateRequestId _requestId = CreateRequestId();

  /// An edit starts on Place and level: sport and type are fixed.
  late final int _first = edit == null ? ClassStep.sport : ClassStep.place;
  late int _step = widget.initialStep ?? _first;
  bool _busy = false;

  /// Whether the next build of the name step refreshes the suggestion.
  bool _suggestOnEntry = false;
  int _suggestion = 0;

  /// The last suggested name and description: while the fields still hold
  /// them (or nothing), a later step's change refreshes them.
  String? _suggestedTitle;
  String? _suggestedDescription;

  bool get _nameSuggested =>
      draft.title.trim().isEmpty || draft.title == _suggestedTitle;
  bool get _descriptionSuggested =>
      draft.description.trim().isEmpty ||
      draft.description == _suggestedDescription;

  @override
  late final TextEditingController priceField = TextEditingController(
    text: _amount(draft.priceAed),
  );
  @override
  late final TextEditingController coursePriceField = TextEditingController(
    text: _amount(draft.coursePriceAed),
  );
  @override
  late final TextEditingController nameField = TextEditingController(
    text: draft.title,
  );
  @override
  late final TextEditingController descriptionField = TextEditingController(
    text: draft.description,
  );
  late final Map<ClassCreateDetail, TextEditingController> _details = {
    ClassCreateDetail.ages: ClassMinAgeController(draft.minAge),
    ClassCreateDetail.whatToBring: TextEditingController(
      text: draft.whatToBring,
    ),
    ClassCreateDetail.coachBio: TextEditingController(text: draft.coachBio),
  };
  @override
  late final Set<ClassCreateDetail> openDetails = <ClassCreateDetail>{
    if (draft.minAge != null) ClassCreateDetail.ages,
    if (draft.whatToBring.trim().isNotEmpty) ClassCreateDetail.whatToBring,
    if (draft.coachBio.trim().isNotEmpty) ClassCreateDetail.coachBio,
  };

  static String _amount(double? v) => v == null ? '' : classAmount(v);

  @override
  void initState() {
    super.initState();
    _enter(_step);
  }

  @override
  void dispose() {
    for (final c in <TextEditingController>[
      priceField,
      coursePriceField,
      nameField,
      descriptionField,
      ..._details.values,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  DateTime get now => ref.read(classesNowProvider)();

  @override
  String? get hostName => ref.read(classesHostNameProvider);

  @override
  List<ClassSport> get sports =>
      ref.read(classSportsProvider).valueOrNull ?? const <ClassSport>[];

  @override
  TextEditingController detailField(ClassCreateDetail detail) =>
      _details[detail]!;

  @override
  void update(VoidCallback change) => setState(() {
    change();
    // An edit after a failure makes the next Publish a new attempt.
    _requestId.clear();
  });

  List<ClassDraftError> _errorsOf(int step) =>
      edit?.errorsFor(step, now) ?? draft.errorsFor(step, now);

  /// Fills a step's defaults the first time the partner reaches it.
  void _enter(int step) {
    final d = draft;
    if (step == ClassStep.schedule && edit == null) {
      d.startMinutes ??= ClassTiming.defaultStartMinutes;
      if (d.date == null) {
        final n = now;
        final today = DateTime(n.year, n.month, n.day);
        final at = today.add(Duration(minutes: d.startMinutes!));
        d.date = at.isAfter(n)
            ? today
            : DateTime(today.year, today.month, today.day + 1);
      }
      if (d.isCourse && d.weekdays.isEmpty) d.weekdays.add(d.date!.weekday);
    }
    // The name step's suggestion is filled by build: its copy reads the
    // locale (see [_suggestOnEntry]).
    if (step == ClassStep.name) _suggestOnEntry = edit == null;
  }

  void _refreshSuggestion({bool force = false}) {
    if (draft.sport == null) return;
    if (force || _nameSuggested) {
      final names = classCreateNameSuggestions(
        context,
        draft,
        hostName: hostName,
      );
      if (names.isNotEmpty) {
        draft.title = _suggestedTitle = names[_suggestion % names.length];
        nameField.text = draft.title;
      }
    }
    if (_descriptionSuggested) {
      draft.description = _suggestedDescription = classCreateDescription(
        context,
        draft,
      );
      descriptionField.text = draft.description;
    }
  }

  @override
  void suggestAnother() => setState(() {
    _suggestion++;
    _refreshSuggestion(force: true);
  });

  @override
  void openDetail(ClassCreateDetail detail) =>
      setState(() => openDetails.add(detail));

  @override
  void goTo(int step) => setState(() {
    _step = step;
    _enter(step);
  });

  void _back() {
    if (_step > _first) {
      goTo(_step - 1);
    } else {
      closeForm(context, _leave);
    }
  }

  /// What the partner has put in: not the sport the carousel opens on, nor the
  /// name and description the flow suggests.
  List<Object?> _typed() => <Object?>[
    draft.type,
    if (edit != null || !_nameSuggested) draft.title else '',
    if (edit != null || !_descriptionSuggested) draft.description else '',
    draft.level,
    draft.placeKind,
    draft.venueSpaceId,
    draft.placeLabel,
    draft.pinLat,
    draft.pinLng,
    if (edit != null) ...<Object?>[
      draft.date,
      draft.startMinutes,
      draft.weekdays,
    ],
    draft.durationMinutes,
    draft.sessionCount,
    draft.capacity,
    draft.waitlistWhenFull,
    draft.bookingMode,
    priceField.text,
    coursePriceField.text,
    draft.sessionPriceOverride,
    for (final c in _details.values) c.text,
  ];

  void _leave() {
    final router = GoRouter.maybeOf(context);
    if (router == null) {
      Navigator.of(context).maybePop();
    } else {
      router.canPop() ? router.pop() : router.go(RoutePaths.classes);
    }
  }

  @override
  void chooseSport(int index) {
    final list = sports;
    if (index < 0 || index >= list.length) return;
    update(() {
      if (draft.sportId != list[index].id) {
        // Another sport's venues: the venue choice goes with the sport.
        draft.venueSpaceId = null;
        if (draft.placeKind == ClassPlaceKind.venue) draft.placeKind = null;
      }
      draft.sportId = list[index].id;
      draft.sport = list[index];
    });
  }

  @override
  void chooseVenue() {
    update(() => draft.placeKind = ClassPlaceKind.venue);
    if (draft.venueSpaceId == null) changeVenue();
  }

  @override
  Future<void> changeVenue() async {
    final sportId = draft.sportId;
    if (sportId == null) return;
    final ar = classesArabic(context);
    final s = await pickClassVenue(
      context,
      sportId: sportId,
      selectedId: draft.venueSpaceId,
    );
    if (s == null || !mounted) return;
    update(() {
      draft
        ..placeKind = ClassPlaceKind.venue
        ..venueSpaceId = s.id
        ..placeLabel = s.venueName(ar)
        ..venueLat = s.lat
        ..venueLng = s.lng;
    });
  }

  @override
  void choosePin() {
    if (draft.pinLat != null && draft.pinLng != null) {
      update(() {
        draft.placeKind = ClassPlaceKind.pin;
        draft.placeLabel = _pinLabel;
      });
      return;
    }
    final s = ref.read(activeLocationProvider).valueOrNull;
    final LatLng at = s is ActiveLocationReady
        ? LatLng(s.location.lat, s.location.lng)
        : classPinCentre(draft);
    update(() => draft.placeKind = ClassPlaceKind.pin);
    movePin(at);
  }

  /// The pin's place name, kept while the partner looks at a venue.
  String? _pinLabel;

  @override
  void movePin(LatLng point) {
    update(() {
      draft
        ..pinLat = point.latitude
        ..pinLng = point.longitude
        ..placeLabel = null;
      _pinLabel = null;
    });
    ref
        .read(pointGeocoderProvider)(point.latitude, point.longitude)
        .then((name) {
          if (!mounted ||
              name == null ||
              draft.pinLat != point.latitude ||
              draft.pinLng != point.longitude) {
            return;
          }
          _pinLabel = name;
          if (draft.placeKind == ClassPlaceKind.pin) {
            update(() => draft.placeLabel = name);
          }
        })
        .catchError((Object _) {});
  }

  @override
  Future<void> pickDate() async {
    final d = await pickMeetupDate(context, draft.date);
    if (d == null || !mounted) return;
    update(() => draft.date = d);
  }

  @override
  Future<void> pickTime() async {
    final m = draft.startMinutes;
    final t = await pickMeetupTime(
      context,
      m == null ? null : TimeOfDay(hour: m ~/ 60, minute: m % 60),
      minuteStep: ClassTiming.startMinuteStep,
    );
    if (t == null || !mounted) return;
    update(() => draft.startMinutes = t.hour * 60 + t.minute);
  }

  Future<void> _save(ClassEdit e) async {
    final l = AppLocalizations.of(context);
    if (!e.hasChanges) {
      _leave();
      return;
    }
    setState(() => _busy = true);
    final r = await ref.read(classesRepositoryProvider).update(e);
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold((f) => classToast(context, classErrorText(l, f)), (_) {
      classesRefreshAfterSave(ref, id: e.id, isCourse: e.isCourse);
      classToast(context, l.classes_saved, error: false);
      final done = widget.onSaved;
      done != null ? done() : _leave();
    });
  }

  Future<void> _publish() async {
    final l = AppLocalizations.of(context);
    for (var s = _first; s < ClassStep.review; s++) {
      if (_errorsOf(s).isNotEmpty) {
        goTo(s);
        return;
      }
    }
    final e = edit;
    if (e != null) return _save(e);
    setState(() => _busy = true);
    final pid = await ref.read(classActionsProvider).resolveProfileId();
    if (!mounted) return;
    if (pid == null) {
      setState(() => _busy = false);
      classToast(context, l.classes_err_not_authenticated);
      return;
    }
    final r = await ref
        .read(classesRepositoryProvider)
        .create(draft, pid, _requestId.begin());
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold((f) => classToast(context, classErrorText(l, f)), (id) {
      _requestId.clear();
      classesRefreshAfterSave(ref);
      classToast(context, l.classes_created, error: false);
      final done = widget.onPublished;
      if (done != null) {
        done(id, draft.isCourse);
      } else {
        context.pushReplacement(
          draft.isCourse
              ? RoutePaths.courseDetail(id)
              : RoutePaths.classDetail(id),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sportsAsync = ref.watch(classSportsProvider);
    final list = sportsAsync.valueOrNull ?? const <ClassSport>[];
    final d = draft;
    if (d.sport == null && list.isNotEmpty) {
      final known = list.where((s) => s.id == d.sportId);
      final s = known.isEmpty ? list.first : known.first;
      d
        ..sportId = s.id
        ..sport = s;
    }
    final step = _step;
    if (_suggestOnEntry && step == ClassStep.name && d.sport != null) {
      // The fields are built after this, with the suggestion already in.
      _suggestOnEntry = false;
      _refreshSuggestion();
    }
    final errors = _errorsOf(step);
    final last = step == ClassStep.review;
    final e = edit;
    final sport = classCreateSport(context, d.sport);

    final String label = switch (step) {
      ClassStep.sport => l.class_create_step0_label,
      ClassStep.type => sport,
      _ => classCreateLabel(context, d),
    };
    final String title = classCreateStepTitle(l, step);
    final String? hint = classCreateStepHint(l, step);
    final String continueLabel = switch (step) {
      ClassStep.sport => l.class_create_continue_sport(sport),
      ClassStep.review =>
        e != null
            ? l.classes_save_changes
            : d.isCourse
            ? l.class_create_publish_course
            : l.class_create_publish_class,
      _ => l.classes_continue,
    };
    final double gap = switch (step) {
      ClassStep.schedule when d.isCourse =>
        DabblerCreationFlowPage.courseScheduleBodyGap,
      ClassStep.price when d.isCourse =>
        DabblerCreationFlowPage.coursePriceBodyGap,
      _ => DabblerCreationFlowPage.defaultBodyGap,
    };
    final List<Widget> children = switch (step) {
      ClassStep.sport => const <Widget>[],
      ClassStep.type => classTypeStep(context, this),
      ClassStep.place => classPlaceStep(context, this),
      ClassStep.schedule => classScheduleStep(context, this),
      ClassStep.price => classPriceStep(context, this),
      ClassStep.name => classNameStep(context, this),
      _ => classReviewStep(context, this),
    };
    final Widget? body = step != ClassStep.sport
        ? null
        : sportsAsync.isLoading && list.isEmpty
        ? const Center(child: DabblerSpinner())
        : classSportCarousel(context, this);

    final bool enabled = errors.isEmpty && !_busy;
    // The flow is dark in every app theme, so the status and navigation bars
    // take the page's own colour while it is open.
    const theme = DabblerTheme.active;
    final Color ground = DabblerCreationStyle.forTheme(theme).page;
    return SystemChromeSurface(
      top: ground,
      bottom: ground,
      child: UnsavedInput(
        values: _typed,
        child: ClassCreateTitleFit(
          title: title,
          child: DabblerCreationFlowPage(
            key: ValueKey<int>(step),
            stepCount: e == null ? ClassStep.count : ClassStep.count - _first,
            stepIndex: step - _first,
            stepLabel: l.classes_step_of(
              step - _first + 1,
              e == null ? ClassStep.count : ClassStep.count - _first,
            ),
            label: label,
            title: title,
            navLabel: step == _first ? l.classes_close : l.auth_back,
            navKind:
                step == ClassStep.sport ||
                    (step == _first && !DabblerWindowSize.of(context).isPhone)
                ? DabblerCreationNavKind.close
                : DabblerCreationNavKind.back,
            onNav: _back,
            body: body,
            bodyPadding: step == ClassStep.sport
                ? const EdgeInsetsDirectional.only(
                    top: DabblerCreationFlowPage.sportCarouselTop,
                  )
                : DabblerCreationFlowPage.defaultBodyPadding,
            bodyGap: gap,
            hintStyle: step == ClassStep.sport
                ? DabblerType.caption1
                : DabblerType.captionNotif,
            nextHint: hint,
            disabledReason: errors.isEmpty
                ? null
                : classCreateErrorText(l, errors.first),
            continueLabel: continueLabel,
            onContinue: !enabled
                ? null
                : last
                ? _publish
                : () => goTo(step + 1),
            theme: theme,
            children: children,
          ),
        ),
      ),
    );
  }
}
