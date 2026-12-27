import 'package:dabbler/features/showup_rate/domain/showup_rate.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/transitions/app_sheet_route.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

/// "How it's counted" for the owner's show-up rate, opened from the profile's
/// Show-up rate tile (KAN-1113). Says so when [rate] has too few games yet.
Future<void> showShowUpRateExplained(
  BuildContext context, {
  required ShowUpRate? rate,
}) => showAppSheet<void>(
  context: context,
  detent: DabblerSheetDetent.content,
  builder: (BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return DabblerSheetBody(
      spacing: DabblerSpacing.space3,
      children: <Widget>[
        DabblerText(l10n.showup_rate_how_counted, style: DabblerType.title3),
        if (rate != null)
          DabblerText(
            rate.enough
                ? l10n.showup_rate_basis(rate.confirmed)
                : l10n.showup_rate_not_enough,
          ),
        DabblerText(l10n.showup_rate_rule, tone: DabblerTextTone.secondary),
      ],
    );
  },
);
