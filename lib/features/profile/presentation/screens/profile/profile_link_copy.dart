import 'package:dabbler/utils/helpers/share_links.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// The owner's copy-link pill (KAN-1113): copies the profile's public link
/// and flips the pill to "Link copied" for a short toast interval.
mixin ProfileLinkCopy<T extends StatefulWidget> on State<T> {
  bool linkCopied = false;

  Future<void> copyOwnProfileLink(String profileId) async {
    await Clipboard.setData(
      ClipboardData(
        text: ShareLinks.profile(profileId, sharerProfileId: profileId),
      ),
    );
    if (!mounted) return;
    setState(() => linkCopied = true);
    await Future<void>.delayed(DabblerMotion.toastShort);
    if (mounted) setState(() => linkCopied = false);
  }
}
