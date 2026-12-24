import 'package:dabbler/core/navigation/back_or_tab.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/class_models.dart';
import '../providers/classes_providers.dart';
import '../widgets/class_form_parts.dart';
import '../widgets/my_class_card.dart';

/// Profile › My classes (design §6A, §6B): the back button and title, the
/// Hosting and Booked tabs, then Upcoming and Past, each a list
/// of class cards.
class MyClassesScreen extends ConsumerStatefulWidget {
  const MyClassesScreen({super.key});

  @override
  ConsumerState<MyClassesScreen> createState() => _MyClassesScreenState();
}

class _MyClassesScreenState extends ConsumerState<MyClassesScreen> {
  String? _role;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // A cold load opens here before the profile has loaded: wait for the
    // persona before choosing Hosting or Booked.
    final pending = ref.watch(classesPersonaPendingProvider);
    final partner = ref.watch(isPartnerProvider);
    final role = _role ?? (partner ? 'hosting' : 'booked');
    const loading = AsyncValue<List<MyClassRow>>.loading();
    final upcoming = pending
        ? loading
        : ref.watch(myClassesProvider((role, 'upcoming')));
    final past = pending
        ? loading
        : ref.watch(myClassesProvider((role, 'past')));
    final hosting = role == 'hosting';
    final host = hosting ? ref.watch(classesHostNameProvider) : null;

    List<Widget> section(String title, AsyncValue<List<MyClassRow>> rows) =>
        rows.when(
          loading: () => const <Widget>[Center(child: DabblerSpinner())],
          error: (_, __) => <Widget>[
            DabblerEmptyState.error(
              title: l.classes_load_failed,
              retryLabel: l.classes_retry,
              onRetry: () {
                ref.invalidate(myClassesProvider((role, 'upcoming')));
                ref.invalidate(myClassesProvider((role, 'past')));
              },
            ),
          ],
          data: (list) => list.isEmpty
              ? const <Widget>[]
              : <Widget>[
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      top: DabblerSpacing.space1,
                    ),
                    child: DabblerText(title, style: DabblerType.displayQuote),
                  ),
                  for (final r in list)
                    _MyClassTile(
                      row: r,
                      hosting: hosting,
                      hostName: host,
                      onTap: () => context.push(
                        hosting
                            ? RoutePaths.classManage(r.classId)
                            : RoutePaths.classDetail(r.classId),
                      ),
                    ),
                ],
        );

    final children = <Widget>[
      ...section(l.classes_upcoming, upcoming),
      ...section(l.classes_past, past),
    ];
    final empty =
        (upcoming.valueOrNull?.isEmpty ?? false) &&
        (past.valueOrNull?.isEmpty ?? false);
    return DabblerPage(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: DabblerSpacing.space6,
              end: DabblerSpacing.space6,
              top: DabblerSpacing.space2,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DabblerSpacing.space4,
              children: <Widget>[
                ClassTopRow(
                  title: l.classes_my,
                  backLabel: l.auth_back,
                  onBack: () => backOrTab(context),
                ),
                // Both tabs for everyone (frames 6A, 6B); a player opens on
                // Booked.
                DabblerTabs(
                  variant: DabblerTabsVariant.listing,
                  value: role,
                  fullWidth: true,
                  // `color:var(--muted)` on the unselected tab (6A, 6B).
                  mutedInactive: true,
                  onChanged: (v) => setState(() => _role = v),
                  items: <DabblerTabItem>[
                    DabblerTabItem(id: 'hosting', label: l.classes_hosting),
                    DabblerTabItem(id: 'booked', label: l.classes_booked_tab),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              // `padding:3px 18px 40px` (frames 6A, 6B).
              padding: const EdgeInsetsDirectional.only(
                start: DabblerSpacing.space6,
                end: DabblerSpacing.space6,
                top: DabblerSpacing.space1,
                bottom: DabblerSpacing.space9 + DabblerSpacing.space3,
              ),
              children: <Widget>[
                if (empty)
                  DabblerEmptyState(icon: 'calendar', title: l.classes_my_empty)
                else
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: DabblerSpacing.space4,
                    children: children,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One card; while `rpc_my_classes` lacks the level, price or host, they
/// come from the class's own detail, and the card shows what it has.
class _MyClassTile extends ConsumerWidget {
  const _MyClassTile({
    required this.row,
    required this.hosting,
    required this.hostName,
    required this.onTap,
  });

  final MyClassRow row;
  final bool hosting;
  final String? hostName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    var r = row;
    if (r.needsDetail) {
      final d = ref.watch(classDetailProvider(r.classId)).valueOrNull;
      if (d != null) r = r.withDetail(d);
    }
    return MyClassCard(
      row: r,
      hosting: hosting,
      hostName: hostName,
      onTap: onTap,
    );
  }
}
