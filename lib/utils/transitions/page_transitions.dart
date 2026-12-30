import 'package:dabbler/core/navigation/form_close.dart';
import 'package:dabbler/utils/transitions/typed_page.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart'
    show
        DabblerColors,
        DabblerMotion,
        DabblerPageType,
        DabblerRadius,
        DabblerScrimColors,
        DabblerSheet,
        DabblerSizing,
        DabblerWindowSize;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

export 'package:dabbler/utils/transitions/typed_page.dart';

/// The pages the routes return: a transition and a page type each.

/// Fade Transition - Smooth opacity change
class FadeTransitionPage extends CustomTransitionPage<void>
    implements TypedPage {
  FadeTransitionPage({
    required super.child,
    required this.pageType,
    super.key,
    Duration duration = DabblerMotion.pageTransition,
  }) : super(
         transitionsBuilder: (context, animation, secondaryAnimation, child) {
           return inPageFrame(
             true,
             pageType,
             FadeTransition(
               opacity: animation.drive(
                 Tween<double>(
                   begin: 0.0,
                   end: 1.0,
                 ).chain(CurveTween(curve: DabblerMotion.standardInOut)),
               ),
               child: child,
             ),
           );
         },
         transitionDuration: duration,
       );

  @override
  final DabblerPageType pageType;
}

/// Slide Transition - Slides from right (default) or other directions
class SlideTransitionPage extends CustomTransitionPage<void>
    implements TypedPage {
  SlideTransitionPage({
    required super.child,
    required this.pageType,
    super.key,
    Duration duration = DabblerMotion.pageTransitionSlide,
    SlideDirection direction = SlideDirection.fromRight,
  }) : super(
         transitionsBuilder: (context, animation, secondaryAnimation, child) {
           final offsetAnimation = animation.drive(
             Tween<Offset>(
               begin: direction.offset,
               end: Offset.zero,
             ).chain(CurveTween(curve: DabblerMotion.emphasizedDecelerate)),
           );

           return inPageFrame(
             true,
             pageType,
             SlideTransition(position: offsetAnimation, child: child),
           );
         },
         transitionDuration: duration,
       );

  @override
  final DabblerPageType pageType;
}

/// Scale Transition - Scales from center
class ScaleTransitionPage extends CustomTransitionPage<void>
    implements TypedPage {
  ScaleTransitionPage({
    required super.child,
    required this.pageType,
    super.key,
    Duration duration = DabblerMotion.pageTransition,
    Alignment alignment = Alignment.center,
    bool framed = true,
  }) : super(
         transitionsBuilder: (context, animation, secondaryAnimation, child) {
           return inPageFrame(
             framed,
             pageType,
             ScaleTransition(
               scale: animation.drive(
                 Tween<double>(
                   begin: 0.8,
                   end: 1.0,
                 ).chain(CurveTween(curve: DabblerMotion.emphasizedDecelerate)),
               ),
               alignment: alignment,
               child: FadeTransition(opacity: animation, child: child),
             ),
           );
         },
         transitionDuration: duration,
       );

  @override
  final DabblerPageType pageType;
}

/// Shared Axis Transition - Material Design 3 recommended
class SharedAxisTransitionPage extends CustomTransitionPage<void>
    implements TypedPage {
  SharedAxisTransitionPage({
    required super.child,
    required this.pageType,
    super.key,
    Duration duration = DabblerMotion.pageTransitionSlide,
    SharedAxisType type = SharedAxisType.horizontal,
    bool framed = true,
  }) : super(
         transitionsBuilder: (context, animation, secondaryAnimation, child) {
           return inPageFrame(
             framed,
             pageType,
             _buildSharedAxisTransition(
               animation: animation,
               secondaryAnimation: secondaryAnimation,
               child: child,
               type: type,
             ),
           );
         },
         transitionDuration: duration,
       );

  @override
  final DabblerPageType pageType;

  static Widget _buildSharedAxisTransition({
    required Animation<double> animation,
    required Animation<double> secondaryAnimation,
    required Widget child,
    required SharedAxisType type,
  }) {
    final primaryCurve = DabblerMotion.emphasizedDecelerate;
    final secondaryCurve = DabblerMotion.emphasizedAccelerate;

    switch (type) {
      case SharedAxisType.horizontal:
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.3, 0.0),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: animation, curve: primaryCurve)),
          child: FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position:
                  Tween<Offset>(
                    begin: Offset.zero,
                    end: const Offset(-0.3, 0.0),
                  ).animate(
                    CurvedAnimation(
                      parent: secondaryAnimation,
                      curve: secondaryCurve,
                    ),
                  ),
              child: child,
            ),
          ),
        );

      case SharedAxisType.vertical:
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.0, 0.3),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: animation, curve: primaryCurve)),
          child: FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position:
                  Tween<Offset>(
                    begin: Offset.zero,
                    end: const Offset(0.0, -0.3),
                  ).animate(
                    CurvedAnimation(
                      parent: secondaryAnimation,
                      curve: secondaryCurve,
                    ),
                  ),
              child: child,
            ),
          ),
        );

      case SharedAxisType.scaled:
        return ScaleTransition(
          scale: Tween<double>(
            begin: 0.8,
            end: 1.0,
          ).animate(CurvedAnimation(parent: animation, curve: primaryCurve)),
          child: FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween<double>(begin: 1.0, end: 1.1).animate(
                CurvedAnimation(
                  parent: secondaryAnimation,
                  curve: secondaryCurve,
                ),
              ),
              child: child,
            ),
          ),
        );
    }
  }
}

