// KAN-1135: the one failed-load card, and the one way it loads again when the
// connection returns.
import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dabbler/core/fp/failure.dart';
import 'package:dabbler/core/services/connectivity_service.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/widgets/load_error.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' show ClientException;

import '../features/profile/profile_render_support.dart';

final _offline = ClientException('SocketException: Failed host lookup');
Failure _dropped() => Failure.from(_offline);

ConnectivityNotifier _link([Stream<List<ConnectivityResult>>? changes]) =>
    ConnectivityNotifier(
      changes: changes ?? const Stream<List<ConnectivityResult>>.empty(),
      check: () async => const [ConnectivityResult.mobile],
    );

void main() {
  final l = lookupAppLocalizations(const Locale('en'));

  Future<void> pump(WidgetTester tester, ConnectivityNotifier link, Widget w) =>
      pumpProfileScreen(
        tester,
        w,
        const Locale('en'),
        overrides: [connectivityProvider.overrideWith((ref) => link)],
      );

  Future<void> dropAndReturn(WidgetTester tester, ConnectivityNotifier link) =>
      () async {
        link.reportFailure(_offline);
        await tester.pump();
        link.reportSuccess();
        await tester.pump();
        await tester.pump();
      }();

  testWidgets('a connection error: its message, Retry, one load per return', (
    tester,
  ) async {
    final link = _link();
    var loads = 0;
    final failure = _dropped();
    await pump(
      tester,
      link,
      LoadError(error: failure, title: 'Could not', onRetry: () => loads++),
    );
    expect(find.text('Could not'), findsOneWidget);
    expect(find.text(l.error_connection), findsOneWidget);
    await tester.tap(find.text(l.feed_retry));
    expect(loads, 1);

    await dropAndReturn(tester, link);
    expect(loads, 2);
    // Nothing more until the next return.
    await tester.pump(const Duration(seconds: 1));
    expect(loads, 2);
  });

  testWidgets('any other error: no connection message, no reload', (
    tester,
  ) async {
    final link = _link();
    var loads = 0;
    await pump(
      tester,
      link,
      LoadError(
        error: StateError('refused'),
        title: 'Could not',
        onRetry: () => loads++,
      ),
    );
    expect(find.text(l.error_connection), findsNothing);
    expect(find.text(l.feed_retry), findsOneWidget);
    await dropAndReturn(tester, link);
    expect(loads, 0);
  });

  testWidgets('a covered page waits until it is shown again', (tester) async {
    final link = _link();
    var loads = 0;
    final failure = _dropped();
    Widget page(bool shown) => TickerMode(
      enabled: shown,
      child: LoadError(
        error: failure,
        title: 'Could not',
        onRetry: () => loads++,
      ),
    );
    final shown = ValueNotifier<bool>(false);
    addTearDown(shown.dispose);
    await pump(
      tester,
      link,
      ValueListenableBuilder<bool>(
        valueListenable: shown,
        builder: (_, v, _) => page(v),
      ),
    );
    await dropAndReturn(tester, link);
    expect(loads, 0);
    shown.value = true;
    await tester.pump();
    await tester.pump();
    expect(loads, 1);
  });

  testWidgets('the network coming back after no network loads once', (
    tester,
  ) async {
    final changes = StreamController<List<ConnectivityResult>>();
    addTearDown(changes.close);
    final link = _link(changes.stream);
    var loads = 0;
    final failure = _dropped();
    await pump(
      tester,
      link,
      LoadError(error: failure, title: 'Could not', onRetry: () => loads++),
    );
    changes.add(const [ConnectivityResult.none]);
    // A read fails while the network is off: it says nothing about the next.
    await tester.pump();
    link.reportFailure(_offline);
    await tester.pump();
    expect(loads, 0);
    changes.add(const [ConnectivityResult.wifi]);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    link.reportSuccess();
    await tester.pump();
    await tester.pump();
    expect(loads, 1);
  });

  testWidgets('a hidden lookup that failed is read again', (tester) async {
    final link = _link();
    var reads = 0;
    final lookup = FutureProvider.autoDispose<int>((ref) async {
      reads++;
      ref.forgetWhenBack();
      return 0;
    });
    await pump(
      tester,
      link,
      Consumer(
        builder: (_, ref, _) => DabblerText('${ref.watch(lookup).valueOrNull}'),
      ),
    );
    expect(reads, 1);
    await dropAndReturn(tester, link);
    expect(reads, 2);
  });
}
