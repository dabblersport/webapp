// KAN-1125: Contact support and Report a bug hand a prepared mail to the
// user's mail app, addressed to support@dabbler.pro, and never claim it was
// sent.
import 'dart:io';

import 'package:dabbler/app/app_router.dart';
import 'package:dabbler/app/routes/platform_routes.dart';
import 'package:dabbler/app/routes/profile_social_routes.dart';
import 'package:dabbler/core/config/support_config.dart';
import 'package:dabbler/core/services/app_version_provider.dart';
import 'package:dabbler/features/profile/presentation/screens/support/bug_report_screen.dart';
import 'package:dabbler/features/profile/presentation/screens/support/contact_support_screen.dart';
import 'package:dabbler/features/profile/presentation/widgets/settings/settings_top_bar.dart';
import 'package:dabbler/features/profile/presentation/widgets/settings_inner_top_bar.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../support/render_mode.dart';
import '../home/home_test_harness.dart';
import 'settings_test_overrides.dart';

const _email = 'player@dabbler.test';
const _launcher = MethodChannel('plugins.flutter.io/url_launcher');

/// Every URL handed to the launcher; [_opens] is what the device answers.
final List<String> _launched = [];
Object _opens = true;

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<GoRouter> _pump(
  WidgetTester tester,
  String location,
  Locale locale,
) async {
  tester.view.physicalSize = const Size(393, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => DabblerPage(
          topBar: settingsTopBar(context, title: 'root', onBack: () {}),
          body: const SizedBox.shrink(),
        ),
      ),
      GoRoute(
        path: '/inner',
        builder: (context, _) => DabblerPage(
          topBar: settingsInnerTopBar(context, title: 'inner'),
          body: const SizedBox.shrink(),
        ),
      ),
      helpCenterRoute,
      helpContactRoute,
      helpBugReportRoute,
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [appVersionProvider.overrideWith((ref) => '9.8.7')],
      child: MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => DabblerToastProvider(child: child!),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: DabblerDesignSystemTheme.withTokens(renderThemeBase()),
      ),
    ),
  );
  await _settle(tester);
  if (location != '/') {
    router.push(location);
    await _settle(tester);
  }
  return router;
}

Finder _field(String label) => find.descendant(
  of: find.byWidgetPredicate((w) => w is DabblerTextField && w.label == label),
  matching: find.byType(EditableText),
);

String _text(WidgetTester tester, String label) =>
    tester.widget<EditableText>(_field(label)).controller.text;

/// Splits the raw mailto by hand and decodes each part the way a mail app
/// does: `%XX` only, a `+` stays a `+`.
({String subject, String body}) _mail() {
  final raw = _launched.single;
  expect(raw, startsWith('mailto:support@dabbler.pro?subject='));
  expect(raw, isNot(contains('+')), reason: 'spaces must not become "+"');
  final query = raw.substring(raw.indexOf('?') + 1).split('&');
  expect(query, hasLength(2), reason: 'a typed "&" must stay encoded');
  String part(int i, String key) {
    expect(query[i], startsWith('$key='));
    return Uri.decodeComponent(query[i].substring(key.length + 1));
  }

  return (subject: part(0, 'subject'), body: part(1, 'body'));
}

const _messages = {
  'en': 'Hello & welcome 1+1=2?\nSecond line #2 100%',
  'ar': 'أهلًا & سهلًا ١+١\nالسطر التاني، عندي مشكلة',
};

