import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart'
    show MaterialApp, ThemeData, ThemeExtension;
import 'package:flutter/widgets.dart';

/// Rendered when app bootstrap (env/config/Firebase/Supabase/theme
/// initialization in `main()`) throws before [runApp] can mount the real
/// app tree.
///
/// KAN-196: this used to be a debug-mode `rethrow` in `main()`, which
/// propagates out of `runZonedGuarded`'s body into its `onError` handler,
/// which only prints -- `runApp()` is never called on that path, and the
/// user is left on a blank white page (web) or a splash screen that never
/// gets dismissed (iOS/native, since splash removal is tied to the first
/// Flutter frame). A "best-effort" `runApp(MyApp())` fallback was no better:
/// `MyApp`'s widget tree reads `Supabase.instance`/`the Material theme` immediately,
/// both uninitialized on this path, so it throws again deeper in the tree
/// with nothing rendered either way. Neither branch ever surfaced a real
/// error state. This widget has no dependency on anything bootstrap may
/// have failed to set up, so it can always render.
class BootstrapErrorApp extends StatelessWidget {
  const BootstrapErrorApp({super.key, required this.error, this.stackTrace});

  final Object error;
  final StackTrace? stackTrace;

  @override
  Widget build(BuildContext context) {
    // The design-system colours resolve without any bootstrap state, so this
    // screen can always render. `MaterialApp` is only the non-visual host the
    // design-system components require.
    final colors = DabblerColors.resolve(
      theme: DabblerTheme.main,
      brightness: Brightness.light,
    );
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: ThemeData(extensions: <ThemeExtension<dynamic>>[colors]),
      home: Builder(
        builder: (context) {
          return DabblerPageLayout(
            type: DabblerPageType.focus,
            child: Center(
              child: SingleChildScrollView(
                padding: DabblerInsets.screen,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DabblerBanner(
                      tone: DabblerBannerTone.error,
                      // Localized and generic (KAN-603): the raw error is
                      // logged by main(), never shown to the user.
                      title: AppLocalizations.of(context).bootstrap_error_title,
                      message: AppLocalizations.of(
                        context,
                      ).bootstrap_error_message,
                    ),
                    if (kDebugMode && stackTrace != null) ...[
                      const DabblerGap.v(DabblerSpacing.space4),
                      DabblerText(
                        '$stackTrace',
                        maxLines: 16,
                        overflow: TextOverflow.fade,
                        style: DabblerType.caption2,
                        tone: DabblerTextTone.tertiary,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
