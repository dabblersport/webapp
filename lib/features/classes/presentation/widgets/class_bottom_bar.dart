import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

import 'class_frame_metrics.dart';

/// The detail's bottom bar (§2A-2F): a hairline, an optional status line,
/// then the round chat button (when [onChat] is given or [showChat]) beside
/// the primary action.
class ClassBottomBar extends StatelessWidget {
  const ClassBottomBar({
    super.key,
    this.status,
    this.showChat = false,
    this.onChat,
    this.price,
    this.priceCaption,
    required this.action,
  });

  final Widget? status;
  final bool showChat;
  final VoidCallback? onChat;
  final Widget action;

  /// The price and its unit, drawn only when the bar stands in the card of a
  /// wide window; the phone page shows them in its price card alone.
  final String? price;
  final String? priceCaption;

  static const chatKey = ValueKey<String>('class-chat');

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: ClassFrame.gapLine,
      children: <Widget>[
        ?status,
        Row(
          spacing: DabblerSpacing.space3,
          children: <Widget>[
            if (showChat || onChat != null)
              DabblerRoundIconButton(
                borderOutside: true,
                key: chatKey,
                icon: 'messages-2',
                size: DabblerRoundIconButtonSize.large,
                semanticLabel: l.classes_open_chat,
                onPressed: onChat,
              ),
            Expanded(child: action),
          ],
        ),
      ],
    );
    if (DabblerActionCardScope.holds(context)) {
      return DabblerActionCardBody(
        price: price,
        caption: priceCaption,
        actions: <Widget>[content],
      );
    }
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const DabblerDivider(strong: true),
        Padding(
          padding: EdgeInsetsDirectional.only(
            start: DabblerSpacing.space6,
            end: DabblerSpacing.space6,
            top: DabblerSpacing.space4,
            bottom: bottom > DabblerSpacing.space8
                ? bottom
                : DabblerSpacing.space8,
          ),
          child: content,
        ),
      ],
    );
  }
}

/// A status line of the bottom bar: a glyph and text in one tone, and an
/// optional dimmer fact after a dot.
class ClassStatusLine extends StatelessWidget {
  const ClassStatusLine({
    super.key,
    required this.icon,
    required this.text,
    required this.tone,
    this.bold = false,
    this.extra,
  });

  final String icon;
  final String text;
  final DabblerTextTone tone;
  final bool bold;
  final String? extra;

  @override
  Widget build(BuildContext context) {
    final colors = DabblerColors.of(context);
    final color = switch (tone) {
      DabblerTextTone.success => colors.success.strong,
      DabblerTextTone.warning => colors.warning.strong,
      DabblerTextTone.error => colors.error.strong,
      _ => colors.textTertiary,
    };
    return Row(
      spacing: ClassFrame.gapTag,
      children: <Widget>[
        DabblerIcon(
          icon,
          size: ClassFrame.glyphLine,
          weight: bold ? DabblerIconWeight.bold : DabblerIconWeight.linear,
          color: color,
        ),
        Flexible(
          child: DabblerText(
            text,
            style: tone == DabblerTextTone.tertiary
                ? DabblerType.tag
                : DabblerType.captionNotif,
            weight: tone == DabblerTextTone.tertiary
                ? DabblerTextWeight.regular
                : DabblerTextWeight.semibold,
            tone: tone,
          ),
        ),
        if (extra != null) ...<Widget>[
          const _Dot(),
          DabblerText(
            extra!,
            style: DabblerType.captionNotif,
            tone: DabblerTextTone.tertiary,
          ),
        ],
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot();

  @override
  Widget build(BuildContext context) => const DabblerSurface(
    fill: DabblerPalette.subtle,
    borderWidth: 0,
    radius: DabblerRadius.pill,
    width: DabblerSpacing.space1,
    height: DabblerSpacing.space1,
  );
}
