import 'package:dabbler/core/navigation/back_or_tab.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

import 'class_form_parts.dart';

/// The "Partner view" pill of a manage screen: the brand at a low mix.
class ClassPartnerPill extends StatelessWidget {
  const ClassPartnerPill({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = DabblerColors.of(context);
    return ClassPill(
      label: label,
      fill: DabblerSurface.tintedFillOf(colors, colors.brandPrimary),
      ink: colors.brandPrimary,
    );
  }
}

/// The head of a class's manage screen (frame 5A): the accent band under
/// the status bar with the back button, the title and the Partner view
/// pill, the class name, its day and time, and the three count tiles.
class ClassManageBand extends StatelessWidget {
  const ClassManageBand({
    super.key,
    required this.title,
    this.heading,
    this.sub,
    this.stats,
  });

  final String title;
  final String? heading;
  final String? sub;

  /// Value and label of each count tile.
  final List<(String, String)>? stats;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = DabblerColors.of(context);
    final top = MediaQuery.paddingOf(context).top;
    return DabblerSurface(
      fill: colors.tileAccentTone.surface,
      borderWidth: Radius.zero.x,
      radius: Radius.zero.x,
      padding: EdgeInsetsDirectional.only(
        start: DabblerSpacing.space6,
        end: DabblerSpacing.space6,
        top: top + DabblerSpacing.space2,
        // `padding:6px 18px 16px; gap:10px`.
        bottom: DabblerSpacing.space5 + DabblerSizing.borderDefault,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: DabblerSpacing.space3 + DabblerSizing.borderDefault,
        children: <Widget>[
          ClassTopRow(
            title: title,
            backLabel: l.auth_back,
            onBack: () => backOrTab(context),
            large: false,
            trailing: ClassPartnerPill(label: l.classes_partner_view),
          ),
          if (heading != null) DabblerText(heading!, style: DabblerType.title2),
          if (sub != null)
            DabblerText(
              sub!,
              style: DabblerType.footnote,
              weight: DabblerTextWeight.medium,
              tone: DabblerTextTone.secondary,
            ),
          if (stats != null)
            Row(
              spacing: DabblerSpacing.space3,
              children: <Widget>[
                for (final (value, label) in stats!)
                  Expanded(
                    child: DabblerSurface(
                      radius: DabblerRadius.xl,
                      // `padding:10px 12px; gap:2px`, the 11/15 label.
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: DabblerSpacing.space4,
                        vertical:
                            DabblerSpacing.space3 + DabblerSizing.borderDefault,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: DabblerSpacing.space1,
                        children: <Widget>[
                          DabblerText(value, style: DabblerType.figure),
                          DabblerText(
                            label,
                            style: DabblerType.tag,
                            weight: DabblerTextWeight.medium,
                            tone: DabblerTextTone.tertiary,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// The sticky actions of a manage screen (frames 5A, 5C): Edit and Message
/// group side by side, and the Cancel link under them.
class ClassManageActions extends StatelessWidget {
  const ClassManageActions({
    super.key,
    this.editKey,
    this.cancelKey,
    required this.busy,
    this.onEdit,
    this.onChat,
    this.cancelLabel,
    this.onCancel,
  });

  final Key? editKey;
  final Key? cancelKey;
  final bool busy;
  final VoidCallback? onEdit;
  final VoidCallback? onChat;
  final String? cancelLabel;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final buttons = <Widget>[
      if (onEdit != null)
        Expanded(
          child: DabblerButton(
            key: editKey,
            label: l.classes_edit,
            tone: DabblerButtonTone.secondary,
            size: DabblerButtonSize.medium,
            fullWidth: true,
            disabled: busy,
            onPressed: onEdit,
          ),
        ),
      if (onChat != null)
        Expanded(
          child: DabblerButton(
            label: l.classes_message_group,
            tone: DabblerButtonTone.neutral,
            size: DabblerButtonSize.medium,
            fullWidth: true,
            onPressed: onChat,
          ),
        ),
    ];
    if (buttons.isEmpty && onCancel == null) return const SizedBox.shrink();
    return ClassStickyBar(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (buttons.isNotEmpty)
            Row(spacing: DabblerSpacing.space3, children: buttons),
          if (onCancel != null && cancelLabel != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                top: DabblerSpacing.space3,
              ),
              child: Center(
                child: Semantics(
                  button: true,
                  child: GestureDetector(
                    key: cancelKey,
                    behavior: HitTestBehavior.opaque,
                    onTap: busy ? null : onCancel,
                    child: DabblerText(
                      cancelLabel!,
                      style: DabblerType.small,
                      weight: DabblerTextWeight.semibold,
                      tone: DabblerTextTone.error,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
