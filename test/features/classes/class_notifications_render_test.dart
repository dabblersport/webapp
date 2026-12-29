// KAN-1093: frame 5D, the Partner's class notices in the notification
// center, EN and AR. Each row draws the kind's icon tile, the 5D title and
// the 5D line, from the args `kan1082_notify` writes.
//
// Renders: --dart-define=CLASSES_SHOTS_DIR=<dir> (see classes_render_support).

import 'package:dabbler/features/notifications/data/models/notification_model.dart';
import 'package:dabbler/features/notifications/presentation/widgets/notif_actions.dart';
import 'package:dabbler/features/notifications/presentation/widgets/notif_row.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart'
    show myProfileIdProvider;
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';
import '../notifications/notif_row_support.dart' show FakeNotifActions;
import 'class_detail_frames_support.dart';
import 'classes_harness.dart';
import 'classes_render_support.dart';

AppNotification _row(
  String id,
  String kind,
  Map<String, dynamic> args, {
  required Duration ago,
  bool read = false,
}) => AppNotification(
  id: id,
  toUserId: 'me',
  kindKey: kind,
  title: 'server title',
  body: 'server body',
  args: <String, dynamic>{'entity_type': 'class', 'entity_id': 'c1', ...args},
  isRead: read,
  schemaVersion: 2,
  createdAt: DateTime.now().subtract(ago),
);

List<AppNotification> _rows(bool ar) {
  final jfs = ar ? 'مهارات كرة القدم للناشئين' : 'Junior Football Skills';
  return <AppNotification>[
    _row('n1', 'class.joined', <String, dynamic>{
      'title': jfs,
      'actor': ar ? 'عمر ك.' : 'Omar K.',
      'booked': 11,
      'capacity': 12,
    }, ago: const Duration(minutes: 2)),
    _row('n2', 'class.full', <String, dynamic>{
      'title': jfs,
      'n': 2,
    }, ago: const Duration(hours: 1)),
    _row(
      'n3',
      'class.partner_waitlist_moved',
      <String, dynamic>{
        'title': jfs,
        'actor': ar ? 'سارة م.' : 'Sara M.',
        'moved': ar ? 'آدم س.' : 'Adam S.',
      },
      ago: const Duration(hours: 3),
      read: true,
    ),
    _row(
      'n4',
      'class.payments_pending',
      <String, dynamic>{'title': jfs, 'n': 3},
      ago: const Duration(days: 1),
      read: true,
    ),
  ];
}

class _Page extends StatelessWidget {
  const _Page(this.rows);

  final List<AppNotification> rows;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DabblerPage(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsetsDirectional.only(top: 6),
          children: <Widget>[
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(horizontal: 18),
              child: DabblerRoundIconButton(
                icon: 'arrow-circle-left',
                semanticLabel: l.auth_back,
                onPressed: () {},
                borderOutside: true,
              ),
            ),
            const SizedBox(height: 12 + 18 - 6),
            for (final n in rows)
              NotificationRow(
                key: ValueKey<String>('row-${n.id}'),
                notification: n,
                onTap: () {},
              ),
          ],
        ),
      ),
    );
  }
}

void main() {
  setUpAll(loadRenderFonts);

  for (final locale in locales) {
    final ar = locale.languageCode == 'ar';
    final tag = ar ? 'AR' : 'EN';

    testWidgets('5D partner notifications ($tag)', (tester) async {
      await pumpDetailFrame(
        tester,
        ProviderScope(
          overrides: [
            notifActionHandlerProvider.overrideWithValue(FakeNotifActions()),
            myProfileIdProvider.overrideWith((ref) async => null),
          ],
          child: _Page(_rows(ar)),
        ),
        FrameDs(),
        locale,
      );
      final l = lookupAppLocalizations(locale);
      final jfs = ar ? 'مهارات كرة القدم للناشئين' : 'Junior Football Skills';
      expect(find.text(l.notif_t_class_joined), findsOneWidget);
      expect(find.text(l.notif_t_class_full), findsOneWidget);
      expect(find.text(l.notif_t_class_waitlist_moved), findsOneWidget);
      expect(find.text(l.notif_t_class_payments_pending), findsOneWidget);
      expect(
        find.text(
          l.notif_b_class_joined(ar ? 'عمر ك.' : 'Omar K.', jfs, '11', '12'),
        ),
        findsOneWidget,
      );
      expect(find.text(l.notif_b_class_full(jfs, 2)), findsOneWidget);
      expect(find.text(l.notif_b_class_payments_pending(3)), findsOneWidget);
      // The kind's tile leads each row, not the actor's avatar.
      expect(find.byType(DabblerNotificationIconTile), findsNWidgets(4));
      expect(find.byType(DabblerAvatar), findsNothing);
      await shootClasses(tester, '5D_$tag');
      await shootFrame(tester, '5D_$tag');
    });
  }
}
