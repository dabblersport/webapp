// KAN-1096: Settings > Language & region > Time format, EN and AR.
import 'package:dabbler/core/providers/time_format_provider.dart';
import 'package:dabbler/features/profile/presentation/screens/settings/settings_screen.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../home/home_test_harness.dart';
import 'settings_render_support.dart';
import 'settings_test_overrides.dart';

void main() {
  setUpAll(() async {
    await initHomeTestSupabase();
    await signInFakeUser();
    await loadSettingsFonts();
  });

  for (final (locale, title, labels) in const [
    (Locale('en'), 'Time format', ['Follow device', '12-hour', '24-hour']),
    (Locale('ar'), 'تنسيق الوقت', ['زي الجهاز', '12 ساعة', '24 ساعة']),
  ]) {
    testWidgets('time format choices - ${locale.languageCode}', (tester) async {
      await pumpSettings(
        tester,
        const SettingsScreen(),
        locale,
        overrides: settingsDataOverrides(),
      );
      final context = tester.element(find.byType(SettingsScreen));
      final l = AppLocalizations.of(context);
      final container = ProviderScope.containerOf(context);

      Finder row(HourFormat f) => find.descendant(
        of: find.byKey(ValueKey<String>('settings-hour-format-${f.name}')),
        matching: find.byType(DabblerInputRow),
      );
      Future<void> open() async {
        await tester.tap(find.text(l.settings_tile_language_region));
        await settleSettings(tester);
      }

      await open();
      expect(find.text(title), findsOneWidget);
      for (var i = 0; i < 3; i++) {
        final w = tester.widget<DabblerInputRow>(row(HourFormat.values[i]));
        expect(w.title, labels[i]);
        expect(w.selected, i == 0, reason: 'Follow device is the default');
      }

      await tester.ensureVisible(row(HourFormat.h24));
      await tester.tap(row(HourFormat.h24));
      await settleSettings(tester);
      expect(container.read(hourFormatProvider), HourFormat.h24);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('hour_format'), 'h24');

      await open();
      expect(
        tester.widget<DabblerInputRow>(row(HourFormat.h24)).selected,
        isTrue,
      );
      await container.read(hourFormatProvider.notifier).set(HourFormat.system);
    });
  }
}
