import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

/// Shows [spec], whose button acts on the page of [context]: the toast goes when
/// that page does, and its button does nothing once the page is gone
/// (KAN-1142). A toast whose button works from anywhere is shown as usual.
void showPageToast(BuildContext context, DabblerToastSpec spec) {
  final toasts = DabblerToastProvider.maybeOf(context);
  if (toasts == null) return;
  final action = spec.action;
  final id = toasts.show(
    DabblerToastSpec(
      message: spec.message,
      id: spec.id,
      tone: spec.tone,
      action: action == null
          ? null
          : DabblerToastAction(
              label: action.label,
              onPressed: action.onPressed == null
                  ? null
                  : () {
                      if (context.mounted) action.onPressed!();
                    },
            ),
      duration: spec.duration,
      icon: spec.icon,
      gutter: spec.gutter,
      bottom: spec.bottom,
      drawnSize: spec.drawnSize,
    ),
  );
  ModalRoute.of(context)?.popped.then((_) {
    if (!toasts.isDisposed) toasts.dismiss(id);
  });
}
