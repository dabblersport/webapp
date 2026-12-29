import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:dabbler/core/config/support_config.dart';
import 'package:dabbler/l10n/app_localizations.dart';

/// A mailto to [kSupportEmail]. The query is built by hand because
/// `Uri(queryParameters:)` writes spaces as `+`, which mail apps show as is.
Uri supportMailUri({required String subject, required String body}) {
  final s = Uri.encodeComponent(subject.replaceAll(RegExp(r'\s+'), ' ').trim());
  final b = Uri.encodeComponent(body);
  return Uri.parse('mailto:$kSupportEmail?subject=$s&body=$b');
}

/// Joins [lines] with the CRLF a mailto body asks for (RFC 6068), including
/// the line breaks typed inside a field.
String supportMailBody(List<String> lines) =>
    lines.join('\n').replaceAll(RegExp(r'\r\n|\r|\n'), '\r\n');

/// The app version and the platform: all a mail says beyond the form.
List<String> supportDeviceLines(AppLocalizations l10n, String version) => [
  if (version.isNotEmpty)
    l10n.bug_device_app_version(DabblerType.toWesternDigits(version)),
  l10n.bug_device_platform(supportPlatformName(l10n)),
];

String supportPlatformName(AppLocalizations l10n) {
  if (kIsWeb) return l10n.bug_platform_web;
  return switch (defaultTargetPlatform) {
    TargetPlatform.android => 'Android',
    TargetPlatform.iOS => 'iOS',
    TargetPlatform.windows => 'Windows',
    TargetPlatform.macOS => 'macOS',
    TargetPlatform.linux => 'Linux',
    TargetPlatform.fuchsia => l10n.bug_platform_unknown,
  };
}

/// Opens the user's mail app with a prepared message and says what is left to
/// do. A dialog, not a toast: it is still there when the user comes back from
/// the mail app, and the address stays readable for as long as they need it.
Future<void> openSupportMail(
  BuildContext context, {
  required String subject,
  required String body,
}) async {
  // No canLaunchUrl: it needs package-visibility entries on Android and iOS,
  // while launchUrl itself answers false when no app takes the mail.
  var opened = false;
  try {
    opened = await launchUrl(
      supportMailUri(subject: subject, body: body),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    opened = false;
  }
  if (!context.mounted) return;

  final l10n = AppLocalizations.of(context);
  final toasts = DabblerToastProvider.of(context);
  await showDabblerDialog<void>(
    context: context,
    builder: (ctx) {
      void close() => Navigator.pop(ctx);
      final ok = DabblerDialogAction(
        label: l10n.support_mail_ok,
        onPressed: close,
      );
      final copy = DabblerDialogAction(
        label: l10n.support_mail_copy,
        onPressed: () async {
          close();
          await Clipboard.setData(const ClipboardData(text: kSupportEmail));
          if (toasts.isDisposed) return;
          toasts.show(DabblerToastSpec(message: l10n.support_mail_copied));
        },
      );
      return DabblerDialog(
        title: opened
            ? l10n.support_mail_ready_title
            : l10n.support_mail_no_app_title,
        description: opened
            ? l10n.support_mail_ready(kSupportEmail)
            : l10n.support_mail_no_app(kSupportEmail),
        onClose: close,
        primaryAction: opened ? ok : copy,
        secondaryAction: opened ? null : ok,
      );
    },
  );
}
