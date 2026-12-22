import 'package:dabbler/core/navigation/back_or_tab.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/class_models.dart';
import '../providers/classes_providers.dart';
import '../widgets/class_card.dart';
import '../widgets/class_formatters.dart';

/// Profile › My classes (design §6): Hosting (partners) and Booked, each
/// Upcoming or Past.
class MyClassesScreen extends ConsumerStatefulWidget {
  const MyClassesScreen({super.key});

  @override
  ConsumerState<MyClassesScreen> createState() => _MyClassesScreenState();
}

class _MyClassesScreenState extends ConsumerState<MyClassesScreen> {
  String? _role;
  String _when = 'upcoming';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // A cold load opens here before the profile has loaded: wait for the
    // persona before choosing Hosting or Booked.
    final pending = ref.watch(classesPersonaPendingProvider);
    final partner = ref.watch(isPartnerProvider);
    final role = _role ?? (partner ? 'hosting' : 'booked');
    final async = pending
        ? const AsyncValue<List<MyClassRow>>.loading()
        : ref.watch(myClassesProvider((role, _when)));
    return DabblerPage(
      topBar: DabblerNavigationTopBar.titled(
        title: l.classes_my,
        backLabel: AppLocalizations.of(context).auth_back,
        onBack: () => backOrTab(context),
      ),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(DabblerSpacing.space6),
        children: <Widget>[
          if (partner) ...<Widget>[
            DabblerTabs(
              variant: DabblerTabsVariant.segmented,
              fullWidth: true,
              value: role,
              onChanged: (v) => setState(() => _role = v),
              items: <DabblerTabItem>[
                DabblerTabItem(id: 'hosting', label: l.classes_hosting),
                DabblerTabItem(id: 'booked', label: l.classes_booked_tab),
              ],
            ),
            const DabblerGap.v(DabblerSpacing.space3),
          ],
          DabblerTabs(
            value: _when,
            fullWidth: true,
            onChanged: (v) => setState(() => _when = v),
            items: <DabblerTabItem>[
              DabblerTabItem(id: 'upcoming', label: l.classes_upcoming),
              DabblerTabItem(id: 'past', label: l.classes_past),
            ],
          ),
          const DabblerGap.v(DabblerSpacing.space4),
          ...async.when(
            loading: () => const <Widget>[Center(child: DabblerSpinner())],
            error: (_, __) => <Widget>[
              DabblerEmptyState.error(
                title: l.classes_load_failed,
                retryLabel: l.classes_retry,
                onRetry: () => ref.invalidate(myClassesProvider((role, _when))),
              ),
            ],
            data: (rows) => rows.isEmpty
                ? <Widget>[
                    DabblerEmptyState(
                      icon: 'calendar-1',
                      title: l.classes_my_empty,
                    ),
                  ]
                : <Widget>[
                    for (final r in rows)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          bottom: DabblerSpacing.space3,
                        ),
                        child: _MyClassRow(row: r, hosting: role == 'hosting'),
                      ),
                  ],
          ),
        ],
      ),
    );
  }
}

class _MyClassRow extends StatelessWidget {
  const _MyClassRow({required this.row, required this.hosting});

  final MyClassRow row;
  final bool hosting;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cancelled = row.status == 'cancelled';
    final ({String text, DabblerTextTone tone}) status;
    if (cancelled) {
      status = (
        text: l.classes_cancelled_by_coach,
        tone: DabblerTextTone.error,
      );
    } else if (hosting) {
      status = (
        text:
            '${l.classes_booked_of(row.bookedCount, row.capacity)} · '
            '${l.classes_paid_of(row.paidCount ?? 0, row.bookedCount)}',
        tone: DabblerTextTone.secondary,
      );
    } else {
      status = classStatusLine(
        l,
        myStatus: row.myStatus,
        position: row.myWaitlistPosition,
        spotsLeft: row.capacity - row.bookedCount,
      );
    }
    return DabblerCard(
      semanticLabel: row.title,
      onTap: () => context.push(
        hosting
            ? RoutePaths.classManage(row.classId)
            : RoutePaths.classDetail(row.classId),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: DabblerSpacing.space1,
        children: <Widget>[
          DabblerChip(
            label: row.isCourse ? l.classes_tag_course : l.classes_tag_class,
            emoji: row.sport.emoji,
            tag: true,
          ),
          DabblerText(row.title, style: DabblerType.headline),
          DabblerText(
            '${classDay(context, row.startAt)} · '
            '${classTime(context, row.startAt)}'
            '${row.placeLabel == null ? '' : ' · ${classPlaceLabel(l, row.placeLabel)}'}',
            style: DabblerType.footnote,
            tone: DabblerTextTone.secondary,
          ),
          if (row.isCourse &&
              row.sessionIndex != null &&
              row.sessionCount != null)
            DabblerText(
              l.classes_session_of(row.sessionIndex!, row.sessionCount!),
              style: DabblerType.footnote,
              tone: DabblerTextTone.tertiary,
            ),
          DabblerText(
            status.text,
            style: DabblerType.footnote,
            tone: status.tone,
          ),
        ],
      ),
    );
  }
}
