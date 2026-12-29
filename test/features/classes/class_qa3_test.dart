// KAN-1093 re-QA 3: the booked player's chat (Q1), the toast placement (Q8)
// and plain-space times (Q12).

import 'package:dabbler/core/utils/calendar_labels.dart';
import 'package:dabbler/features/classes/domain/class_models.dart';
import 'package:dabbler/features/classes/presentation/screens/class_detail_screen.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_action.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_bottom_bar.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_formatters.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'classes_harness.dart';

ClassDetail _detail({
  String? myStatus,
  bool owner = false,
  bool cancelled = false,
  String? conversationId,
}) => ClassDetail.fromJson(
  classRow(
    myStatus: myStatus,
    owner: owner,
    cancelled: cancelled,
    conversationId: conversationId,
    start: DateTime(2030, 1, 7, 18),
  ),
);

void main() {
  group('Q1 classChatTapFor', () {
    ClassChatTap tap(ClassDetail c) =>
        classChatTapFor(c, classActionFor(c, kNow));

    test('booked with a chat: open', () {
      expect(
        tap(_detail(myStatus: 'booked', conversationId: 'cv')),
        ClassChatTap.open,
      );
    });

    test('booked with no chat: unavailable, never book-to-chat', () {
      expect(tap(_detail(myStatus: 'booked')), ClassChatTap.unavailable);
    });

    test('the host with no chat: unavailable', () {
      expect(tap(_detail(owner: true)), ClassChatTap.unavailable);
    });

    test('not booked: book first, even when a chat exists', () {
      expect(tap(_detail()), ClassChatTap.bookFirst);
      expect(tap(_detail(conversationId: 'cv')), ClassChatTap.bookFirst);
      expect(tap(_detail(myStatus: 'waitlisted')), ClassChatTap.bookFirst);
    });

    test('cancelled: hidden', () {
      expect(
        tap(_detail(myStatus: 'booked', cancelled: true, conversationId: 'cv')),
        ClassChatTap.hidden,
      );
    });
  });

  group('Q1 the booked detail chat button', () {
    for (final locale in locales) {
      testWidgets('booked, no chat: disabled, no "book to chat" — $locale', (
        tester,
      ) async {
        final ds = FakeClassesDataSource()
          ..classes['c1'] = classRow(
            myStatus: 'booked',
            start: DateTime(2030, 1, 7, 18),
          );
        await pumpClasses(
          tester,
          const ClassDetailScreen(classId: 'c1'),
          ds,
          locale: locale,
        );
        final chat = find.byKey(ClassBottomBar.chatKey);
        expect(chat, findsOneWidget);
        expect(tester.widget<DabblerRoundIconButton>(chat).onPressed, isNull);
        await tester.tap(chat, warnIfMissed: false);
        await settle(tester);
        final l = await AppLocalizations.delegate.load(locale);
        expect(find.text(l.classes_chat_after_booking), findsNothing);
      });
    }

    testWidgets('booked with a chat: the button is live', (tester) async {
      final ds = FakeClassesDataSource()
        ..classes['c1'] = classRow(
          myStatus: 'booked',
          conversationId: 'cv1',
          start: DateTime(2030, 1, 7, 18),
        );
      await pumpClasses(tester, const ClassDetailScreen(classId: 'c1'), ds);
      expect(
        tester
            .widget<DabblerRoundIconButton>(find.byKey(ClassBottomBar.chatKey))
            .onPressed,
        isNotNull,
      );
    });

    testWidgets('not booked: tapping says to book first', (tester) async {
      final ds = FakeClassesDataSource()
        ..classes['c1'] = classRow(start: DateTime(2030, 1, 7, 18));
      await pumpClasses(tester, const ClassDetailScreen(classId: 'c1'), ds);
      await tester.tap(find.byKey(ClassBottomBar.chatKey));
      await settle(tester);
      final l = await AppLocalizations.delegate.load(const Locale('en'));
      expect(find.text(l.classes_chat_after_booking), findsOneWidget);
    });
  });

  group('Q8 the detail toast', () {
    testWidgets('sits on the 18 margin and above the action bar', (
      tester,
    ) async {
      final ds = FakeClassesDataSource()
        ..classes['c1'] = classRow(start: DateTime(2030, 1, 7, 18));
      await pumpClasses(
        tester,
        const ClassDetailScreen(classId: 'c1'),
        ds,
        size: const Size(390, 844),
      );
      await tester.tap(find.byKey(ClassBottomBar.chatKey));
      await tester.pump(const Duration(milliseconds: 400));
      final toast = tester.getRect(find.byType(DabblerToast));
      final bar = tester.getRect(find.byType(ClassBottomBar));
      expect(toast.left, DabblerSpacing.space6);
      expect(toast.right, 390 - DabblerSpacing.space6);
      expect(toast.bottom, lessThanOrEqualTo(bar.top - DabblerSpacing.space4));
      await settle(tester);
      await tester.pump(const Duration(seconds: 5));
    });
  });

  group('Q12 times read "6:00 PM" with a plain space', () {
    testWidgets('classTime in English and Arabic', (tester) async {
      late String en;
      late String ar;
      Widget probe(Locale locale, void Function(String) out) => Localizations(
        locale: locale,
        delegates: AppLocalizations.localizationsDelegates,
        child: Builder(
          builder: (context) {
            out(classTime(context, DateTime(2030, 1, 7, 18)));
            return const SizedBox();
          },
        ),
      );
      await tester.pumpWidget(probe(const Locale('en'), (s) => en = s));
      await tester.pumpWidget(probe(const Locale('ar'), (s) => ar = s));
      expect(en, '6:00 PM');
      expect(en.contains(kNarrowNoBreakSpace), isFalse);
      expect(ar.contains(kNarrowNoBreakSpace), isFalse);
      expect(ar, startsWith('6:00 '));
    });

    test('the shared helpers drop U+202F', () {
      expect(classWesternDigits('6:00\u202FPM'), '6:00 PM');
      expect(plainTimeSpaces('6:00\u202FPM'), '6:00 PM');
    });

    testWidgets('localeTimeChip in English', (tester) async {
      late String chip;
      await tester.pumpWidget(
        Localizations(
          locale: const Locale('en'),
          delegates: AppLocalizations.localizationsDelegates,
          child: Builder(
            builder: (context) {
              chip = localeTimeChip(
                context,
                const TimeOfDay(hour: 18, minute: 0),
              );
              return const SizedBox();
            },
          ),
        ),
      );
      expect(chip, '6:00 PM');
    });
  });
}
