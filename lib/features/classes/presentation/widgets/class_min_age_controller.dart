import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

/// KAN-1153: the minimum age field's text, 1 to 99 whatever is typed or
/// pasted. Arabic digits become Western ones and anything else is dropped.
/// It works on the value because the creation text area takes no formatters.
class ClassMinAgeController extends TextEditingController {
  ClassMinAgeController(int? age) : super(text: age == null ? '' : '$age');

  static String _digits(String s) {
    final d = DabblerType.toWesternDigits(
      s,
    ).replaceAll(RegExp('[^0-9]'), '').replaceFirst(RegExp('^0+'), '');
    return d.length > 2 ? d.substring(0, 2) : d;
  }

  @override
  set value(TextEditingValue v) {
    final text = _digits(v.text);
    if (text == v.text) {
      super.value = v;
      return;
    }
    final caret = v.selection.isValid
        ? _digits(v.text.substring(0, v.selection.end)).length
        : text.length;
    super.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: caret),
    );
  }
}
