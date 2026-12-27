// KAN-1103: the Classes tab's empty answers: the shared get-ready answer with
// Join or Create, Clear filters, and the calendar's cases.

import 'package:dabbler/features/classes/domain/class_draft.dart';
import 'package:dabbler/features/classes/presentation/providers/classes_providers.dart';
import 'package:dabbler/features/classes/presentation/screens/classes_screen.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_empty_state.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_filter_sheet.dart';
import 'package:dabbler/features/explore/presentation/widgets/listing_empty_answer.dart';
import 'package:dabbler/core/feedback/shell_action_area_host.dart';
import 'package:dabbler/features/play/presentation/providers/play_filters.dart';
import 'package:dabbler/features/play/presentation/utils/open_play.dart';
import 'package:dabbler/features/profile/domain/models/persona_rules.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/constants/route_constants.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'classes_harness.dart';

AppLocalizations _l(WidgetTester t) =>
    AppLocalizations.of(t.element(find.byType(ClassesScreen)));

ProviderContainer _c(WidgetTester t) =>
    ProviderScope.containerOf(t.element(find.byType(ClassesScreen)));

Future<void> _tab(WidgetTester t, bool ar) async {
  await t.tap(find.text(ar ? 'كرة القدم' : 'Football').first);
  await settle(t);
}

