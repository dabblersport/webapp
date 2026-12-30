import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler/widgets/load_error.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';

/// The error card of an empty Home tab, the same on every tab: a [LoadError]
/// as a sliver, which also loads the tab again when the connection returns.
class HomeFeedErrorSliver extends StatelessWidget {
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
  Widget build(BuildContext context) => SliverToBoxAdapter(
    child: Padding(
      padding: const EdgeInsetsDirectional.only(top: DabblerSpacing.space3),
      child: LoadError(
        error: error,
        title: title ?? AppLocalizations.of(context).feed_could_not_load,
        connectionText: connectionText,
        size: DabblerEmptyStateSize.inline,
        onRetry: onRetry,
        retryLabel: retryLabel,
      ),
    ),
  );
}