/// Fade Through Transition - Material Design 3 pattern
class FadeThroughTransitionPage extends CustomTransitionPage<void>
    implements TypedPage {
  FadeThroughTransitionPage({
    required super.child,
    required this.pageType,
    super.key,
    Duration duration = DabblerMotion.pageTransition,
    bool framed = true,
  }) : super(
         transitionsBuilder: (context, animation, secondaryAnimation, child) {
           return inPageFrame(
             framed,
             pageType,
             FadeTransition(
               opacity: animation.drive(
                 Tween<double>(begin: 0.0, end: 1.0).chain(
                   CurveTween(
                     curve: const Interval(
                       0.3,
                       1.0,
                       curve: DabblerMotion.standardInOut,
                     ),
                   ),
                 ),
               ),
               child: ScaleTransition(
                 scale: animation.drive(
                   Tween<double>(begin: 0.92, end: 1.0).chain(
                     CurveTween(curve: DabblerMotion.emphasizedDecelerate),
                   ),
                 ),
                 child: child,
               ),
             ),
           );
         },
         transitionDuration: duration,
       );

  @override
  final DabblerPageType pageType;
}

/// Bottom Sheet Style Transition - Slides from bottom. A full page, so on a
/// medium or wide window the navigation stays beside it (Web layout 3).
class BottomSheetTransitionPage extends CustomTransitionPage<void>
    implements TypedPage {
  BottomSheetTransitionPage({
    required super.child,
    required this.pageType,
    super.key,
    Duration duration = DabblerMotion.pageTransitionModal,
  }) : super(
         opaque: false,
         fullscreenDialog: true,
         barrierDismissible: true,
         barrierColor: DabblerScrimColors.light,
         transitionsBuilder: (context, animation, secondaryAnimation, child) {
           // The barrier is the route's own ModalBarrier, built outside this
           // transition, so it stays put and fades; only the page slides.
           if (DabblerMotion.reduceMotion(context))
             return inPageFrame(true, pageType, child);
           return inPageFrame(
             true,
             pageType,
             SlideTransition(
               position:
                   Tween<Offset>(
                     begin: const Offset(0.0, 1.0),
                     end: Offset.zero,
                   ).animate(
                     CurvedAnimation(
                       parent: animation,
                       curve: DabblerMotion.emphasizedDecelerate,
                       reverseCurve: DabblerMotion.emphasizedAccelerate,
                     ),
                   ),
               child: child,
             ),
           );
         },
         transitionDuration: duration,
       );

  @override
  final DabblerPageType pageType;
}

