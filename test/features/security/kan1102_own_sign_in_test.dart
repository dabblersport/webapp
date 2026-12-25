// KAN-1102 (9): the new-sign-in notice for this device's own session offers
// neither "This was me" nor "Not me" (the server refuses both on it); a
// notice about another device still offers both.
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../notifications/notif_row_support.dart';

void main() {
  for (final locale in const <Locale>[Locale('en'), Locale('ar')]) {
    final tag = locale.languageCode;
    testWidgets('own sign-in shows no answers; another device does ($tag)', (
      tester,
    ) async {
      final (l, _) = await pumpRows(
        tester,
        [
          notif('security.new_signin', id: 'own', args: {'sign_in_id': 's-me'}),
          notif(
            'security.new_signin',
            id: 'other',
            args: {'sign_in_id': 's-other'},
          ),
        ],
        locale: locale,
        currentSignInId: 's-me',
      );
      await tester.pump();
      List<String> actions(String id) => tester
          .widget<DabblerNotificationCard>(
            inRow(id, find.byType(DabblerNotificationCard)),
          )
          .actions
          .map((a) => a.label)
          .toList();
      expect(actions('own'), isEmpty);
      expect(
        actions('other'),
        containsAll(<String>[
          l.notif_action_this_was_me,
          l.notif_action_not_me,
        ]),
      );
    });
  }
}
