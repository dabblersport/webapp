import 'package:dabbler/core/utils/create_request_id.dart';
import 'package:dabbler/features/meetups/presentation/widgets/meetup_pickers.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart' show TimeOfDay;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/class_draft.dart';
import '../providers/classes_providers.dart';
import '../widgets/class_composer_steps.dart';
import '../widgets/class_formatters.dart';

/// Create class (KAN-1086, design §4): a full-screen five-step flow, type →
/// details → schedule → capacity, mode and prices → review and publish.
/// Partners only; the server refuses anyone else (`not_partner`).
class ClassComposerScreen extends ConsumerStatefulWidget {
  const ClassComposerScreen({super.key, this.onPublished, this.draft});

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
  static const int _steps = 5;
  late final ClassDraft _d = widget.draft ?? ClassDraft();
  final CreateRequestId _requestId = CreateRequestId();
  int _step = 1;
  bool _showErrors = false;
  bool _busy = false;

  List<ClassDraftError> get _errors =>
      _d.errorsFor(_step, ref.read(classesNowProvider)());

  void _changed() => setState(() {
    // An edit after a failure makes the next Publish a new attempt.
    _requestId.clear();
  });

  void _back() {
    if (_step > 1) {
      setState(() {
        _step--;
        _showErrors = false;
      });
    } else {
      context.canPop() ? context.pop() : context.go(RoutePaths.classes);
    }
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
      if (_d.errorsFor(s, ref.read(classesNowProvider)()).isNotEmpty) {
        setState(() {
          _step = s;
          _showErrors = true;
        });
        return;
      }
    }
    final pid = ref.read(classesProfileIdProvider);
    if (pid == null) {
      classToast(context, l.classes_err_not_authenticated);
      return;
    }
    setState(() => _busy = true);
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

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final errors = _showErrors ? _errors : const <ClassDraftError>[];
    final Widget body = switch (_step) {
      1 => ClassTypeStep(draft: _d, onChanged: _changed),
      2 => ClassDetailsStep(
        draft: _d,
        errors: errors,
        onChanged: _changed,
        onPickPlace: _pickPlace,
      ),
      3 => ClassScheduleStep(
        draft: _d,
        errors: errors,
        onChanged: _changed,
        onPickDate: _pickDate,
        onPickTime: _pickTime,
      ),
      4 => ClassCapacityStep(draft: _d, errors: errors, onChanged: _changed),
      _ => _review(context),
    };
    final last = _step == _steps;
    return DabblerPage(
      topBar: DabblerNavigationTopBar.titled(
        title: _step == _steps ? l.classes_review : l.nav_create_class,
        onBack: _back,
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(DabblerSpacing.space6),
        children: <Widget>[
          DabblerText(
            l.classes_step_of(_step, _steps),
            style: DabblerType.footnote,
            tone: DabblerTextTone.secondary,
          ),
          const DabblerGap.v(DabblerSpacing.space2),
          DabblerProgressBar(value: _step / _steps),
          const DabblerGap.v(DabblerSpacing.space5),
          body,
          const DabblerGap.v(DabblerSpacing.space6),
          DabblerButton(
            key: ClassComposerScreen.continueKey,
            label: last
                ? (_d.isCourse
                      ? l.classes_publish_course
                      : l.classes_publish_class)
                : l.classes_continue,
            fullWidth: true,
            loading: _busy,
            disabled: _busy,
            onPressed: last ? _publish : _continue,
          ),
        ],
      ),
    );
  }

  Widget _review(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sports = ref.watch(classSportsProvider).valueOrNull ?? const [];
    final ar = classesArabic(context);
    String sportName = '';
    for (final s in sports) {
      if (s.id == _d.sportId) sportName = s.name(ar);
    }
    final level = classLevelLabel(l, _d.level?.name);
    final start = _d.startAt;
    final String when;
    if (_d.isCourse) {
      final days = classWeekdays(context, _d.weekdays.toList());
      final first = _d.date == null ? '' : classShortDay(context, _d.date!);
      when = start == null
          ? ''
          : l.classes_schedule_line(
              days,
              classTime(context, start),
              _d.durationMinutes,
              l.classes_sessions_count(_d.sessionCount),
              first,
            );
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
    Widget row(String overline, String title, int step) => DabblerListRow(
      overline: overline,
      title: title,
      trailing: DabblerTextLink(
        label: l.classes_edit,
        onPressed: () => setState(() => _step = step),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DabblerSpacing.space4,
      children: <Widget>[
        DabblerText(_d.title.trim(), style: DabblerType.title2),
        DabblerListGroup(
          children: <Widget>[
            row(
              _d.isCourse ? l.classes_tag_course : l.classes_tag_class,
              [sportName, ?level].join(' · '),
              2,
            ),
            row(l.classes_location, _d.placeLabel ?? '', 2),
            row(l.classes_schedule, when, 3),
            row(l.classes_capacity, l.classes_players_count(_d.capacity), 4),
            if (_d.isCourse)
              row(l.classes_booking_mode, classModeLabel(l, _d.bookingMode), 4),
            row(l.classes_prices, prices, 4),
          ],
        ),
        DabblerText(
          l.classes_pay_note_partner,
          style: DabblerType.footnote,
          tone: DabblerTextTone.secondary,
        ),
      ],
    );
  }
}