/// Adaptive modal route.
///
/// On compact screens it behaves like a bottom drawer sheet: as tall as its
/// content, capped at [mobileHeightFactor] of the screen — by default the
/// frames' create-drawer cap, `max-height: 94%`, `height: auto`
/// (`Home Feed.dc.html` `sheetP94`, `DabblerSheet.contentMaxFractionFull`).
/// On a medium or wide window it is a form's panel in the centre
/// (`WEB-LAYOUT.md` §3, type 4, and §4): as wide as a form page, as tall as a
/// sheet's dialog. A resize keeps what was typed.
class AdaptiveModalPage extends CustomTransitionPage<void>
    implements TypedPage {
  AdaptiveModalPage({
    required Widget child,
    super.key,
    Duration duration = DabblerMotion.pageTransition,
    this.maxDialogWidth = DabblerSheet.formPanelWidth,
    this.maxDialogHeightFraction = DabblerSheet.widePanelMaxFraction,
    this.mobileHeightFactor = DabblerSheet.contentMaxFractionFull,
    Color? barrierColorValue,
    this.transparentSurface = false,
  }) : super(
         opaque: false,
         barrierDismissible: true,
         barrierColor: barrierColorValue ?? DabblerScrimColors.light,
         child: _AdaptiveModalFrame(
           maxDialogWidth: maxDialogWidth,
           maxDialogHeightFraction: maxDialogHeightFraction,
           mobileHeightFactor: mobileHeightFactor,
           transparentSurface: transparentSurface,
           child: FormCloseScope(child: child),
         ),
         transitionsBuilder: (context, animation, secondaryAnimation, child) {
           final isWide = !DabblerWindowSize.of(context).isPhone;

           if (isWide) {
             return FadeTransition(
               opacity: animation.drive(
                 Tween<double>(
                   begin: 0.0,
                   end: 1.0,
                 ).chain(CurveTween(curve: DabblerMotion.emphasizedDecelerate)),
               ),
               child: ScaleTransition(
                 scale: animation.drive(
                   Tween<double>(begin: 0.96, end: 1.0).chain(
                     CurveTween(curve: DabblerMotion.emphasizedDecelerate),
                   ),
                 ),
                 child: child,
               ),
             );
           }

           if (DabblerMotion.reduceMotion(context)) return child;
           return SlideTransition(
             position: animation.drive(
               Tween<Offset>(
                 begin: const Offset(0.0, 1.0),
                 end: Offset.zero,
               ).chain(CurveTween(curve: DabblerMotion.emphasizedDecelerate)),
             ),
             child: child,
           );
         },
         transitionDuration: duration,
       );

  /// A form's panel (type 4).
  @override
  DabblerPageType get pageType => DabblerPageType.form;

  final double maxDialogWidth;
  final double maxDialogHeightFraction;
  final double mobileHeightFactor;
  final bool transparentSurface;
}

class _AdaptiveModalFrame extends StatefulWidget {
  const _AdaptiveModalFrame({
    required this.child,
    required this.maxDialogWidth,
    required this.maxDialogHeightFraction,
    required this.mobileHeightFactor,
    this.transparentSurface = false,
  });

  final Widget child;
  final double maxDialogWidth;
  final double maxDialogHeightFraction;
  final double mobileHeightFactor;
  final bool transparentSurface;

  @override
  State<_AdaptiveModalFrame> createState() => _AdaptiveModalFrameState();
}

class _AdaptiveModalFrameState extends State<_AdaptiveModalFrame> {
  /// Moves the form between the sheet and the panel with its state.
  final GlobalKey _formKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isWide = !DabblerWindowSize.of(context).isPhone;
    final sheetColor = widget.transparentSurface
        ? DabblerScrimColors.none
        : DabblerColors.of(context).surfaceCard;

    // Non-visual route plumbing: a transparent Material supplies the Material
    // ancestor (ink, text selection, default text style) the routed content
    // needs; it draws nothing.
    final Widget sheet = ClipRRect(
      borderRadius: isWide ? DabblerRadius.xlAll : DabblerRadius.topSheet,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        // The panel's edge, as every dialog has it.
        decoration: isWide
            ? BoxDecoration(
                borderRadius: DabblerRadius.xlAll,
                border: Border.all(
                  color: DabblerColors.of(context).borderDefault,
                  width: DabblerSizing.borderDefault,
                ),
              )
            : const BoxDecoration(),
        child: ColoredBox(
          color: sheetColor,
          child: KeyedSubtree(key: _formKey, child: widget.child),
        ),
      ),
    );
    final double keyboard = MediaQuery.viewInsetsOf(context).bottom;

    // Keep the drawer below the status bar: cap its height so a gap of at
    // least the top safe area (plus a small breathing margin) stays exposed.
    final topGap = MediaQuery.paddingOf(context).top + 12;

    return Material(
      type: MaterialType.transparency,
      child: isWide
          ? SafeArea(
              child: Padding(
                padding: EdgeInsets.only(bottom: keyboard),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: widget.maxDialogWidth,
                      maxHeight: size.height * widget.maxDialogHeightFraction,
                    ),
                    child: sheet,
                  ),
                ),
              ),
            )
          : Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: EdgeInsets.only(bottom: keyboard),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: (size.height * widget.mobileHeightFactor).clamp(
                      0.0,
                      size.height - topGap,
                    ),
                  ),
                  child: sheet,
                ),
              ),
            ),
    );
  }
}

/// Enum for slide directions
enum SlideDirection {
  fromRight(Offset(1.0, 0.0)),
  fromLeft(Offset(-1.0, 0.0)),
  fromTop(Offset(0.0, -1.0)),
  fromBottom(Offset(0.0, 1.0));

  final Offset offset;
  const SlideDirection(this.offset);
}

/// Enum for shared axis types
enum SharedAxisType { horizontal, vertical, scaled }
