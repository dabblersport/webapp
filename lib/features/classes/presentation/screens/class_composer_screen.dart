import 'package:dabbler/core/constants/timing/class_timing.dart';
import 'package:dabbler/core/utils/create_request_id.dart';
import 'package:dabbler/features/location/presentation/widgets/point_picker_sheet.dart';
import 'package:dabbler/features/meetups/presentation/widgets/meetup_pickers.dart';
import 'package:dabbler/utils/transitions/app_sheet_route.dart';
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
import '../providers/classes_providers.dart';
import '../widgets/class_composer_review.dart';
import '../widgets/class_composer_steps.dart';
import '../widgets/class_form_parts.dart';
import '../widgets/class_formatters.dart';

/// Create class (KAN-1086, design §4): a full-screen five-step flow, type →
/// details → schedule → capacity, mode and prices → review and publish.
/// Partners only; the server refuses anyone else (`not_partner`).
///
/// With [edit] it edits a published class or course: it opens on the
/// details, prefilled, keeps the fields the update RPCs don't take
/// read-only, and saves through `rpc_update_class` / `rpc_update_course`.
class ClassComposerScreen extends ConsumerStatefulWidget {
  const ClassComposerScreen({
    super.key,
    this.onPublished,
    this.draft,
    this.edit,
    this.onSaved,
  });

  /// The class or course being edited, or null to create one.
  final ClassEdit? edit;

  /// Called after an edit is saved; defaults to going back.
  final VoidCallback? onSaved;

  /// Called with the new class or course id; defaults to opening it.
  final void Function(String id, bool isCourse)? onPublished;

  /// A prefilled draft (tests).
  final ClassDraft? draft;

  static const continueKey = ValueKey<String>('class-composer-continue');

  @override
  ConsumerState<ClassComposerScreen> createState() =>
      _ClassComposerScreenState();
}

class _ClassComposerScreenState extends ConsumerState<ClassComposerScreen> {
  late final ClassEdit? _edit = widget.edit;
  late final ClassDraft _d = _edit?.draft ?? widget.draft ?? ClassDraft();
  final CreateRequestId _requestId = CreateRequestId();

  /// An edit skips step 1: the type of a published class is fixed.
  late final int _first = _edit == null ? 1 : 2;
  static const int _last = 5;
  late int _step = _first;
  bool _showErrors = false;
  bool _busy = false;

  List<ClassDraftError> _errorsOf(int step) {
    final now = ref.read(classesNowProvider)();
    return _edit?.errorsFor(step, now) ?? _d.errorsFor(step, now);
  }

  List<ClassDraftError> get _errors => _errorsOf(_step);

  void _changed() => setState(() {
    // An edit after a failure makes the next Publish a new attempt.
    _requestId.clear();
  });

  void _back() {
    if (_step > _first) {
      setState(() {
        _step--;
        _showErrors = false;
      });
    } else {
      _leave();
    }
  }

  void _leave() {
    final router = GoRouter.maybeOf(context);
    if (router == null) {
      Navigator.of(context).maybePop();
    } else {
      router.canPop() ? router.pop() : router.go(RoutePaths.classes);
    }
  }

  Future<void> _save(ClassEdit edit) async {
    final l = AppLocalizations.of(context);
    if (!edit.hasChanges) {
      _leave();
      return;
    }
    setState(() => _busy = true);
    final r = await ref.read(classesRepositoryProvider).update(edit);
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold((f) => classToast(context, classErrorText(l, f)), (_) {
      if (edit.isCourse) {
        ref.invalidate(courseDetailProvider(edit.id));
      } else {
        ref.invalidate(classDetailProvider(edit.id));
        ref.invalidate(classRosterProvider(edit.id));
      }
      ref.invalidate(classListProvider);
      ref.invalidate(myClassesProvider);
      classToast(context, l.classes_saved, error: false);
      final done = widget.onSaved;
      done != null ? done() : _leave();
    });
  }

  void _continue() {
    if (_errors.isNotEmpty) {
      setState(() => _showErrors = true);
      return;
    }
    setState(() {
      _step++;
      _showErrors = false;
    });
  }