void main() {
  setUpAll(() async {
    await initHomeTestSupabase();
    await loadRenderFonts();
    await signInFakeUser(email: _email);
  });

  setUp(() {
    _launched.clear();
    _opens = true;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_launcher, (call) async {
      if (call.method != 'launch') return true;
      _launched.add((call.arguments as Map)['url'] as String);
      if (_opens is Exception) throw _opens;
      return _opens;
    });
  });

  for (final locale in const [Locale('en'), Locale('ar')]) {
    final lang = locale.languageCode;
    final l10n = lookupAppLocalizations(locale);
    final message = _messages[lang]!;
    final crlf = message.replaceAll('\n', '\r\n');

    Future<void> sendContact(WidgetTester tester) async {
      await _pump(tester, '/help/contact', locale);
      await tester.enterText(_field(l10n.contact_subject), 'A & B + ج');
      await tester.enterText(_field(l10n.contact_message), message);
      await tester.tap(find.text(l10n.contact_send));
      await _settle(tester);
    }

    testWidgets('contact support writes the whole mail — $lang', (
      tester,
    ) async {
      await sendContact(tester);
      expect(tester.takeException(), isNull);
      final mail = _mail();
      expect(mail.subject, '${l10n.contact_cat_general}: A & B + ج');
      expect(
        mail.body,
        [
          crlf,
          '',
          '${l10n.contact_category}: ${l10n.contact_cat_general}',
          '${l10n.contact_email}: $_email',
          l10n.bug_device_app_version('9.8.7'),
          l10n.bug_device_platform('Android'),
        ].join('\r\n'),
      );
      expect(find.text(l10n.support_mail_ready(kSupportEmail)), findsOneWidget);
      // It waits for the user to come back, and the form stays.
      await tester.pump(const Duration(minutes: 1));
      expect(find.text(l10n.support_mail_ready(kSupportEmail)), findsOneWidget);
      expect(_text(tester, l10n.contact_message), message);
      await tester.tap(find.text(l10n.support_mail_ok));
      await _settle(tester);
      expect(find.byType(DabblerDialog), findsNothing);
    });

    testWidgets('bug report writes the whole mail — $lang', (tester) async {
      await _pump(tester, '/help/bug-report', locale);
      await tester.enterText(_field(l10n.bug_field_title), 'Crash & burn');
      await tester.enterText(_field(l10n.bug_field_description), message);
      await tester.enterText(_field(l10n.bug_field_steps), '1. a\n2. b+c');
      await tester.tap(find.text(l10n.bug_submit));
      await _settle(tester);
      expect(tester.takeException(), isNull);
      final mail = _mail();
      expect(mail.subject, '${l10n.bug_title}: Crash & burn');
      expect(
        mail.body,
        [
          '${l10n.bug_field_description}:',
          crlf,
          '',
          '${l10n.bug_field_steps}:',
          '1. a\r\n2. b+c',
          '',
          '${l10n.bug_category}: ${l10n.bug_cat_general}',
          '${l10n.bug_severity}: ${l10n.bug_sev_medium}',
          '${l10n.contact_email}: $_email',
          l10n.bug_device_app_version('9.8.7'),
          l10n.bug_device_platform('Android'),
        ].join('\r\n'),
      );
      expect(find.text(l10n.support_mail_ready(kSupportEmail)), findsOneWidget);
    });

    for (final failure in <Object>[false, Exception('no activity')]) {
      testWidgets('no mail app ($failure): the address and the text stay — '
          '$lang', (tester) async {
        _opens = failure;
        String? copied;
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async {
            if (call.method == 'Clipboard.setData') {
              copied = (call.arguments as Map)['text'] as String;
            }
            return null;
          },
        );
        await sendContact(tester);
        expect(tester.takeException(), isNull);
        expect(find.byType(ContactSupportScreen), findsOneWidget);
        expect(
          find.text(l10n.support_mail_no_app(kSupportEmail)),
          findsOneWidget,
        );
        expect(
          l10n.support_mail_no_app(kSupportEmail),
          contains(kSupportEmail),
        );
        expect(find.text(l10n.support_mail_ready(kSupportEmail)), findsNothing);
        expect(_text(tester, l10n.contact_message), message);
        await tester.tap(find.text(l10n.support_mail_copy));
        await _settle(tester);
        expect(copied, kSupportEmail);
        expect(find.text(l10n.support_mail_copied), findsOneWidget);
        await tester.pump(DabblerToastSpec.defaultDuration);
      });
    }
  }

  const en = Locale('en');
  final l10n = lookupAppLocalizations(en);

  testWidgets('switching device info off leaves it out of the mail', (
    tester,
  ) async {
    await _pump(tester, '/help/bug-report', en);
    await tester.enterText(_field(l10n.bug_field_title), 'T');
    await tester.enterText(
      _field(l10n.bug_field_description),
      'long enough description',
    );
    await tester.enterText(_field(l10n.bug_field_steps), 's');
    await tester.tap(find.text(l10n.bug_include_device));
    await _settle(tester);
    await tester.tap(find.text(l10n.bug_submit));
    await _settle(tester);
    expect(_mail().body, isNot(contains('9.8.7')));
    expect(_mail().body, isNot(contains('Android')));
  });

  for (final from in const ['/', '/inner', '/help/bug-report']) {
    testWidgets('the help icon on $from opens Contact support', (tester) async {
      await _pump(tester, from, en);
      await tester.tap(
        find.bySemanticsLabel(l10n.settings_header_help_tooltip).last,
      );
      await _settle(tester);
      expect(find.byType(ContactSupportScreen), findsOneWidget);
    });
  }

  testWidgets('/help/center redirects to Contact support', (tester) async {
    await _pump(tester, '/help/center', en);
    expect(find.byType(ContactSupportScreen), findsOneWidget);
    // No help icon here: it would open this same screen again.
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is DabblerNavigationTopBar &&
            w.actions.any((a) => a.icon == 'information'),
      ),
      findsNothing,
    );
  });

  testWidgets('the email field holds the signed-in address, or nothing', (
    tester,
  ) async {
    await _pump(tester, '/help/contact', en);
    expect(_text(tester, l10n.contact_email), _email);
    await tester.pumpWidget(const SizedBox.shrink());
    await signInFakeUser(email: '');
    addTearDown(() => signInFakeUser(email: _email));
    await _pump(tester, '/help/bug-report', en);
    expect(find.byType(BugReportScreen), findsOneWidget);
    expect(_text(tester, l10n.contact_email), isEmpty);
  });

  test('no dead address is left in lib/ or web/, and one constant holds the '
      'live one', () {
    final dead = <String>[];
    final literals = <String>[];
    for (final root in ['lib', 'web']) {
      for (final f in Directory(root).listSync(recursive: true)) {
        if (f is! File ||
            !RegExp(r'\.(dart|arb|html|js|json|txt)$').hasMatch(f.path)) {
          continue;
        }
        final src = f.readAsStringSync();
        if (src.contains('privacy@dabbler.pro') ||
            src.contains('user@example.com') ||
            src.contains("push('/help/center')")) {
          dead.add(f.path);
        }
        if (root == 'lib' && src.contains(kSupportEmail)) {
          literals.add(f.path);
        }
      }
    }
    expect(dead, isEmpty);
    expect(literals, ['lib/core/config/support_config.dart']);
  });
}
