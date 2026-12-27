import 'package:dabbler/core/navigation/back_or_tab.dart';
import 'package:dabbler/features/explore/presentation/widgets/history_page.dart';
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
import '../widgets/my_class_tile.dart';

/// Classes history (design §6, KAN-1116), opened from the History button of
/// the Classes page: past classes only, newest first, under their day. A
/// Partner has Hosted (6A) and Attended (6B); a Contributor sees the classes
/// they attended, with no tabs (6C).
class ClassHistoryScreen extends ConsumerStatefulWidget {
  const ClassHistoryScreen({super.key});

  @override
  ConsumerState<ClassHistoryScreen> createState() => _ClassHistoryScreenState();
}

class _ClassHistoryScreenState extends ConsumerState<ClassHistoryScreen> {
  String _tab = 'hosting';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // A cold load opens here before the profile has loaded: wait for the
    // persona before choosing the tabs.
    final pending = ref.watch(classesPersonaPendingProvider);
    final partner = ref.watch(isPartnerProvider);
    final role = partner ? _tab : 'booked';
    // The frames write one size for both scripts.
    return DabblerDrawnType(
      child: HistoryPage(
        title: l.classes_history_title,
        backLabel: l.auth_back,
        onBack: () => backOrTab(context),
        naturalTabs: true,
        tabs: <DabblerTabItem>[
          if (partner && !pending) ...<DabblerTabItem>[
            DabblerTabItem(id: 'hosting', label: l.classes_history_hosted),
            DabblerTabItem(id: 'booked', label: l.classes_history_attended),
          ],
        ],
        tab: role,
        onTab: (v) => setState(() => _tab = v),
        child: pending
            ? const Center(child: DabblerSpinner())
            : _History(key: ValueKey<String>(role), role: role),
      ),
    );
  }
}

class _History extends ConsumerWidget {
  const _History({super.key, required this.role});

  final String role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final hosting = role == 'hosting';
    final provider = classHistoryProvider(role);
    final host = hosting ? ref.watch(classesHostNameProvider) : null;
    return HistoryBody<MyClassRow>(
      list: ref.watch(provider),
      plainEmptyWell: true,
      copy: (
        empty: l.classes_history_empty,
        failed: l.classes_load_failed,
        moreFailed: l.classes_history_more_failed,
        retry: l.classes_retry,
      ),
      onRetry: () => ref.invalidate(provider),
      onMore: () => ref.read(provider.notifier).loadMore(),
      rowsOf: (rows) => <Widget>[
        for (final (i, r) in rows.indexed) ...<Widget>[
          if (i == 0 || !_sameDay(rows[i - 1].startAt, r.startAt))
            Padding(
              // `margin-top:4px` on a day heading.
              padding: const EdgeInsetsDirectional.only(
                top: DabblerClassFrame.dayHeadingTop,
              ),
              child: DabblerText(
                classDay(context, r.startAt),
                style: DabblerType.displayLabel,
              ),
            ),
          MyClassTile(
            row: r,
            hosting: hosting,
            hostName: host,
            history: true,
            onTap: () => context.push(
              hosting
                  ? RoutePaths.classManage(r.classId)
                  : RoutePaths.classDetail(r.classId),
            ),
          ),
        ],
      ],
    );
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
