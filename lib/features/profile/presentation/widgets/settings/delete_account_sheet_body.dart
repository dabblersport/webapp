import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/services.dart'
    show
        TextCapitalization,
        TextEditingValue,
        TextInputFormatter,
        TextInputType;
import 'package:flutter/widgets.dart';

/// The body of the delete-account confirmation sheet (`Settings.dc.html:403`):
/// the warning, the word to type, the destructive confirm and the cancel.
class DeleteAccountSheetBody extends StatefulWidget {
  const DeleteAccountSheetBody({
    super.key,
    required this.confirmController,
    required this.deleting,
    required this.onConfirm,
    required this.onCancel,
  });

  final TextEditingController confirmController;
  final bool deleting;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  /// The word to type. The same Latin word in every language.
  static const String token = 'DELETE';

  static const Key fieldKey = ValueKey<String>('delete-account-field');
  static const Key confirmKey = ValueKey<String>('delete-account-confirm');

  @override
  State<DeleteAccountSheetBody> createState() => _DeleteAccountSheetBodyState();
}

class _DeleteAccountSheetBodyState extends State<DeleteAccountSheetBody>
    with WidgetsBindingObserver {
  // The screen disposes its controller as the sheet starts to close, while the
  // field is still on screen; the field edits this one and hands the text over.
  late final TextEditingController _controller = TextEditingController(
    text: widget.confirmController.text,
  );
  final FocusNode _focus = FocusNode();
  final GlobalKey _confirmAnchor = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _focus.addListener(_showConfirm);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  // The keyboard opening shortens the sheet after the field takes focus.
  @override
  void didChangeMetrics() => _showConfirm();

  /// While typing, the button under the field stays in view with it.
  void _showConfirm() {
    if (!_focus.hasFocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _confirmAnchor.currentContext;
      if (!mounted || target == null || !_focus.hasFocus) return;
      Scrollable.ensureVisible(
        target,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: _focus.unfocus,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DabblerText(
            l10n.acct_delete_body,
            style: DabblerType.footnote,
            tone: DabblerTextTone.secondary,
          ),
          // The approved retention disclosure (KAN-160) stays: the frame's body
          // does not mention the payment and booking records that are kept.
          const DabblerGap.v(DabblerSpacing.space3),
          DabblerText(
            l10n.account_delete_dialog_warning,
            style: DabblerType.caption1,
            tone: DabblerTextTone.secondary,
          ),
          const DabblerGap.v(DabblerSpacing.space5),
          // The editable is one line of text high: a tap on the box around it,
          // or on the label, starts typing too.
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: widget.deleting ? null : _focus.requestFocus,
            child: DabblerTextField(
              key: DeleteAccountSheetBody.fieldKey,
              fieldStyle: DabblerTextFieldStyle.boxed,
              controller: _controller,
              onChanged: (text) => widget.confirmController.text = text,
              focusNode: _focus,
              label: l10n.acct_delete_type_label,
              placeholder: DeleteAccountSheetBody.token,
              enabled: !widget.deleting,
              // The Latin keyboard, also for someone who types in Arabic.
              keyboardType: TextInputType.visiblePassword,
              textCapitalization: TextCapitalization.characters,
              autocorrect: false,
              enableSuggestions: false,
              inputFormatters: const <TextInputFormatter>[_Capitals()],
            ),
          ),
          const DabblerGap.v(DabblerSpacing.space5),
          KeyedSubtree(
            key: _confirmAnchor,
            child: ValueListenableBuilder<TextEditingValue>(
              valueListenable: _controller,
              builder: (context, value, _) => DabblerButton(
                key: DeleteAccountSheetBody.confirmKey,
                label: l10n.acct_delete_confirm,
                tone: DabblerButtonTone.destructive,
                size: DabblerButtonSize.full,
                fullWidth: true,
                loading: widget.deleting,
                disabled: value.text != DeleteAccountSheetBody.token,
                onPressed: widget.deleting ? null : widget.onConfirm,
              ),
            ),
          ),
          const DabblerGap.v(DabblerSpacing.space3),
          DabblerButton(
            label: l10n.acct_cancel,
            tone: DabblerButtonTone.outlined,
            size: DabblerButtonSize.full,
            fullWidth: true,
            disabled: widget.deleting,
            onPressed: widget.onCancel,
          ),
          // Clear of the system navigation bar / home indicator.
          SizedBox(height: MediaQuery.viewPaddingOf(context).bottom),
        ],
      ),
    );
  }
}

/// Types every letter as a capital, so "delete" is the word too.
class _Capitals extends TextInputFormatter {
  const _Capitals();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.copyWith(text: newValue.text.toUpperCase());
}
