import 'package:dabbler/core/utils/search_fold.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('case, spaces and an empty query', () {
    expect(searchMatches('  jLt ', ['Padel Pro JLT']), isTrue);
    expect(searchMatches('   ', [null]), isTrue);
    expect(searchMatches('xyz', ['Padel Pro JLT', null]), isFalse);
  });

  test('Arabic spelling differences do not hide a name', () {
    expect(searchMatches('ابراج', ['بادل برو أبراج']), isTrue);
    expect(searchMatches('أبراج', ['بادل برو ابراج']), isTrue);
    expect(searchMatches('الجزيره', ['نادي الجزيرة']), isTrue);
    expect(searchMatches('مصطفي', ['ملعب مصطفى']), isTrue);
    expect(searchMatches('ملعب', ['مَلْعَب ١']), isTrue);
    expect(searchMatches('إمارات', ['آمارات']), isTrue);
  });
}
