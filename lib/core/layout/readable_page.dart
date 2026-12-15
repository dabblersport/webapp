// KAN-1074 D17: holds a full page (a detail page with its own hero and
// action bar) to the readable width on a wide window, centred on the page
// ground, the way DabblerPage.maxContentWidth holds the other screens.

import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

class ReadablePage extends StatelessWidget {
  const ReadablePage({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: DabblerColors.of(context).bgPrimary,
    child: LayoutBuilder(
      builder: (context, c) => Center(
        child: SizedBox(
          width: c.maxWidth < DabblerPage.readableWidth
              ? c.maxWidth
              : DabblerPage.readableWidth,
          height: c.maxHeight,
          child: child,
        ),
      ),
    ),
  );
}