void main() {
  group('classEmptyKind', () {
    ClassEmptyKind kind({
      bool loading = false,
      bool? has,
      bool? matching,
      bool filters = false,
      bool calendar = false,
    }) => classEmptyKind(
      loading: loading,
      hasUpcoming: has,
      hasMatching: matching,
      filtersActive: filters,
      calendar: calendar,
    );
    test('list', () {
      expect(kind(has: false), ClassEmptyKind.noClasses);
      expect(kind(has: false, filters: true), ClassEmptyKind.noClasses);
      expect(
        kind(has: true, matching: false, filters: true),
        ClassEmptyKind.filtered,
      );
      expect(kind(loading: true, filters: true), ClassEmptyKind.loading);
      expect(kind(filters: true), ClassEmptyKind.filtered);
    });
    test('calendar', () {
      expect(kind(has: false, calendar: true), ClassEmptyKind.noClasses);
      expect(
        kind(has: true, matching: true, calendar: true),
        ClassEmptyKind.day,
      );
      expect(
        kind(has: true, matching: true, calendar: true, filters: true),
        ClassEmptyKind.day,
      );
      expect(
        kind(has: true, matching: false, calendar: true, filters: true),
        ClassEmptyKind.filtered,
      );
      expect(kind(calendar: true), ClassEmptyKind.day);
    });
  });

  for (final locale in locales) {
    final ar = locale.languageCode == 'ar';
    final tag = locale.languageCode;

    testWidgets('1 sport tab: hero, tips, Create ($tag)', (t) async {
      await pumpClasses(
        t,
        ClassesScreen(onOpen: (_) {}),
        FakeClassesDataSource()..listRows = [classRow()],
        locale: locale,
      );
      await _tab(t, ar);
      final l = _l(t);
      expect(
        find.text(ar ? 'لسه مفيش حصص كرة القدم' : 'No football classes yet'),
        findsOneWidget,
      );
      expect(
        find.text(
          ar
              ? 'أول ما مدرب ينزّل حصة هتظهر هنا.'
              : 'Classes show up here as soon as a coach posts one.',
        ),
        findsOneWidget,
      );
      expect(find.text(ar ? 'حصة' : 'Class'), findsOneWidget);
      expect(find.text(l.play_tips_title), findsOneWidget);
      expect(find.text(l.play_tip_football_rules_text), findsOneWidget);
      expect(t.widget<DabblerPageDots>(find.byType(DabblerPageDots)).count, 5);
      expect(
        find.text(l.play_create_sport_game(ar ? 'كرة القدم' : 'football')),
        findsOneWidget,
      );
      expect(find.byType(DabblerButton), findsOneWidget);
      expect(find.text(l.classes_clear_filters), findsNothing);
    });

    testWidgets('1 sport tab: Join when Play has one ($tag)', (t) async {
      await pumpClasses(
        t,
        ClassesScreen(onOpen: (_) {}),
        FakeClassesDataSource(),
        locale: locale,
        playHasUpcoming: true,
      );
      await _tab(t, ar);
      expect(
        find.text(ar ? 'انضم لماتش كرة القدم' : 'Join a football game'),
        findsOneWidget,
      );
      expect(find.byType(DabblerButton), findsOneWidget);
    });

    testWidgets('1 a can-solo sport joins a meetup ($tag)', (t) async {
      await pumpClasses(
        t,
        ClassesScreen(onOpen: (_) {}),
        FakeClassesDataSource(),
        locale: locale,
        playHasUpcoming: true,
        soloSportIds: const {'s2'},
      );
      await _tab(t, ar);
      expect(
        find.text(ar ? 'انضم للقاء كرة القدم' : 'Join a football meetup'),
        findsOneWidget,
      );
    });

    testWidgets('2 All tab: Create, then Join ($tag)', (t) async {
      for (final has in [false, true]) {
        await pumpClasses(
          t,
          ClassesScreen(key: ValueKey(has), onOpen: (_) {}),
          FakeClassesDataSource(),
          locale: locale,
          playHasUpcoming: has,
        );
        final l = _l(t);
        expect(
          find.text(ar ? 'مفيش حصص متاحة دلوقتي' : 'No classes available'),
          findsOneWidget,
        );
        final tips = t
            .widget<ListingGetReady>(find.byType(ListingGetReady))
            .tips;
        expect(tips, hasLength(5));
        expect(tips[3].text, l.classes_tip_start_text);
        expect(
          find.text(
            has ? l.play_join_game_or_meetup : l.play_create_game_or_meetup,
          ),
          findsOneWidget,
        );
        await t.pumpWidget(const SizedBox());
      }
    });

    testWidgets('3 filters hide the classes: Clear filters only ($tag)', (
      t,
    ) async {
      await pumpClasses(
        t,
        ClassesScreen(onOpen: (_) {}),
        FakeClassesDataSource()..listRows = [classRow()],
        locale: locale,
      );
      _c(t).read(classesLevelFilterProvider.notifier).state =
          ClassLevel.advanced;
      await settle(t);
      final l = _l(t);
      expect(
        find.text(
          ar ? 'مفيش حصص بالفلاتر دي' : 'No classes with these filters',
        ),
        findsOneWidget,
      );
      expect(find.byType(ListingGetReady), findsNothing);
      expect(find.byType(DabblerButton), findsOneWidget);
      await t.tap(find.widgetWithText(DabblerButton, l.classes_clear_filters));
      await settle(t);
      expect(find.text(l.classes_filtered_all_title), findsNothing);
      expect(find.byType(ListingFilteredEmpty), findsNothing);
    });

    testWidgets('3 the sport filter counts as a filter ($tag)', (t) async {
      await pumpClasses(
        t,
        ClassesScreen(onOpen: (_) {}),
        FakeClassesDataSource()..listRows = [classRow()],
        locale: locale,
      );
      _c(t).read(classesSportFilterProvider.notifier).state = {'s2'};
      await settle(t);
      expect(find.text(_l(t).classes_filtered_all_title), findsOneWidget);
      // Football has none either way: the tips.
      await t.tap(find.text(ar ? 'كرة القدم' : 'Football').first);
      await settle(t);
      expect(find.byType(ListingGetReady), findsOneWidget);
      expect(find.byType(ListingFilteredEmpty), findsNothing);
    });

    testWidgets('4 calendar: no classes at all, then other dates ($tag)', (
      t,
    ) async {
      await pumpClasses(
        t,
        ClassesScreen(onOpen: (_) {}),
        FakeClassesDataSource()
          ..listRows = [classRow(start: DateTime(2030, 1, 20, 18))],
        locale: locale,
      );
      _c(t).read(classesViewProvider.notifier).state = ClassesView.calendar;
      await settle(t);
      final l = _l(t);
      // All tab: a class on the 20th, today has none: 1C.
      expect(find.byKey(ClassesScreen.calendarKey), findsOneWidget);
      expect(find.text(l.classes_day_empty_title), findsOneWidget);
      expect(find.byType(ListingGetReady), findsNothing);
      // KAN-1116: Clear filters only with a filter on.
      expect(find.text(l.classes_day_empty_body), findsOneWidget);
      expect(find.text(l.classes_clear_filters), findsNothing);
      // 20 January 2030 is a Sunday: the class passes, today has none.
      _c(t).read(classesDayFilterProvider.notifier).state = <int>{7};
      await settle(t);
      expect(find.text(l.classes_day_empty_title), findsOneWidget);
      expect(find.text(l.classes_clear_filters), findsOneWidget);
      await t.tap(find.text(l.classes_clear_filters));
      await settle(t);
      expect(find.text(l.classes_clear_filters), findsNothing);
      // Football has none at all: the month card, then the tips.
      await _tab(t, ar);
      expect(find.byKey(ClassesScreen.calendarKey), findsOneWidget);
      expect(find.text(l.classes_day_empty_title), findsNothing);
      expect(
        t.getTopLeft(find.byType(ListingGetReady)).dy,
        greaterThan(t.getBottomLeft(find.byKey(ClassesScreen.calendarKey)).dy),
      );
    });
  }

  testWidgets('a viewer who cannot create sees no button', (t) async {
    await pumpClasses(
      t,
      ClassesScreen(onOpen: (_) {}),
      FakeClassesDataSource(),
      persona: PersonaType.socialiser,
    );
    expect(find.byType(ListingGetReady), findsOneWidget);
    expect(find.byType(DabblerButton), findsNothing);
  });

  testWidgets('no button while Play is still loading', (t) async {
    await pumpClasses(
      t,
      ClassesScreen(onOpen: (_) {}),
      FakeClassesDataSource(),
      playHasUpcoming: null,
    );
    expect(find.byType(ListingGetReady), findsOneWidget);
    expect(find.byType(DabblerButton), findsNothing);
  });

  GoRouter router(Widget home) => GoRouter(
    initialLocation: RoutePaths.classes,
    routes: [
      GoRoute(path: RoutePaths.classes, builder: (_, __) => home),
      GoRoute(path: RoutePaths.play, builder: (_, __) => const Text('PLAY')),
      GoRoute(
        path: RoutePaths.createPlay,
        builder: (_, __) => const Text('STEP0'),
      ),
    ],
  );

  testWidgets('Join opens Play on the sport, its filters cleared', (t) async {
    final screen = ClassesScreen(onOpen: (_) {});
    await pumpClasses(
      t,
      screen,
      FakeClassesDataSource(),
      playHasUpcoming: true,
      router: router(screen),
    );
    await _tab(t, false);
    final c = _c(t);
    c.read(playIndoorProvider.notifier).state = true;
    await t.tap(find.text('Join a football game'));
    await settle(t);
    expect(find.text('PLAY'), findsOneWidget);
    expect(c.read(playOpenTabProvider), 's2');
    expect(c.read(playIndoorProvider), isNull);
  });

  testWidgets('Create on All opens Step 0', (t) async {
    final screen = ClassesScreen(onOpen: (_) {});
    await pumpClasses(
      t,
      screen,
      FakeClassesDataSource(),
      router: router(screen),
    );
    await t.tap(find.text('Create game or meetup'));
    await settle(t);
    expect(find.text('STEP0'), findsOneWidget);
  });

  for (final calendar in [false, true]) {
    testWidgets('the button clears the floating nav (calendar: $calendar)', (
      t,
    ) async {
      const inset = 120.0;
      await pumpClasses(
        t,
        ShellOverlayInset(
          inset: inset,
          child: ClassesScreen(onOpen: (_) {}),
        ),
        FakeClassesDataSource(),
        size: const Size(393, 852),
      );
      if (calendar) {
        _c(t).read(classesViewProvider.notifier).state = ClassesView.calendar;
        await settle(t);
      }
      await t.drag(find.byKey(ClassesScreen.listKey), const Offset(0, -3000));
      await settle(t);
      expect(
        t.getRect(find.byType(DabblerButton)).bottom,
        lessThanOrEqualTo(852 - inset),
      );
      expect(t.takeException(), isNull);
    });
  }
}
