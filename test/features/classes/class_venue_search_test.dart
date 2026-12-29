// KAN-1106: search in the class and course "Select Venue" sheet.
import 'package:dabbler/features/classes/domain/class_venue_space.dart';
import 'package:dabbler/features/classes/presentation/widgets/class_venue_sheet.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/render_mode.dart';
import 'classes_harness.dart';
import 'classes_render_support.dart';

Map<String, dynamic> _space(
  String id,
  String en,
  String? ar,
  String area, [
  String? space,
  String? spaceAr,
]) => <String, dynamic>{
  'id': id,
  'name_en': space ?? en,
  'name_ar': spaceAr ?? ar,
  'venue': {'name_en': en, 'name_ar': ar, 'area': area},
};

final _spaces = <Map<String, dynamic>>[
  _space('a', 'Padel Pro', 'بادل برو', 'JLT', 'Court 1', 'ملعب 1'),
  _space('b', 'Island Club', 'نادي الجزيرة', 'Al Quoz'),
  _space('c', 'Marina Towers', 'أبراج المارينا', 'Dubai Marina'),
  for (var i = 0; i < 12; i++) _space('x$i', 'Hall $i', 'صالة $i', 'Deira'),
];

Finder _row(String id) => find.byKey(ValueKey<String>('class-venue-$id'));
final _search = find.byKey(const ValueKey<String>('class-venue-search'));

void main() {
  setUpAll(loadRenderFonts);

  Future<List<ClassVenueSpace?>> open(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    List<Map<String, dynamic>>? spaces,
    Size size = const Size(393, 852),
  }) async {
    final picked = <ClassVenueSpace?>[];
    await pumpFrame(
      tester,
      Builder(
        builder: (context) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          key: const ValueKey<String>('open'),
          onTap: () async => picked.add(
            await pickClassVenue(context, sportId: 's1', selectedId: 'b'),
          ),
        ),
      ),
      FakeClassesDataSource()..spaces = spaces ?? _spaces,
      locale,
      partner: true,
      size: size,
    );
    await tester.tap(find.byKey(const ValueKey<String>('open')));
    await settle(tester);
    return picked;
  }

  Future<void> search(WidgetTester tester, String text) async {
    await tester.enterText(
      find.descendant(of: _search, matching: find.byType(EditableText)),
      text,
    );
    await settle(tester);
  }

  for (final locale in locales) {
    final tag = locale.languageCode;
    testWidgets('$tag: finds a venue by name, space and area, in either '
        'language', (tester) async {
      await open(tester, locale: locale);
      for (final (query, id) in <(String, String)>[
        (' padel PRO ', 'a'),
        ('court 1', 'a'),
        ('بادل', 'a'),
        ('ملعب', 'a'),
        ('al quoz', 'b'),
        ('الجزيره', 'b'),
        ('ابراج', 'c'),
      ]) {
        await search(tester, query);
        expect(find.byType(DabblerListRow), findsOneWidget, reason: query);
        expect(_row(id), findsOneWidget, reason: query);
      }
    });
  }

  testWidgets('no match says so, clearing brings the list back, and the '
      'sheet keeps its height', (tester) async {
    await open(tester);
    final field = tester.getRect(_search);
    await search(tester, 'zzz');
    expect(find.byType(DabblerListRow), findsNothing);
    expect(rich('No matches'), findsOneWidget);
    expect(tester.getRect(_search), field);
    await search(tester, 'island');
    expect(tester.getRect(_search), field);
    expect(
      find.descendant(of: _row('b'), matching: find.byType(DabblerIcon)),
      findsNWidgets(2),
      reason: 'the selected venue keeps its tick',
    );
    await search(tester, '');
    expect(_row('a'), findsOneWidget);
    expect(tester.getRect(_search), field);
  });

  testWidgets('a short list keeps its height too', (tester) async {
    await open(tester, spaces: _spaces.take(3).toList());
    final field = tester.getRect(_search);
    await search(tester, 'marina');
    expect(find.byType(DabblerListRow), findsOneWidget);
    expect(tester.getRect(_search), field);
  });

  testWidgets('tapping a filtered row picks it', (tester) async {
    final picked = await open(tester);
    await search(tester, 'marina');
    await tester.tap(_row('c'));
    await settle(tester);
    expect(picked.single!.id, 'c');
  });

  testWidgets('no venues: no search field', (tester) async {
    await open(tester, spaces: const []);
    expect(_search, findsNothing);
  });

  for (final (size, keyboard) in const <(Size, double)>[
    (Size(393, 852), 336),
    (Size(393, 852), 380),
    (Size(360, 640), 336),
  ]) {
    testWidgets('$size, keyboard $keyboard: the field stays put and the rows '
        'end above the keyboard', (tester) async {
      await open(tester, size: size);
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
      await settle(tester);
      final field = tester.getRect(_search);
      final list = find.byType(ListView);
      expect(field.top, greaterThan(50));
      expect(
        tester.getRect(list).bottom,
        lessThanOrEqualTo(size.height - keyboard),
      );
      expect(tester.getRect(list).height, greaterThanOrEqualTo(45));
      await tester.drag(list, const Offset(0, -60));
      await settle(tester);
      expect(tester.getRect(_search), field);
      await search(tester, 'marina');
      expect(tester.getRect(_search), field);
      expect(
        tester.getRect(_row('c')).bottom,
        lessThanOrEqualTo(size.height - keyboard),
      );
    });
  }
}
