import 'package:dabbler/core/errors/error_text.dart';
import 'package:dabbler/widgets/load_error.dart';
import 'package:dabbler/core/utils/avatar_url_resolver.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/class_models.dart';
import '../providers/classes_providers.dart';
import 'class_form_parts.dart';
import 'class_formatters.dart';
import 'class_frame_metrics.dart';

/// The manage lists of one class (or one course session): the roster card
/// with a Paid toggle per player and the waitlist card with Promote (design
/// §5A, §5C). Every action is the server's to allow.
class ClassRosterView extends ConsumerStatefulWidget {
  const ClassRosterView({
    super.key,
    required this.classId,
    this.title,
    this.free = false,
  });

  final String classId;

  /// The roster card's title; "Roster" when null. A course session shows
  /// "Session 3 · Mon 12 Jan" (5C).
  final String? title;

  /// A free class has no payments: no paid count, no Paid toggles.
  final bool free;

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
      skipError: isConnectionError(async.error),
      loading: () => const Padding(
        padding: EdgeInsetsDirectional.all(DabblerSpacing.space6),
        child: Center(child: DabblerSpinner()),
      ),
      error: (e, _) => LoadError(
        error: e,
        title: l.classes_err_generic,
        retryLabel: l.classes_retry,
        onRetry: () => ref.invalidate(classRosterProvider(widget.classId)),
      ),
      data: (r) => _body(context, r),
    );
  }

  Widget _body(BuildContext context, ClassRoster r) {
    final l = AppLocalizations.of(context);
    final colors = DabblerColors.of(context);
    final actions = ref.read(classActionsProvider);
    final canPromote = !_busy && r.hasRoom && !r.isCancelled;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DabblerSpacing.space4,
      children: <Widget>[
        ClassListCard(
          header: ClassListHeader(
            title: widget.title ?? l.classes_roster,
            trailing: widget.free
                ? null
                : DabblerText(
                    l.classes_paid_of(r.paidCount, r.bookedCount),
                    style: DabblerType.captionNotif,
                    weight: DabblerTextWeight.semibold,
                    tone: DabblerTextTone.success,
                  ),
          ),
          rows: <Widget>[
            if (r.booked.isEmpty)
              Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  vertical: DabblerSpacing.space3,
                ),
                child: DabblerText(
                  l.classes_roster_empty,
                  style: DabblerType.smallTight,
                  tone: DabblerTextTone.tertiary,
                ),
              ),
            for (final b in r.booked)
              _PersonRow(
                name: b.displayName ?? '',
                seed: b.displayName ?? b.profileId,
                avatarUrl: b.avatarUrl,
                sub: rosterRowSubtitle(l, b, isCourse: r.courseId != null),
                trailing: widget.free
                    ? null
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: ClassFrame.gapRow,
                        children: <Widget>[
                          DabblerText(
                            l.classes_paid,
                            style: DabblerType.tag,
                            weight: DabblerTextWeight.semibold,
                            tone: DabblerTextTone.tertiary,
                          ),
                          DabblerToggle(
                            // The 44x26 switch; the 44 target is hit-test only.
                            compactHitArea: true,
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
                        ],
                      ),
              ),
          ],
        ),
        if (r.waitlist.isNotEmpty)
          ClassListCard(
            header: ClassListHeader(
              title: l.classes_stat_waitlist,
              trailing: ClassPill(
                label: '${r.waitlist.length}',
                fill: colors.warning.surface,
                ink: colors.warning.strong,
              ),
            ),
            rows: <Widget>[
              for (final w in r.waitlist)
                _PersonRow(
                  rank: '#${w.rank ?? ''}',
                  name: w.displayName ?? '',
                  seed: w.displayName ?? w.profileId,
                  avatarUrl: w.avatarUrl,
                  trailing: Semantics(
                    button: true,
                    enabled: canPromote,
                    child: DabblerTabStop.pressable(
                      key: ClassRosterView.promoteKey(w.profileId),
                      borderRadius: DabblerRadius.smAll,
                      onTap: canPromote
                          ? () => _run((l) async {
                              final res = await actions.promote(
                                r.classId,
                                w.profileId,
                              );
                              return res.fold(
                                (f) => classErrorText(l, f),
                                (_) => null,
                              );
                            })
                          : null,
                      child: DabblerText(
                        l.classes_promote,
                        style: DabblerType.captionNotif,
                        weight: DabblerTextWeight.semibold,
                        tone: canPromote
                            ? DabblerTextTone.brand
                            : DabblerTextTone.tertiary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

/// One row of a roster card: the optional rank, the avatar, the name over
/// an optional muted line, and the trailing control.
class _PersonRow extends StatelessWidget {
  const _PersonRow({
    this.rank,
    required this.name,
    required this.seed,
    this.avatarUrl,
    this.sub,
    this.trailing,
  });

  final String? rank;
  final String name;
  final String seed;
  final String? avatarUrl;
  final String? sub;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.symmetric(
      vertical: DabblerSpacing.space3,
    ),
    child: Row(
      spacing: ClassFrame.gapRow,
      children: <Widget>[
        if (rank != null)
          DabblerText(
            rank!,
            style: DabblerType.captionNotif,
            weight: DabblerTextWeight.bold,
            tone: DabblerTextTone.tertiary,
          ),
        DabblerAvatar(
          // A `ds:` avatar carries its own seed, as on the host's row.
          seed: extractDsAvatarSeed(avatarUrl) ?? seed,
          imageUrl: avatarImageUrl(avatarUrl),
          size: DabblerAvatarSize.sm,
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              DabblerText(
                name,
                style: DabblerType.smallTight,
                weight: DabblerTextWeight.semibold,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (sub != null)
                DabblerText(
                  sub!,
                  style: DabblerType.tag,
                  weight: DabblerTextWeight.regular,
                  tone: DabblerTextTone.tertiary,
                ),
            ],
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

/// The roster row's second line on a course session (design §5C): Course
/// or drop-in.
String? rosterRowSubtitle(
  AppLocalizations l,
  RosterEntry b, {
  required bool isCourse,
}) {
  if (!isCourse) return null;
  return switch (b.kind) {
    'course' => l.classes_tag_course,
    'drop_in' => l.classes_price_drop_in,
    _ => null,
  };
}
