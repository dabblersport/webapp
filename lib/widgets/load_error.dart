import 'package:dabbler/core/errors/error_text.dart';
import 'package:dabbler/core/services/connectivity_service.dart';
import 'package:dabbler/l10n/app_localizations.dart';
import 'package:dabbler_design_system/dabbler_design_system.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Loads a failed read again when the connection returns: the one way every
/// page and card does it (KAN-1135).
///
/// Put it around whatever stands for the read on screen, with the caught
/// [error]. It acts only on a connection error, only while it is on screen (a
/// covered page or a hidden tab waits until it is shown), and once per return
/// of the link. A null [error] does nothing.
class ReloadWhenBack extends ConsumerStatefulWidget {
  const ReloadWhenBack({
    super.key,
    required this.error,
    required this.onReload,
    required this.child,
  });

  /// The caught error or Failure of the read, or null when it did not fail.
  final Object? error;

  /// Sends the failed read again.
  final VoidCallback? onReload;

  final Widget child;

  @override
  ConsumerState<ReloadWhenBack> createState() => _ReloadWhenBackState();
}

class _ReloadWhenBackState extends ConsumerState<ReloadWhenBack> {
  /// The return count when each error was first shown, or last acted on. Kept
  /// by error, not by widget: a kept error shown again after the link came
  /// back is old and loads again, a new one waits for the next return.
  static final Expando<int> _seen = Expando<int>();

  /// When each error was last acted on. Its new request may still be on the
  /// way while the old error shows, so a second return does not repeat it.
  static final Expando<DateTime> _sent = Expando<DateTime>();

  /// For an error an [Expando] cannot hold (text).
  int? _seenHere;

  bool _scheduled = false;

  int? _seenFor(Object error) =>
      error is String ? _seenHere : _seen[error] ?? _seenHere;

  void _mark(Object error, int returns) {
    _seenHere = returns;
    if (error is! String) _seen[error] = returns;
  }

  @override
  void didUpdateWidget(ReloadWhenBack old) {
    super.didUpdateWidget(old);
    if (!identical(old.error, widget.error) && old.error != widget.error) {
      _seenHere = null;
    }
  }

  void _schedule() {
    if (_scheduled) return;
    _scheduled = true;
    // A successful Retry reports the link back too; after the frame this
    // widget is gone and there is nothing to load again.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!mounted) return;
      final Object? error = widget.error;
      if (error == null || !isConnectionError(error)) return;
      final int returns = ref.read(connectionReturnsProvider);
      if ((_seenFor(error) ?? returns) >= returns) return;
      _mark(error, returns);
      if (error is! String) {
        final DateTime now = DateTime.now();
        final DateTime? sent = _sent[error];
        if (sent != null &&
            now.difference(sent) < DabblerMotion.timeoutNetwork) {
          return;
        }
        _sent[error] = now;
      }
      widget.onReload?.call();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  Widget build(BuildContext context) {
    final Object? error = widget.error;
    if (error != null && widget.onReload != null && isConnectionError(error)) {
      final int returns = ref.watch(connectionReturnsProvider);
      final int? seen = _seenFor(error);
      if (seen == null) {
        _mark(error, returns);
      } else if (seen < returns && TickerMode.valuesOf(context).enabled) {
        _schedule();
      }
    }
    return widget.child;
  }
}

/// A read that failed, on a page or in a card: what failed, the connection
/// message when that is the cause, and Retry. The design system's error state
/// with the words picked from [error], plus [ReloadWhenBack].
class LoadError extends StatelessWidget {
  const LoadError({
    super.key,
    required this.error,
    required this.title,
    required this.onRetry,
    this.text,
    this.connectionText,
    this.icon = 'danger',
    this.size = DabblerEmptyStateSize.page,
    this.retryLabel,
  });

  /// The caught error or Failure. Never shown; it only picks the words.
  final Object? error;

  /// What failed ("Couldn't load games").
  final String title;

  /// The line under [title] for a failure that is not the connection's.
  /// Defaults to the app's own words in [error], if any.
  final String? text;

  /// The page's own wording for a connection problem, where its design has one.
  final String? connectionText;

  /// The glyph for a failure that is not the connection's.
  final String icon;
  final DabblerEmptyStateSize size;
  final VoidCallback? onRetry;
  final String? retryLabel;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = AppLocalizations.of(context);
    final bool offline = isConnectionError(error);
    return ReloadWhenBack(
      error: error,
      onReload: onRetry,
      child: DabblerEmptyState.error(
        icon: offline ? 'wifi-square' : icon,
        title: title,
        text: offline
            ? connectionText ?? l.error_connection
            : text ?? errorDetail(l, error),
        size: size,
        onRetry: onRetry,
        retryLabel: retryLabel ?? l.feed_retry,
      ),
    );
  }
}
