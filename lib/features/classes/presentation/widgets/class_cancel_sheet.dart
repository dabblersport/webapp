import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

import 'class_outcome_sheets.dart';

/// What the partner confirmed: cancel, with an optional reason.
class ClassCancelChoice {
  const ClassCancelChoice(this.reason);
  final String? reason;
}

/// "Cancel this class?" with who is notified and the reason shared with the
/// players (design §5). Pops with a [ClassCancelChoice], or null to keep it.
Future<ClassCancelChoice?> showClassCancelSheet({
  required BuildContext context,
  required String title,
  required String description,
  required String confirmLabel,
  String? keepLabel,
}) => showDabblerSheet<ClassCancelChoice>(
  context: context,
  detent: DabblerSheetDetent.content,
  pageBackground: true,
  showCloseButton: false,
  // 5B: the bar 9 under the hairline, the content 15 under the bar.
  hairlineOutside: true,
  compactHandle: true,
  builder: (_) => DabblerDrawnType(
    child: ClassCancelSheet(
      title: title,
      description: description,
      confirmLabel: confirmLabel,
      keepLabel: keepLabel,
    ),
  ),
);

class ClassCancelSheet extends StatefulWidget {
  const ClassCancelSheet({
    super.key,
    required this.title,
    required this.description,
    required this.confirmLabel,
    this.keepLabel,
  });

  final String title;
  final String description;
  final String confirmLabel;

  /// The dismiss label; "Keep class" when null.
  final String? keepLabel;

  static const reasonKey = ValueKey<String>('class-cancel-reason');
  static const confirmKey = ValueKey<String>('class-cancel-confirm');

  @override
  State<ClassCancelSheet> createState() => _ClassCancelSheetState();
}

class _ClassCancelSheetState extends State<ClassCancelSheet> {
  final TextEditingController _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DabblerSheetBody(
      spacing: DabblerSpacing.space5,
      children: <Widget>[
        const ClassSheetTile(
          icon: 'warning-2',
          tone: DabblerIconTileTone.accent,
        ),
        DabblerText(widget.title, style: DabblerType.title2),
        DabblerText(
          widget.description,
          style: DabblerType.smallTight,
          tone: DabblerTextTone.secondary,
        ),
        DabblerTextField(
          key: ClassCancelSheet.reasonKey,
          fieldStyle: DabblerTextFieldStyle.boxed,
          label: l.classes_cancel_reason,
          controller: _reason,
        ),
        DabblerButton(
          key: ClassCancelSheet.confirmKey,
          label: widget.confirmLabel,
          fullWidth: true,
          size: DabblerButtonSize.medium,
          tone: DabblerButtonTone.filled,
          onPressed: () {
            final r = _reason.text.trim();
            Navigator.of(context).pop(ClassCancelChoice(r.isEmpty ? null : r));
          },
        ),
        DabblerButton(
          label: widget.keepLabel ?? l.classes_keep_class,
          fullWidth: true,
          size: DabblerButtonSize.medium,
          tone: DabblerButtonTone.neutral,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
