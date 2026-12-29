// KAN-1078 item 4: Settings showed a hand-typed "1.7.10" while the build was
// 1.7.18. The version now comes from the build itself (pubspec `version:` or
// the release workflows' `--build-name`), read by package_info_plus
// (`version.json` on the web, CFBundleShortVersionString / versionName
// natively).

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// The running build's version name, e.g. "1.7.18". Empty while unknown.
final appVersionProvider = FutureProvider<String>((ref) async {
  try {
    final info = await PackageInfo.fromPlatform();
    return info.version;
  } catch (_) {
    return '';
  }
});
