import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

import 'profile_edit_fields.dart';

/// The body of the "Choose your avatar" sheet: 12 generated avatars that can
/// be shuffled, and the upload sources. Each action closes the sheet first and
/// then runs, exactly as before KAN-418.
class ProfileEditAvatarSheet extends StatefulWidget {
  const ProfileEditAvatarSheet({
    super.key,
    required this.choicesFor,
    required this.currentReference,
    required this.displayName,
    required this.uploading,
    required this.onPickGenerated,
    required this.onFromFile,
    required this.onFromGallery,
    this.onFromCamera,
  });

  /// The 12 references for a shuffle generation.
  final List<String> Function(int generation) choicesFor;
  final String? currentReference;
  final String displayName;
  final bool uploading;
  final Future<void> Function(String reference) onPickGenerated;
  final Future<void> Function() onFromFile;
  final Future<void> Function() onFromGallery;

  /// Null where the platform has no camera; the row is then absent.
  final Future<void> Function()? onFromCamera;

  @override
  State<ProfileEditAvatarSheet> createState() => _ProfileEditAvatarSheetState();
}

class _ProfileEditAvatarSheetState extends State<ProfileEditAvatarSheet> {
  int _generation = 0;

  void _closeThen(Future<void> Function() action) {
    Navigator.of(context).pop();
    action();
  }

  @override
  Widget build(BuildContext context) {
    final colors = DabblerColors.of(context);
    final choices = widget.choicesFor(_generation);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DabblerText(
          AppLocalizations.of(context).profile_edit_avatar_intro,
          style: DabblerType.subheadline,
          tone: DabblerTextTone.secondary,
        ),
        const DabblerGap.v(DabblerSpacing.space7),
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: DabblerSpacing.space2,
          crossAxisSpacing: DabblerSpacing.space2,
          children: [
            for (final reference in choices)
              Center(
                child: ProfileEditAvatar(
                  reference: reference,
                  fallbackSeed: widget.displayName,
                  size: DabblerAvatarSize.lg,
                  semanticLabel: AppLocalizations.of(
                    context,
                  ).profile_edit_avatar_option,
                  ringColor: widget.currentReference == reference
                      ? colors.brandPrimary
                      : null,
                  onTap: widget.uploading
                      ? null
                      : () =>
                            _closeThen(() => widget.onPickGenerated(reference)),
                ),
              ),
          ],
        ),
        const DabblerGap.v(DabblerSpacing.space5),
        DabblerButton(
          label: AppLocalizations.of(context).profile_edit_avatar_shuffle,
          icon: 'refresh',
          tone: DabblerButtonTone.outlined,
          fullWidth: true,
          onPressed: () => setState(() => _generation++),
        ),
        const DabblerGap.v(DabblerSpacing.space8),
        DabblerSection(
          title: AppLocalizations.of(context).profile_edit_upload_options,
          children: [
            _sourceRow(
              icon: 'folder-open',
              title: AppLocalizations.of(context).profile_edit_from_file,
              subtitle: AppLocalizations.of(context).profile_edit_from_file_sub,
              action: widget.onFromFile,
            ),
            _sourceRow(
              icon: 'gallery',
              title: AppLocalizations.of(context).profile_edit_from_gallery,
              subtitle: AppLocalizations.of(
                context,
              ).profile_edit_from_gallery_sub,
              action: widget.onFromGallery,
            ),
            if (widget.onFromCamera != null)
              _sourceRow(
                icon: 'camera',
                title: AppLocalizations.of(context).profile_edit_take_photo,
                subtitle: AppLocalizations.of(
                  context,
                ).profile_edit_take_photo_sub,
                action: widget.onFromCamera!,
              ),
          ],
        ),
      ],
    );
  }

  Widget _sourceRow({
    required String icon,
    required String title,
    required String subtitle,
    required Future<void> Function() action,
  }) {
    return DabblerInputRow(
      leading: DabblerIconTile.named(icon),
      title: title,
      subtitle: subtitle,
      trailing: const DabblerChevron(),
      enabled: !widget.uploading,
      onTap: widget.uploading ? null : () => _closeThen(action),
    );
  }
}
