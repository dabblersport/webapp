import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/class_models.dart';
import '../providers/classes_providers.dart';
import 'class_formatters.dart';

/// The manage view of one class (or one course session): booked, paid and
/// waitlist counts, the roster with a Paid toggle, the waitlist with
/// Promote (design §5). Every action is the server's to allow.
class ClassRosterView extends ConsumerStatefulWidget {
  const ClassRosterView({super.key, required this.classId});

  final String classId;

  static ValueKey<String> paidKey(String bookingId) =>
      ValueKey<String>('class-paid-$bookingId');
  static ValueKey<String> promoteKey(String profileId) =>
      ValueKey<String>('class-promote-$profileId');

  @override
  ConsumerState<ClassRosterView> createState() => _ClassRosterViewState();
}

class _ClassRosterViewState extends ConsumerState<ClassRosterView> {
  bool _busy = false;

  Future<void> _run(Future<String?> Function(AppLocalizations l) body) async {
    if (_busy) return;
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    final msg = await body(l);
    if (!mounted) return;
    setState(() => _busy = false);
    if (msg != null) classToast(context, msg);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(classRosterProvider(widget.classId));
    return async.when(
      loading: () => const Padding(
        padding: EdgeInsetsDirectional.all(DabblerSpacing.space6),
        child: Center(child: DabblerSpinner()),
      ),
      error: (_, __) => DabblerEmptyState.error(
        title: l.classes_err_generic,
        retryLabel: l.classes_retry,
        onRetry: () => ref.invalidate(classRosterProvider(widget.classId)),
      ),
      data: (r) => _body(context, r),
    );
  }

  Widget _body(BuildContext context, ClassRoster r) {
    final l = AppLocalizations.of(context);
    final actions = ref.read(classActionsProvider);
    Widget stat(String label, String value) => Expanded(
      child: DabblerCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            DabblerText(value, style: DabblerType.title2),
            DabblerText(
              label,
              style: DabblerType.footnote,
              tone: DabblerTextTone.secondary,
            ),
          ],
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          spacing: DabblerSpacing.space3,
          children: <Widget>[
            stat(l.classes_stat_booked, '${r.bookedCount}/${r.capacity}'),
            stat(l.classes_stat_paid, '${r.paidCount}/${r.bookedCount}'),
            stat(l.classes_stat_waitlist, '${r.waitlistCount}'),
          ],
        ),
        const DabblerGap.v(DabblerSpacing.space5),
        DabblerSection(
          title: l.classes_roster,
          subtitle: l.classes_paid_of(r.paidCount, r.bookedCount),
          children: <Widget>[
            if (r.booked.isEmpty)
              DabblerEmptyState(icon: 'people', title: l.classes_roster_empty)
            else
              DabblerListGroup(
                children: <Widget>[
                  for (final b in r.booked)
                    DabblerListRow(
                      leading: DabblerAvatar(
                        seed: b.displayName ?? b.profileId,
                        size: DabblerAvatarSize.sm,
                      ),
                      title: b.displayName ?? '',
                      subtitle: rosterRowSubtitle(
                        l,
                        b,
                        isCourse: r.courseId != null,
                      ),
                      trailing: DabblerToggle(
                        key: ClassRosterView.paidKey(b.bookingId ?? ''),
                        checked: b.paid,
                        semanticLabel: l.classes_paid,
                        disabled: _busy || b.bookingId == null,
                        onChanged: (v) => _run((l) async {
                          final res = await actions.markPaid(
                            r.classId,
                            b.bookingId!,
                            v,
                          );
                          return res.fold(
                            (f) => classErrorText(l, f),
                            (_) => null,
                          );
                        }),
                      ),
                    ),
                ],
              ),
          ],
        ),
        if (r.waitlist.isNotEmpty) ...<Widget>[
          const DabblerGap.v(DabblerSpacing.space5),
          DabblerSection(
            title: l.classes_stat_waitlist,
            subtitle: '${r.waitlist.length}',
            children: <Widget>[
              DabblerListGroup(
                children: <Widget>[
                  for (final w in r.waitlist)
                    DabblerListRow(
                      leading: DabblerAvatar(
                        seed: w.displayName ?? w.profileId,
                        size: DabblerAvatarSize.sm,
                      ),
                      overline: '#${w.rank ?? ''}',
                      title: w.displayName ?? '',
                      trailing: DabblerButton(
                        key: ClassRosterView.promoteKey(w.profileId),
                        label: l.classes_promote,
                        size: DabblerButtonSize.small,
                        disabled: _busy || !r.hasRoom || r.isCancelled,
                        onPressed: () => _run((l) async {
                          final res = await actions.promote(
                            r.classId,
                            w.profileId,
                          );
                          return res.fold(
                            (f) => classErrorText(l, f),
                            (_) => null,
                          );
                        }),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// The roster row's second line: Course or drop-in for a course session
/// (design §5C), then Paid.
String? rosterRowSubtitle(
  AppLocalizations l,
  RosterEntry b, {
  required bool isCourse,
}) {
  final parts = <String>[
    if (isCourse && b.kind == 'course') l.classes_tag_course,
    if (isCourse && b.kind == 'drop_in') l.classes_drop_in,
    if (b.paid) l.classes_paid,
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}
