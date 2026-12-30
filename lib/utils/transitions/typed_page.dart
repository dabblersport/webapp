import 'package:dabbler/core/navigation/form_close.dart';
import 'package:dabbler/features/home/presentation/widgets/app_side_navigation.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart'
    show DabblerPageType;
import 'package:flutter/cupertino.dart' show CupertinoPage;
import 'package:flutter/material.dart';

/// A routed page that says which of the eight page types it is
/// (`WEB-LAYOUT.md` §3). Every page of the router is one: the wrappers below
/// ask for the type, and `test/app/page_layout_guard_test.dart` checks that the
/// screen is laid out as it.
abstract interface class TypedPage {
  DabblerPageType get pageType;
}

/// Keeps the main navigation beside a pushed page on a medium or wide window
/// (Web layout 2), except beside a [DabblerPageType.focus] page, which stands
/// alone. [framed] is off for the tabs, which the shell frames.
Widget inPageFrame(bool framed, DabblerPageType pageType, Widget page) =>
    framed && pageType != DabblerPageType.focus
    ? PushedPageFrame(
        child: pageType == DabblerPageType.form
            ? FormCloseScope(child: page)
            : page,
      )
    : page;

/// The platform's own page, with its swipe back.
class CupertinoTransitionPage extends CupertinoPage<void> implements TypedPage {
  CupertinoTransitionPage({
    required Widget child,
    required this.pageType,
    super.key,
  }) : super(child: inPageFrame(true, pageType, child));

  @override
  final DabblerPageType pageType;
}

/// A page a widget pushes itself, without the router: the platform's
/// transition, and the navigation beside it on a medium or wide window.
/// Prefer a route.
class FramedPageRoute<T> extends MaterialPageRoute<T> implements TypedPage {
  FramedPageRoute({required WidgetBuilder builder, required this.pageType})
    : super(
        builder: (context) => inPageFrame(true, pageType, builder(context)),
      );

  @override
  final DabblerPageType pageType;
}
