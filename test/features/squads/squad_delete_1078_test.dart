// KAN-1078 item 3: deleting a squad lands on the Squads list, not on
// "This squad isn't available.".

import 'package:dabbler/features/squads/presentation/screens/squad_detail_screen.dart';
import 'package:dabbler/l10n/app_localizations_en.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'squads_fakes.dart';

void main() {
  testWidgets('sole founder deletes → Squads list', (tester) async {
    final l = AppLocalizationsEn();
    final repo = FakeSquadsRepo()
      ..squads = [squad()]
      ..members = {
        'sq1': [member(me, myProfile, role: 'captain')],
      };
    await pumpSquads(
      tester,
      const SquadDetailScreen(squadId: 'sq1'),
      repo: repo,
    );
    await tester.ensureVisible(find.byKey(const ValueKey('squad-delete')));
    await tester.tap(find.byKey(const ValueKey('squad-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('squad-delete-confirm')));
    await tester.pumpAndSettle();

    expect(repo.calls, ['delete:$myProfile']);
    expect(find.text('squads-list'), findsOneWidget);
    expect(find.text(l.squads_not_found), findsNothing);
  });
}
