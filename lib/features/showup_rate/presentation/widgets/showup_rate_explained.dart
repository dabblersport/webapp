import 'package:dabbler/features/showup_rate/domain/showup_rate.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/utils/transitions/app_sheet_route.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

/// "How it's counted" for the owner's show-up rate, opened from the profile's
/// Show-up rate box (`Profiles.dc.html`, `How it's counted sheet` frames,
/// KAN-1119): the figure, then what counts. A rate the server does not give
/// yet is the box's dash, and says why.
Future<void> showShowUpRateExplained(
  BuildContext context, {
  required ShowUpRate? rate,
}) => showAppSheet<void>(
  context: context,
  title: AppLocalizations.of(context).showup_rate_how_counted,
  detent: DabblerSheetDetent.content,
  showCloseButton: false,
  builder: (BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final int? percent = rate?.rate;
    return DabblerSheetBody(
      spacing: DabblerSpacing.space4,
      children: <Widget>[
        DabblerStatGrid(
          children: <DabblerStatTile>[
            DabblerStatTile(
              span: DabblerStatGrid.columns,
              tone: DabblerStatTileTone.info,
              metrics: DabblerFeedMetrics.drawn,
              fitValue: true,
              value: percent == null
                  ? '\u2014'
                  : l10n.showup_rate_percent(percent),
              label: l10n.showup_rate_title,
              sub: rate != null && !rate.enough
                  ? l10n.showup_rate_not_enough
                  : null,
            ),
          ],
        ),
        DabblerText(
          l10n.showup_rate_counted,
          style: DabblerType.copyRelaxed,
          tone: DabblerTextTone.secondary,
          drawnSize: true,
        ),
      ],
    );
  },
);
