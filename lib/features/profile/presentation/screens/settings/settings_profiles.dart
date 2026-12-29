import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// The Settings root's Profiles group. Every account has exactly one profile
/// (Contributor or Partner, KAN-1083/KAN-1084): there is no add, switch or
/// convert flow, only Edit profile.
mixin SettingsProfilesMixin<T extends ConsumerStatefulWidget>
    on ConsumerState<T> {
  Widget leadingIcon(String name, {Color? color}) {
    final colors = DabblerColors.of(context);
    return DabblerIcon(
      name,
      size: DabblerSizing.iconMd,
      color: color ?? colors.textPrimary,
    );
  }

  /// The Profiles group: Edit profile.
  Widget buildProfileSection(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DabblerRowGroup(
      header: l10n.settings_section_profiles,
      children: [
        DabblerInputRow(
          flat: true,
          showDivider: false,
          onTap: () => context.push('/profile/edit'),
          leading: leadingIcon('edit'),
          title: l10n.profile_btn_edit,
          subtitle: l10n.settings_item_edit_profile_subtitle,
          trailing: const DabblerChevron(circled: true),
        ),
      ],
    );
  }

  void toast(
    String message, {
    DabblerToastTone tone = DabblerToastTone.neutral,
  }) {
    DabblerToastProvider.of(
      context,
    ).show(DabblerToastSpec(message: message, tone: tone));
  }
}
