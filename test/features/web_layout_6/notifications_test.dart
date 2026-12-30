// What a real browser showed of Notifications on a wide window (KAN-1127).
import 'dart:async';

import 'package:dabbler/core/config/supabase_config.dart';
import 'package:dabbler/core/services/active_profile_id_resolver.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/notifications/presentation/widgets/notif_list_states.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../web_layout_4/app_support.dart';

void main() {
  setUpAll(initApp);

  testWidgets('the log loads when the profile is seeded while it loads', (
    t,
  ) async {
    ActiveProfileIdResolver.instance.clear();
    final gate = Completer<void>();
    answer = (r) async {
      final path = r.url.path;
      if (r.url.queryParameters.containsKey('is_active')) await gate.future;
      if (!path.endsWith(SupabaseConfig.rpcGetActivityFeed)) return null;
      return [
        {
          'id': 'a1',
          'subject_type': 'game',
          'subject_id': 'g1',
          'verb': 'joined',
          'time_bucket': 'past',
          'happened_at': DateTime.now().toIso8601String(),
          'priority': 1,
        },
      ];
    };
    addTearDown(() => answer = null);
    await openApp(t, size: wide, at: RoutePaths.notifications);
    expect(find.byType(NotifLoadingView), findsWidgets);
    // The app finds out who is signed in while the page is already loading.
    ProviderScope.containerOf(
      t.element(find.byType(DabblerPageLayout).first),
    ).read(activeProfileTypeProvider.notifier).state = 'contributor';
    await settle(t);
    gate.complete();
    await settle(t);
    expect(find.byType(NotifLoadingView), findsNothing);
    expect(find.text('Joined game'), findsOneWidget);
    await closeApp(t);
  });
}
