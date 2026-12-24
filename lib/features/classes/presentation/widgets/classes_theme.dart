import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/material.dart';

/// The Classes & Courses frames are drawn under `data-theme="active"` (the
/// pink section theme): the tab, every class route and the sheets they open.
const DabblerTheme classesSectionTheme = DabblerTheme.active;

/// Re-tints [child] with the classes section theme's brand colours.
class ClassesThemed extends StatelessWidget {
  const ClassesThemed({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final colors = DabblerColors.resolve(
      theme: classesSectionTheme,
      brightness: base.brightness,
    );
    final extensions = Map<Object, ThemeExtension<dynamic>>.of(base.extensions)
      ..[DabblerColors] = colors;
    return Theme(
      data: base.copyWith(extensions: extensions.values),
      child: child,
    );
  }
}
