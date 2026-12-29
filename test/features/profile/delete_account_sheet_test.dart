// KAN-1112: the box for typing DELETE reads and behaves as a text field, and
// the button waits for the word. The real delete is never called: the sheet
// here has its own `onConfirm`, and the test on the real screen never confirms.

import 'package:dabbler/data/models/profile/privacy_settings.dart';
import 'package:dabbler/features/auth_onboarding/presentation/providers/auth_profile_providers.dart'
    show currentUserIdProvider;
import 'package:dabbler/features/profile/presentation/controllers/privacy_controller.dart';
import 'package:dabbler/features/profile/presentation/providers/profile_providers.dart';
import 'package:dabbler/features/profile/presentation/screens/settings/account_management_screen.dart';
import 'package:dabbler/features/profile/presentation/widgets/settings/delete_account_sheet_body.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/themes/dabbler_design_system_theme.dart';
import 'package:dabbler/utils/transitions/app_sheet_route.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/contrast.dart';
import '../home/home_test_harness.dart';
import 'settings_render_support.dart';

const _field = DeleteAccountSheetBody.fieldKey;
const _confirm = DeleteAccountSheetBody.confirmKey;
const _phone = Size(390, 844);

/// The controller the screen reads when the button is pressed.
late TextEditingController _screenText;