  Future<void> _publish() async {
    final l = AppLocalizations.of(context);
    for (var s = 2; s <= 4; s++) {
      if (_errorsOf(s).isNotEmpty) {
        setState(() {
          _step = s;
          _showErrors = true;
        });
        return;
      }
    }
    final edit = _edit;
    if (edit != null) return _save(edit);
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
        .create(_d, pid, _requestId.begin());
    if (!mounted) return;
    setState(() => _busy = false);
    r.fold((f) => classToast(context, classErrorText(l, f)), (id) {
      _requestId.clear();
      ref.invalidate(classListProvider);
      ref.invalidate(myClassesProvider);
      classToast(context, l.classes_created, error: false);
      final done = widget.onPublished;
      if (done != null) {
        done(id, _d.isCourse);
      } else {
        context.pushReplacement(
          _d.isCourse
              ? RoutePaths.courseDetail(id)
              : RoutePaths.classDetail(id),
        );
      }
    });
  }

  Future<void> _pickPlace() async {
    final p = await pickMeetupPlace(context, null);
    if (p == null || !mounted) return;
    setState(() {
      _d.placeLabel = p.name;
      _d.pinLat = p.lat;
      _d.pinLng = p.lng;
      _requestId.clear();
    });
  }

  /// Drops the pin on a map (KAN-1086 QA): the point picker the Set location
  /// drawer uses, in pick mode.
  Future<void> _pickOnMap() async {
    final l = AppLocalizations.of(context);
    final lat = _d.pinLat;
    final lng = _d.pinLng;
    await showAppSheet<void>(
      context: context,
      title: l.classes_location_map,
      detent: DabblerSheetDetent.content,
      builder: (_) => PointPickerSheet(
        initial: lat == null || lng == null ? null : LatLng(lat, lng),
        onPicked: (lat, lng, label) {
          if (!mounted) return;
          setState(() {
            _d.placeLabel = label ?? l.location_point_selected;
            _d.pinLat = lat;
            _d.pinLng = lng;
            _requestId.clear();
          });
        },
      ),
    );
  }

  Future<void> _pickDate() async {
    final d = await pickMeetupDate(context, _d.date);
    if (d == null || !mounted) return;
    setState(() => _d.date = d);
    _changed();
  }

  Future<void> _pickTime() async {
    final m = _d.startMinutes;
    final t = await pickMeetupTime(
      context,
      m == null ? null : TimeOfDay(hour: m ~/ 60, minute: m % 60),
    );
    if (t == null || !mounted) return;
    setState(() => _d.startMinutes = t.hour * 60 + t.minute);
    _changed();
  }

