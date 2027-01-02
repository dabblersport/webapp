import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

/// KAN-1154: where Book, Join or RSVP would be, why a Partner has none of
/// them. The bottom bar of the class, course, game and meetup pages.
class PartnerCantJoinBar extends StatelessWidget {
  const PartnerCantJoinBar({super.key, this.price, this.caption});

  /// The price and its unit, drawn only in the card of a wide window, as the
  /// page's own bar does; the phone page shows the message alone.
  final String? price;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final carded = DabblerActionCardScope.holds(context);
    return DabblerActionBar(
      price: carded ? price : null,
      caption: carded ? caption : null,
      primary: DabblerText(
        AppLocalizations.of(context).partner_cant_join,
        style: DabblerType.footnoteRelaxed,
        tone: DabblerTextTone.secondary,
        textAlign: TextAlign.center,
      ),
    );
  }
}