Future<void> _open(
  WidgetTester tester, {
  Locale locale = const Locale('en'),
  Brightness brightness = Brightness.dark,
  Size size = _phone,
  VoidCallback? onConfirm,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final controller = _screenText = TextEditingController();
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (context, child) =>
          RepaintBoundary(key: settingsShotKey, child: child),
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: DabblerDesignSystemTheme.withFonts(
        DabblerDesignSystemTheme.withTokens(ThemeData(brightness: brightness)),
        locale: locale,
      ),
      home: Builder(
        builder: (context) => ColoredBox(
          color: DabblerColors.of(context).bgPrimary,
          child: Center(
            child: GestureDetector(
              onTap: () => showAppSheet<void>(
                context: context,
                title: AppLocalizations.of(context).acct_delete_title,
                detent: DabblerSheetDetent.content,
                pageBackground: true,
                showCloseButton: false,
                builder: (_) => DeleteAccountSheetBody(
                  confirmController: controller,
                  deleting: false,
                  onConfirm: onConfirm ?? () => fail('delete was confirmed'),
                  onCancel: () {},
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await settleSettings(tester);
}

/// Taps the field and raises a keyboard [inset] high, as the platform does.
Future<void> _keyboard(WidgetTester tester, double inset) async {
  await tester.tap(find.byKey(_field));
  await tester.pump();
  // The tap lands on the box's padding, above the line of text.
  expect(_editable(tester).focusNode.hasFocus, isTrue);
  tester.view.viewInsets = FakeViewPadding(bottom: inset);
  await settleSettings(tester);
}

bool _enabled(WidgetTester tester) =>
    !tester.widget<DabblerButton>(find.byKey(_confirm)).disabled;

EditableText _editable(WidgetTester tester) =>
    tester.widget<EditableText>(find.byType(EditableText));

class _FakePrivacy extends PrivacyController {
  _FakePrivacy() {
    state = const PrivacyState(settings: PrivacySettings());
  }
}

void main() {
  setUpAll(() async {
    await initHomeTestSupabase();
    await loadSettingsFonts();
  });

  testWidgets('the button waits for the word', (tester) async {
    var calls = 0;
    await _open(tester, onConfirm: () => calls++);
    Future<void> type(String text) async {
      await tester.enterText(find.byType(EditableText), text);
      await tester.pump();
    }

    expect(_enabled(tester), isFalse);
    await tester.tap(find.byKey(_confirm), warnIfMissed: false);
    await tester.pump();
    expect(calls, 0);

    for (final text in ['DELET', 'DELETED', 'حذف']) {
      await type(text);
      expect(_enabled(tester), isFalse, reason: text);
    }
    // Letters turn into capitals, so the screen's own check passes too.
    await type('delete');
    expect(_editable(tester).controller.text, 'DELETE');
    expect(_enabled(tester), isTrue);
    await type('DELET');
    expect(_enabled(tester), isFalse, reason: 'the word was removed');

    await type('delete');
    expect(_screenText.text, 'DELETE');
    await tester.tap(find.byKey(_confirm));
    await tester.pump();
    expect(calls, 1);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('the account screen opens it, and Cancel closes it — $locale', (
      tester,
    ) async {
      await pumpSettings(
        tester,
        const AccountManagementScreen(),
        locale,
        size: const Size(393, 1100),
        overrides: [
          currentUserIdProvider.overrideWithValue(null),
          privacyControllerProvider.overrideWith((ref) => _FakePrivacy()),
        ],
      );
      final l10n = lookupAppLocalizations(locale);
      await tester.tap(find.text(l10n.acct_delete_title));
      await settleSettings(tester);
      final sheet = tester.widget<DabblerSheet>(find.byType(DabblerSheet));
      expect(sheet.pageBackground, isTrue);
      expect(find.text(l10n.acct_delete_type_label), findsOneWidget);
      expect(_enabled(tester), isFalse);
      await tester.enterText(find.byType(EditableText), 'delete');
      await tester.pump();
      expect(_enabled(tester), isTrue);
      await tester.tap(find.text(l10n.acct_cancel));
      await settleSettings(tester);
      expect(find.byKey(_field), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('it is set up as a field, and Return never deletes', (
    tester,
  ) async {
    await _open(tester);
    final field = tester.widget<DabblerTextField>(find.byKey(_field));
    expect(field.placeholder, 'DELETE');
    expect(field.prefixIcon, isNull);
    final editable = _editable(tester);
    expect(editable.textCapitalization, TextCapitalization.characters);
    expect(editable.autocorrect, isFalse);
    expect(editable.enableSuggestions, isFalse);
    expect(editable.focusNode.hasFocus, isFalse, reason: 'opens unfocused');

    await _keyboard(tester, 336);
    await tester.enterText(find.byType(EditableText), 'DELETE');
    // `onConfirm` fails the test when it is called.
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(_editable(tester).focusNode.hasFocus, isFalse);
    expect(find.byKey(_field), findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'the field stands on the sheet and reads — ${brightness.name}',
      (tester) async {
        await _open(tester, brightness: brightness);
        await tester.enterText(find.byType(EditableText), 'DELETE');
        await tester.pump();
        final colors = DabblerColors.of(tester.element(find.byKey(_field)));
        final box = tester.widget<DabblerSurface>(
          find
              .descendant(
                of: find.byKey(_field),
                matching: find.byType(DabblerSurface),
              )
              .first,
        );
        expect(box.fill, colors.surfaceCard);
        final sheet = tester.widget<DabblerSheet>(find.byType(DabblerSheet));
        expect(sheet.pageBackground, isTrue);
        expect(colors.surfaceCard, isNot(colors.bgPrimary));
        final ink = _editable(tester).style.color!;
        expect(contrastRatio(ink, colors.surfaceCard), greaterThan(7));
        expect(
          contrastRatio(colors.textSecondary, colors.surfaceCard),
          greaterThan(4.5),
          reason: 'the placeholder',
        );
      },
    );
  }

  for (final locale in AppLocalizations.supportedLocales) {
    for (final (size, inset) in [
      (_phone, 336.0),
      (const Size(360, 640), 380.0),
    ]) {
      testWidgets('keyboard $inset on $size — $locale', (tester) async {
        await _open(tester, locale: locale, size: size);
        await tester.ensureVisible(find.byKey(_field));
        await tester.pump();
        await _keyboard(tester, inset);
        await tester.enterText(find.byType(EditableText), 'DELETE');
        await settleSettings(tester);
        final top = size.height - inset;
        // Both are above the keyboard together, without a scroll by hand.
        expect(find.byType(EditableText).hitTestable(), findsOneWidget);
        expect(find.byKey(_confirm).hitTestable(), findsOneWidget);
        expect(
          tester.getRect(find.byKey(_confirm)).bottom,
          lessThanOrEqualTo(top),
        );
        expect(tester.takeException(), isNull);

        // A tap beside the controls closes the keyboard, not the sheet.
        final field = tester.getRect(find.byKey(_field));
        await tester.tapAt(Offset(field.center.dx, field.bottom + 6));
        await tester.pump();
        expect(_editable(tester).focusNode.hasFocus, isFalse);
        expect(find.byKey(_field), findsOneWidget);
      });
    }
  }

  testWidgets('frames', (tester) async {
    for (final b in Brightness.values) {
      for (final locale in AppLocalizations.supportedLocales) {
        final tag = '${b.name}-${locale.languageCode}';
        Future<void> open([Size size = _phone]) async {
          await tester.pumpWidget(const SizedBox());
          tester.view.viewInsets = FakeViewPadding.zero;
          await _open(tester, locale: locale, brightness: b, size: size);
        }

        await open();
        await shootSettings(tester, 'delete-empty-$tag');
        await _keyboard(tester, 336);
        await shootSettings(tester, 'delete-focused-$tag');
        await tester.enterText(find.byType(EditableText), 'DELETE');
        await settleSettings(tester);
        await shootSettings(tester, 'delete-keyboard-typed-$tag');
        _editable(tester).focusNode.unfocus();
        tester.view.viewInsets = FakeViewPadding.zero;
        await settleSettings(tester);
        await shootSettings(tester, 'delete-typed-$tag');
        await open(const Size(360, 640));
        await tester.ensureVisible(find.byKey(_field));
        await _keyboard(tester, 380);
        await tester.enterText(find.byType(EditableText), 'DELETE');
        await settleSettings(tester);
        await shootSettings(tester, 'delete-small-keyboard-$tag');
      }
    }
  }, skip: settingsShotsDir.isEmpty);
}
