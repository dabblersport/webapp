import 'package:dabbler/core/errors/error_text.dart';
import 'package:dabbler/core/services/connectivity_service.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The error card of an empty Home tab, the same on every tab: what failed,
/// a line about the connection when that is the cause, and Retry.
///
/// While it shows a connection error, the tab loads again by itself when the
/// connection watcher reports the link back.
class HomeFeedErrorSliver extends ConsumerWidget {
  const HomeFeedErrorSliver({
    super.key,
    required this.error,
    required this.onRetry,
    this.title,
    this.connectionText,
    this.retryLabel,
  });

  /// The caught error or Failure. Never shown; it only picks the words.
  final Object error;
  final VoidCallback onRetry;

  /// Defaults to "Could not load feed".
  final String? title;

  /// The tab's own wording for a connection problem and for Retry, where its
  /// design has one (Active).
  final String? connectionText;
  final String? retryLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final offline = isConnectionError(error);
    if (offline) {
      ref.listen<ConnectionStatus>(connectivityProvider, (previous, next) {
        if (previous != ConnectionStatus.online &&
            next == ConnectionStatus.online) {
          // A successful Retry reports the link back too; after the frame
          // this card is gone and there is nothing to load again.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) onRetry();
          });
          WidgetsBinding.instance.ensureVisualUpdate();
        }
      });
    }
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsetsDirectional.only(top: DabblerSpacing.space3),
        child: DabblerEmptyState.error(
          icon: offline ? 'wifi-square' : 'danger',
          title: title ?? l.feed_could_not_load,
          text: offline
              ? connectionText ?? l.error_connection
              : errorDetail(l, error),
          size: DabblerEmptyStateSize.inline,
          onRetry: onRetry,
          retryLabel: retryLabel ?? l.feed_retry,
        ),
      ),
    );
  }
}
