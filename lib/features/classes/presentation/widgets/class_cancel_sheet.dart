import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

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
  title: title,
  detent: DabblerSheetDetent.content,
  builder: (_) => ClassCancelSheet(
    description: description,
    confirmLabel: confirmLabel,
    keepLabel: keepLabel,
  ),
);

class ClassCancelSheet extends StatefulWidget {
  const ClassCancelSheet({
    super.key,
    required this.description,
    required this.confirmLabel,
    this.keepLabel,
  });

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
      actions: DabblerSheetActions(
        children: <Widget>[
          DabblerButton(
            key: ClassCancelSheet.confirmKey,
            label: widget.confirmLabel,
            fullWidth: true,
            size: DabblerButtonSize.full,
            tone: DabblerButtonTone.destructive,
            onPressed: () {
              final r = _reason.text.trim();
              Navigator.of(
                context,
              ).pop(ClassCancelChoice(r.isEmpty ? null : r));
            },
          ),
          DabblerButton(
            label: widget.keepLabel ?? l.classes_keep_class,
            fullWidth: true,
            size: DabblerButtonSize.full,
            tone: DabblerButtonTone.neutral,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      children: <Widget>[
        DabblerText(widget.description, style: DabblerType.subheadline),
        DabblerTextField(
          key: ClassCancelSheet.reasonKey,
          variant: DabblerTextFieldVariant.multiline,
          controller: _reason,
          label: l.classes_cancel_reason,
          rows: 2,
        ),
      ],
    );
  }
}
