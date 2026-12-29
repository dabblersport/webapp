import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/core/fp/result.dart';
import 'package:dabbler/core/services/connectivity_service.dart';
import 'package:dabbler/data/models/social/post.dart';
import 'package:dabbler/features/home/presentation/widgets/home_feed_error.dart';
import 'package:dabbler/features/news/providers/news_providers.dart';
import 'package:dabbler/features/social/providers/active_feed_notifier.dart';
import 'package:dabbler/features/social/providers/feed_notifier.dart';
import 'package:dabbler/features/social/providers/tab_feed_notifier.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' show ClientException;

import '../../support/render_mode.dart';
import 'home_test_harness.dart';

/// What an iPhone on a weak 5G link showed inside the card above Retry.
final ClientException _seenOnDevice = ClientException(
  'ClientException with SocketException: Connection reset by peer '
  '(OS Error: Connection reset by peer, errno = 54), '
  'address = project.supabase.co, port = 55279, '
  'uri=https://project.supabase.co/rest/v1/posts?select=id%2Ccreated_at'
  '&limit=1000',
);

class _Fetch {
  int calls = 0;
  bool fails = true;

  Future<Result<List<Post>, Failure>> call({
    required int limit,
    required int offset,
  }) => Result.guard(() async {
    calls++;
    if (fails) throw _seenOnDevice;
    return const <Post>[];
  }, Failure.from);
}

/// Everything a person can read on the screen.
String _allText(WidgetTester tester) => tester
    .widgetList<RichText>(find.byType(RichText, skipOffstage: false))
    .map((w) => w.text.toPlainText())
    .join('\n');

void _expectClean(WidgetTester tester) {
  final text = _allText(tester).toLowerCase();
  for (final leak in ['exception', 'supabase', 'http', 'errno', 'socket']) {
    expect(text.contains(leak), isFalse, reason: '"$leak" is on screen');
  }
}

void main() {
  setUpAll(() async {
    await initHomeTestSupabase();
    await loadRenderFonts();
  });

  final desktop = TargetPlatformVariant.only(TargetPlatform.macOS);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  ConnectivityNotifier link() => ConnectivityNotifier(
    changes: const Stream<List<ConnectivityResult>>.empty(),
    check: () async => const [ConnectivityResult.mobile],
  );

  for (final locale in const [Locale('en'), Locale('ar')]) {
    final l = lookupAppLocalizations(locale);

    Future<(_Fetch, ConnectivityNotifier)> nearby(WidgetTester tester) async {
      final fetch = _Fetch();
      final watcher = link();
      await pumpHome(
        tester,
        feedState: const FeedLoading(),
        locale: locale,
        locationName: 'Dubai Marina',
        overrides: [
          nearbyFeedProvider.overrideWith(
            (ref) => TabFeedNotifier(fetch.call, autoLoad: false),
          ),
          connectivityProvider.overrideWith((ref) => watcher),
        ],
      );
      await tester.tap(find.text(l.tab_nearby).first);
      await settle(tester);
      return (fetch, watcher);
    }

    testWidgets('[$locale] Nearby: a dropped connection says so, and Retry '
        'loads again', (tester) async {
      final (fetch, _) = await nearby(tester);
      expect(find.byType(HomeFeedErrorSliver), findsOneWidget);
      expect(find.text(l.feed_could_not_load), findsOneWidget);
      expect(find.text(l.error_connection), findsOneWidget);
      _expectClean(tester);

      final before = fetch.calls;
      fetch.fails = false;
      await tester.tap(find.text(l.feed_retry));
      await settle(tester);
      expect(fetch.calls, before + 1);
      expect(find.byType(HomeFeedErrorSliver), findsNothing);
    }, variant: desktop);

    testWidgets('[$locale] Nearby: loads by itself when the link is back', (
      tester,
    ) async {
      final (fetch, watcher) = await nearby(tester);
      watcher.reportFailure(_seenOnDevice);
      await settle(tester);
      expect(find.byType(HomeFeedErrorSliver), findsOneWidget);

      final before = fetch.calls;
      fetch.fails = false;
      watcher.reportSuccess();
      await settle(tester);
      expect(fetch.calls, before + 1);
      expect(find.byType(HomeFeedErrorSliver), findsNothing);
    }, variant: desktop);

    testWidgets('[$locale] every other tab shows the same clean card', (
      tester,
    ) async {
      final failure = Failure.from(_seenOnDevice);
      await pumpHome(
        tester,
        feedState: FeedFailure(_seenOnDevice),
        followingState: TabFeedFailure(failure),
        activeState: ActiveFeedFailure(failure),
        newsState: NewsTabState(error: failure),
        locale: locale,
      );
      for (final tab in [
        l.tab_most_recent,
        l.tab_following,
        l.tab_active,
        l.tab_news,
      ]) {
        await tester.tap(find.text(tab).first);
        await settle(tester);
        expect(find.byType(DabblerEmptyState), findsOneWidget, reason: tab);
        expect(
          find.text(
            tab == l.tab_active ? l.act_error_text : l.error_connection,
          ),
          findsOneWidget,
          reason: tab,
        );
        _expectClean(tester);
      }
    }, variant: desktop);

    testWidgets('[$locale] a server failure is not blamed on the connection', (
      tester,
    ) async {
      await pumpHome(
        tester,
        feedState: const FeedFailure(
          ServerFailure(message: 'relation "posts" does not exist'),
        ),
        locale: locale,
      );
      expect(find.text(l.feed_could_not_load), findsOneWidget);
      expect(find.text(l.error_connection), findsNothing);
      expect(_allText(tester), isNot(contains('relation')));
    }, variant: desktop);
  }
}
