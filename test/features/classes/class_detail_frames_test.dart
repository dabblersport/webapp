// KAN-1118: the class detail, course detail, manage and outcome frames of
// Classes & Courses (2A-3C, 5A-5D, 7A-7E), EN and AR, at the frames' 393x852
// with the frames' own data. Renders: --dart-define=CLASSES_FRAMES_DIR=<dir>.

import 'package:dabbler/features/classes/presentation/screens/class_detail_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/class_manage_screen.dart';
import 'package:dabbler/features/classes/presentation/screens/course_detail_screen.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_cancel_sheet.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_form_parts.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';
import 'class_detail_frames_support.dart';
import 'classes_harness.dart';

Finder _button(String label) =>
    find.widgetWithText(DabblerButton, label, skipOffstage: true);

void main() {
  setUpAll(loadRenderFonts);

  for (final locale in locales) {
    final ar = locale.languageCode == 'ar';
    final tag = ar ? 'AR' : 'EN';
    final l = lookupAppLocalizations(locale);

    for (final (code, tall, now, waitlistOnBook, data)
        in <(String, double, DateTime, bool, Map<String, dynamic>)>[
          ('2A', 985, frameDay(5, 3), false, frameClass(ar)),
          ('2B', 985, frameDay(5, 3), true, frameClass(ar, spotsLeft: 0)),
          (
            '2C',
            985,
            frameDay(5, 3),
            false,
            frameClass(ar, spotsLeft: 0, myStatus: 'waitlisted', position: 2),
          ),
          ('2D', 985, frameDay(4), false, frameClass(ar, myStatus: 'booked')),
          (
            '2E',
            985,
            frameDay(5, 10),
            false,
            frameClass(ar, myStatus: 'booked'),
          ),
          (
            '2F',
            852,
            frameDay(5, 3),
            false,
            frameClass(ar, myStatus: 'booked', cancelled: true),
          ),
        ]) {
      testWidgets('$code ($tag)', (tester) async {
        final ds = FrameDs()
          ..waitlistOnBook = waitlistOnBook
          ..classes = {'c1': data}
          ..courses = {'co1': frameCourse(ar, 'both')};
        const home = ClassDetailScreen(classId: 'c1');
        if (code != '2F') {
          await pumpDetailFrame(
            tester,
            home,
            ds,
            locale,
            now: now,
            height: tall,
          );
          await shootFrame(tester, '${code}_${tag}_full');
          await tester.pumpWidget(const SizedBox());
        }
        await pumpDetailFrame(tester, home, ds, locale, now: now);
        if (code == '2F') {
          await shootFrame(tester, '7E_$tag');
          await tester.tapAt(const Offset(195, 100));
          await settle(tester);
        }
        await shootFrame(tester, '${code}_$tag');
        if (code == '2A') {
          await tester.tap(_button(l.classes_book));
          await settle(tester);
          await shootFrame(tester, '7A_$tag');
        }
        if (code == '2B') {
          await tester.tap(_button(l.classes_join_waitlist));
          await settle(tester);
          await shootFrame(tester, '7B_$tag');
        }
        if (code == '2D') {
          await tester.tap(_button(l.classes_leave_class));
          await settle(tester);
          await shootFrame(tester, '7C_$tag');
        }
      });
    }

    for (final (code, mode, tall) in <(String, String, double)>[
      ('3A', 'both', ar ? 1049 : 1034),
      ('3B', 'course_only', 957),
      ('3C', 'drop_in_only', 957),
    ]) {
      testWidgets('$code ($tag)', (tester) async {
        final ds = FrameDs()..courses = {'co1': frameCourse(ar, mode, rows: 6)};
        const home = CourseDetailScreen(courseId: 'co1');
        await pumpDetailFrame(
          tester,
          home,
          ds,
          locale,
          now: frameDay(9),
          height: tall,
        );
        await shootFrame(tester, '${code}_${tag}_full');
        await tester.pumpWidget(const SizedBox());
        await pumpDetailFrame(tester, home, ds, locale, now: frameDay(9));
        await shootFrame(tester, '${code}_$tag');
      });
    }

    testWidgets('5A 5B ($tag)', (tester) async {
      final own = frameClass(ar, owner: true)..['course_id'] = null;
      final ds = FrameDs()
        ..roster = frameRoster(ar)
        ..classes = {'c1': own};
      const home = ClassManageScreen(classId: 'c1');
      await pumpDetailFrame(
        tester,
        home,
        ds,
        locale,
        partner: true,
        height: 951,
      );
      await shootFrame(tester, '5A_${tag}_full');
      await tester.pumpWidget(const SizedBox());
      await pumpDetailFrame(tester, home, ds, locale, partner: true);
      await shootFrame(tester, '5A_$tag');
      await tester.tap(find.byKey(ClassManageScreen.cancelKey));
      await settle(tester);
      await tester.enterText(
        find.descendant(
          of: find.byKey(ClassCancelSheet.reasonKey),
          matching: find.byType(EditableText),
        ),
        ar ? 'الملعب مغلق للصيانة' : 'Pitch closed for maintenance',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await settle(tester);
      await shootFrame(tester, '5B_$tag');
    });

    testWidgets('5C ($tag)', (tester) async {
      final ds = FrameDs()
        ..roster = frameRoster(ar, course: true)
        ..courses = {'co1': frameCourse(ar, 'both', owner: true)};
      await pumpDetailFrame(
        tester,
        const CourseManageScreen(courseId: 'co1'),
        ds,
        locale,
        partner: true,
        now: frameDay(9),
      );
      await shootFrame(tester, '5C_$tag');
    });

    testWidgets('2G 7D ($tag)', (tester) async {
      Widget page(Widget body) => DabblerPage(body: SafeArea(child: body));
      final yes = <(String, DabblerButton)>[
        (
          ar ? 'الافتراضي' : 'Default',
          DabblerButton(
            label: l.classes_book,
            size: DabblerButtonSize.medium,
            fullWidth: true,
            onPressed: () {},
          ),
        ),
        (
          ar ? 'ثانوي' : 'Secondary',
          DabblerButton(
            label: l.classes_join_waitlist,
            tone: DabblerButtonTone.secondary,
            size: DabblerButtonSize.medium,
            fullWidth: true,
            onPressed: () {},
          ),
        ),
        (
          ar ? 'محايد' : 'Neutral',
          DabblerButton(
            label: l.classes_leave_class,
            tone: DabblerButtonTone.neutral,
            size: DabblerButtonSize.medium,
            fullWidth: true,
            onPressed: () {},
          ),
        ),
        (
          ar ? 'معطّل' : 'Disabled',
          DabblerButton(
            label: l.classes_leave_locked,
            tone: DabblerButtonTone.neutral,
            size: DabblerButtonSize.medium,
            fullWidth: true,
            disabled: true,
          ),
        ),
        (
          ar ? 'هدّام' : 'Destructive',
          DabblerButton(
            label: l.classes_cancel_class,
            tone: DabblerButtonTone.filled,
            size: DabblerButtonSize.medium,
            fullWidth: true,
            onPressed: () {},
          ),
        ),
        (
          ar ? 'جارٍ التحميل' : 'Loading',
          DabblerButton(
            label: l.classes_book,
            size: DabblerButtonSize.medium,
            fullWidth: true,
            loading: true,
            onPressed: () {},
          ),
        ),
      ];
      await pumpDetailFrame(
        tester,
        page(
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                ClassTopRow(
                  title: ar ? 'حالات الإجراء الأساسي' : 'Primary action states',
                  backLabel: l.auth_back,
                  onBack: () {},
                ),
                const SizedBox(height: 30),
                for (final (label, button) in yes) ...<Widget>[
                  DabblerText(
                    label,
                    style: DabblerType.caption1,
                    weight: DabblerTextWeight.semibold,
                    tone: DabblerTextTone.tertiary,
                  ),
                  const SizedBox(height: 6),
                  button,
                  const SizedBox(height: 12),
                ],
              ],
            ),
          ),
        ),
        FrameDs(),
        locale,
      );
      await shootFrame(tester, '2G_$tag');
      await tester.pumpWidget(const SizedBox());
      await pumpDetailFrame(
        tester,
        page(
          Stack(
            children: <Widget>[
              PositionedDirectional(
                start: 18,
                end: 18,
                bottom: 110 - 34,
                child: DabblerDrawnType(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 8,
                    children: <Widget>[
                      DabblerToast(
                        tone: DabblerToastTone.success,
                        message: l.classes_booked_see_you(
                          ar ? 'الإثنين' : 'Monday',
                        ),
                      ),
                      DabblerToast(
                        tone: DabblerToastTone.warning,
                        message: l.classes_toast_waitlist_added(2),
                      ),
                      DabblerToast(
                        tone: DabblerToastTone.neutral,
                        message: l.classes_toast_left_named(jfsTitle(ar)),
                        action: DabblerToastAction(
                          label: l.classes_undo,
                          onPressed: () {},
                        ),
                      ),
                      DabblerToast(
                        tone: DabblerToastTone.error,
                        message: l.classes_toast_class_cancelled,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        FrameDs(),
        locale,
      );
      await shootFrame(tester, '7D_$tag');
    });
  }
}
