// KAN-1094: a cold-loaded composer closes home; Arabic leftovers in the
// calendar, page dots and composer chips.

import 'package:dabbler/core/utils/calendar_labels.dart';
import 'package:dabbler/features/games/presentation/widgets/game_composer_sheet_page.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:flutter/material.dart' show MaterialApp, ThemeData, TimeOfDay;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';

Widget _app({required Widget child, Locale locale = const Locale('en')}) =>
    WidgetsApp(
      color: const Color(0xFF000000),
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (_, _) => child,
    );

Future<String> _in(
  WidgetTester tester,
  String lang,
  String Function(BuildContext) read,
) async {
  late String out;
  await tester.pumpWidget(
    _app(
      locale: Locale(lang),
      child: Builder(
        builder: (context) {
          out = read(context);
          return const SizedBox();
        },
      ),
    ),
  );
  await tester.pumpAndSettle();
  return out;
}

GoRouter _composerOnly() => GoRouter(
  initialLocation: '/create-game',
  routes: <RouteBase>[
    GoRoute(path: '/home', builder: (_, _) => const Text('HOME')),
    GoRoute(
      path: '/create-game',
      pageBuilder: (_, state) => GameComposerSheetPage(
        key: state.pageKey,
        child: const SizedBox(height: 200, child: Text('FORM')),
      ),
    ),
  ],
);

Future<void> _pumpRouter(WidgetTester tester, GoRouter router) async {
  await tester.pumpWidget(
    MaterialApp.router(
      theme: DabblerDesignSystemTheme.withTokens(ThemeData.light()),
      routerConfig: router,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(initializeDateFormatting);

  group('cold load of the composer route', () {
    testWidgets('Cancel goes home when nothing is underneath', (tester) async {
      final router = _composerOnly();
      await _pumpRouter(tester, router);
      expect(find.text('FORM'), findsOneWidget);
      await tester.tap(find.byType(GameComposerCancel));
      await tester.pumpAndSettle();
      expect(find.text('HOME'), findsOneWidget);
      expect(router.routeInformationProvider.value.uri.path, '/home');
    });

    testWidgets('a scrim tap goes home when nothing is underneath', (
      tester,
    ) async {
      final router = _composerOnly();
      await _pumpRouter(tester, router);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.text('HOME'), findsOneWidget);
      expect(router.routeInformationProvider.value.uri.path, '/home');
    });
  });

  group('Arabic labels', () {
    testWidgets('calendar arrows and actions', (tester) async {
      final ar = await _in(tester, 'ar', (c) {
        final l = calendarActionLabelsOf(c);
        return '${l.previous}|${l.next}|${l.cancel}|${l.confirm}';
      });
      expect(ar, 'الشهر اللي فات|الشهر الجاي|إلغاء|تأكيد');
      final en = await _in(tester, 'en', (c) {
        final l = calendarActionLabelsOf(c);
        return '${l.previous}|${l.next}|${l.cancel}|${l.confirm}';
      });
      expect(en, 'Previous month|Next month|Cancel|Confirm');
    });

    testWidgets('page dots', (tester) async {
      expect(
        await _in(tester, 'ar', (c) => pageDotLabelOf(c, 1, 4)),
        'الصفحة 2 من 4',
      );
      expect(
        await _in(tester, 'en', (c) => pageDotLabelOf(c, 1, 4)),
        'Page 2 of 4',
      );
    });

    testWidgets('time chip uses the locale period, Western digits', (
      tester,
    ) async {
      const t = TimeOfDay(hour: 6, minute: 0);
      final ar = await _in(tester, 'ar', (c) => localeTimeChip(c, t));
      expect(ar, contains('6:00'));
      expect(ar, contains('ص'));
      expect(ar, isNot(contains('AM')));
      expect(
        await _in(tester, 'en', (c) => localeTimeChip(c, t)),
        contains('AM'),
      );
    });

    testWidgets('date chip uses Western digits, as the calendar grid', (
      tester,
    ) async {
      final d = DateTime(2026, 12, 24);
      final ar = await _in(tester, 'ar', (c) => localeDateChip(c, d));
      expect(ar, contains('24'));
      expect(ar, contains('ديسمبر'));
      expect(ar, isNot(contains('٢')));
    });
  });
}