  Future<void> _pickDuration() async {
    final l = AppLocalizations.of(context);
    final mins = await showDabblerSheet<int>(
      context: context,
      title: l.classes_duration,
      detent: DabblerSheetDetent.content,
      builder: (sheet) => DabblerSheetBody(
        children: <Widget>[
          Wrap(
            spacing: DabblerSpacing.space2,
            runSpacing: DabblerSpacing.space2,
            children: <Widget>[
              for (final m in ClassTiming.durationChoices)
                DabblerChip(
                  label: l.classes_duration_min(m),
                  selected: _d.durationMinutes == m,
                  onTap: () => Navigator.of(sheet).pop(m),
                ),
            ],
          ),
        ],
      ),
    );
    if (mins == null || !mounted) return;
    setState(() => _d.durationMinutes = mins);
    _changed();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final errors = _showErrors ? _errors : const <ClassDraftError>[];
    final Widget body = switch (_step) {
      1 => ClassTypeStep(draft: _d, onChanged: _changed),
      2 => ClassDetailsStep(
        draft: _d,
        locked: _edit != null,
        errors: errors,
        onChanged: _changed,
        onPickPlace: _pickPlace,
        onPickOnMap: _pickOnMap,
      ),
      3 => ClassScheduleStep(
        draft: _d,
        locked: _edit?.scheduleLocked ?? false,
        errors: errors,
        onChanged: _changed,
        onPickDate: _pickDate,
        onPickTime: _pickTime,
        onPickDuration: _pickDuration,
      ),
      4 => ClassCapacityStep(
        draft: _d,
        errors: errors,
        onChanged: _changed,
        modeLocked: _edit != null,
        priceLocked: _edit?.priceLocked ?? false,
      ),
      _ => _review(context),
    };
    final last = _step == _last;
    final edit = _edit;
    final String title = switch (_step) {
      1 => l.classes_what_running,
      2 =>
        edit == null
            ? l.classes_tag_class
            : (edit.isCourse ? l.classes_edit_course : l.classes_edit_class),
      3 => l.classes_schedule,
      4 => l.classes_capacity,
      _ => edit != null ? l.classes_review_changes : l.classes_review,
    };
    return DabblerPage(
      bottomBar: ClassStickyBar(
        child: DabblerButton(
          key: ClassComposerScreen.continueKey,
          label: last
              ? (edit != null
                    ? l.classes_save_changes
                    : _d.isCourse
                    ? l.classes_publish_course
                    : l.classes_publish_class)
              : l.classes_continue,
          size: DabblerButtonSize.medium,
          fullWidth: true,
          loading: _busy,
          disabled: _busy,
          onPressed: last ? _publish : _continue,
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          ClassFlowHeader(
            step: _step - _first + 1,
            count: _last - _first + 1,
            stepLabel: l.classes_step_of(
              _step - _first + 1,
              _last - _first + 1,
            ),
            title: title,
            closeLabel: _step > _first ? l.auth_back : l.classes_close,
            onClose: _step > _first ? _back : _leave,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsetsDirectional.only(
                start: DabblerSpacing.space6,
                end: DabblerSpacing.space6,
                top: DabblerSpacing.space1,
                bottom: DabblerSpacing.space8,
              ),
              children: <Widget>[body],
            ),
          ),
        ],
      ),
    );
  }

  Widget _review(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sports = ref.watch(classSportsProvider).valueOrNull ?? const [];
    final ar = classesArabic(context);
    var sport = _d.sport;
    for (final s in sports) {
      if (s.id == _d.sportId) sport = s;
    }
    final level = classLevelLabel(l, _d.level?.name);
    final start = _d.startAt;
    final String when;
    if (_d.isCourse) {
      when = classScheduleSummary(context, _d) ?? '';
    } else {
      when = start == null
          ? ''
          : '${classDay(context, start)} · ${classTime(context, start)} · '
                '${l.classes_duration_min(_d.durationMinutes)}';
    }
    final prices = <String>[
      if (!_d.isCourse && _d.priceAed != null) classPrice(l, _d.priceAed!),
      if (_d.isCourse &&
          _d.bookingMode.allowsCourse &&
          _d.coursePriceAed != null)
        classPrice(l, _d.coursePriceAed!),
      if (_d.isCourse &&
          _d.bookingMode.allowsDropIn &&
          _d.dropInPriceAed != null)
        classPrice(l, _d.dropInPriceAed!),
    ].join(' · ');
    final locked = _edit?.scheduleLocked ?? false;
    Widget row(String label, String value, int step) => ClassReviewRow(
      label: label,
      value: value,
      editLabel: l.classes_edit,
      onEdit: step == 3 && locked ? null : () => setState(() => _step = step),
    );
    return composerColumn(<Widget>[
      ClassReviewCard(
        draft: _d,
        sport: sport,
        hostName: ref.watch(classesHostNameProvider),
      ),
      ClassListCard(
        rows: <Widget>[
          row(l.classes_sport, [sport?.name(ar) ?? '', ?level].join(' · '), 2),
          row(l.classes_location, classPlaceLabel(l, _d.placeLabel) ?? '', 2),
          row(l.classes_schedule, when, 3),
          row(l.classes_capacity, l.classes_players_count(_d.capacity), 4),
          if (_d.isCourse)
            row(l.classes_booking_mode, classModeLabel(l, _d.bookingMode), 4),
          row(l.classes_prices, prices, 4),
        ],
      ),
    ]);
  }
}
