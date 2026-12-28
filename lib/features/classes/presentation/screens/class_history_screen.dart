import 'package:dabbler/core/navigation/back_or_tab.dart';
import 'package:dabbler/features/explore/domain/history_record.dart';
import 'package:dabbler/features/explore/presentation/widgets/history_boxes.dart';
import 'package:dabbler/features/explore/presentation/widgets/history_page.dart';
import 'package:dabbler/features/sports/presentation/providers/my_sports_provider.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/class_models.dart';
import '../providers/class_history_providers.dart';
import '../providers/classes_providers.dart';
import '../widgets/class_formatters.dart';
import '../widgets/class_history_card.dart';

/// Classes history (`Classes & Courses.dc.html`, KAN-1119): the viewer's
/// classes, coming, past and cancelled, under a dashboard whose boxes filter
/// them. A Partner has the classes they host, a Contributor the ones they
/// booked.
class ClassHistoryScreen extends ConsumerWidget {
  const ClassHistoryScreen({super.key, this.filter = HistoryFilter.all});

  /// The box to open on (`?filter=`).
  final HistoryFilter filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    // A cold load opens here before the profile has loaded: wait for the
    // account type before choosing the boxes.
    final pending = ref.watch(classesPersonaPendingProvider);
    final partner = ref.watch(isPartnerProvider);
    final host = partner ? ref.watch(classesHostNameProvider) : null;
    return HistoryPage<MyClassRow>(
      copy: (
        title: l.classes_history_title,
        empty: l.classes_history_none,
        failed: l.classes_load_failed,
        retry: l.classes_retry,
      ),
      onBack: () => backOrTab(context),
      filter: filter,
      record: pending
          ? const AsyncLoading<List<HistoryEvent<MyClassRow>>>()
          : ref.watch(classHistoryProvider),
      boxes: classHistoryBoxes(l, partner: partner),
      sports: ref.watch(mySportsNowProvider).sportsIn(SportSection.classes),
      dayOf: (day) => classDay(context, day),
      cardOf: (e, {required showDay}) => ClassHistoryCard(
        event: e,
        partner: partner,
        showDay: showDay,
        hostName: host,
        onTap: () => context.push(
          partner ? RoutePaths.classManage(e.id) : RoutePaths.classDetail(e.id),
        ),
      ),
      onRetry: () => ref.invalidate(classHistoryProvider),
      emptyAction: partner
          ? (
              label: l.classes_history_create,
              onPressed: () => context.push(RoutePaths.createClass),
            )
          : (
              label: l.classes_history_browse,
              onPressed: () => context.go(RoutePaths.classes),
            ),
    );
  }
}

/// The dashboard's boxes, in the frame's order.
List<HistoryBox> classHistoryBoxes(
  AppLocalizations l, {
  required bool partner,
}) => <HistoryBox>[
  HistoryBox(
    filter: HistoryFilter.all,
    label: l.classes_history_all,
    tone: DabblerStatTileTone.brand,
    accent: DabblerSportAccent.activeRamp,
  ),
  HistoryBox(
    filter: HistoryFilter.upcoming,
    label: l.history_upcoming,
    title: l.classes_history_list_upcoming,
    tone: DabblerStatTileTone.info,
  ),
  HistoryBox(
    filter: HistoryFilter.completed,
    label: l.history_completed,
    title: l.classes_history_list_completed,
    tone: DabblerStatTileTone.amber,
  ),
  HistoryBox(
    filter: partner ? HistoryFilter.everyonePaid : HistoryFilter.paid,
    label: partner ? l.classes_history_everyone_paid : l.classes_history_paid,
    title: partner
        ? l.classes_history_everyone_paid
        : l.classes_history_list_paid,
    tone: DabblerStatTileTone.brand,
    accent: DabblerSportAccent.all,
  ),
  HistoryBox(
    filter: partner ? HistoryFilter.paymentMissing : HistoryFilter.notPaid,
    label: partner
        ? l.classes_history_payment_missing
        : l.classes_history_not_paid,
    title: partner
        ? l.classes_history_payment_missing
        : l.classes_history_list_not_paid,
    tone: DabblerStatTileTone.accent,
  ),
  HistoryBox(
    filter: HistoryFilter.cancelled,
    label: l.history_cancelled,
    title: l.classes_history_list_cancelled,
    tone: DabblerStatTileTone.card,
  ),
];
