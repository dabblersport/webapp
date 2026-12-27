import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One read of a history: its rows, and where the next read starts; a null
/// [next] is the end of the history.
typedef HistoryChunk<T> = ({List<T> items, DateTime? next});

/// A history as far as it has been read (Classes history, KAN-1116; Games
/// history, KAN-1117): past only, newest first.
@immutable
class HistoryList<T> {
  const HistoryList({
    required this.items,
    this.next,
    this.loadingMore = false,
    this.moreFailed = false,
  });

  final List<T> items;

  /// The cursor of the next read; null when everything is loaded.
  final DateTime? next;
  final bool loadingMore;

  /// The last read past the first page failed; [HistoryNotifier.loadMore]
  /// tries it again.
  final bool moreFailed;

  bool get hasMore => next != null;
}

/// Reads a history page by page. [A] is the tab.
abstract class HistoryNotifier<T, A>
    extends AutoDisposeFamilyAsyncNotifier<HistoryList<T>, A> {
  /// The rows before [before], or the newest ones when it is null. Throws the
  /// repository's Failure.
  Future<HistoryChunk<T>> fetch(A arg, DateTime? before);

  /// Identifies a row: two reads may overlap where rows share a start time.
  String idOf(T item);

  @override
  Future<HistoryList<T>> build(A arg) async {
    final read = await _read(arg, null, const <String>{});
    return HistoryList<T>(items: read.items, next: read.next);
  }

  /// Reads on until something new turns up or the history ends: a whole page
  /// may hold only rows this list leaves out.
  Future<HistoryChunk<T>> _read(A arg, DateTime? from, Set<String> seen) async {
    var cursor = from;
    while (true) {
      final chunk = await fetch(arg, cursor);
      final fresh = <T>[
        for (final i in chunk.items)
          if (!seen.contains(idOf(i))) i,
      ];
      final next = chunk.next;
      if (fresh.isNotEmpty || next == null) return (items: fresh, next: next);
      cursor = next;
    }
  }

  /// Appends the next page; does nothing while one is loading or at the end.
  Future<void> loadMore() async {
    final now = state.valueOrNull;
    if (now == null || !now.hasMore || now.loadingMore) return;
    state = AsyncData(
      HistoryList<T>(items: now.items, next: now.next, loadingMore: true),
    );
    final link = ref.keepAlive();
    try {
      final more = await _read(arg, now.next, {
        for (final i in now.items) idOf(i),
      });
      state = AsyncData(
        HistoryList<T>(
          items: <T>[...now.items, ...more.items],
          next: more.next,
        ),
      );
    } catch (_) {
      state = AsyncData(
        HistoryList<T>(items: now.items, next: now.next, moreFailed: true),
      );
    } finally {
      link.close();
    }
  }
}

/// The cursor after a page of [starts] (newest first) read with [limit] rows
/// from [before]; null when the page came back short. One second past the last
/// start, so a row sharing that start time with the page's end is not skipped;
/// if the whole page shares it, the last start itself, to move on.
DateTime? historyCursor(List<DateTime> starts, int limit, DateTime? before) {
  if (starts.length < limit) return null;
  final last = starts.last;
  final overlap = last.copyWith(second: last.second + 1);
  return overlap == before ? last : overlap;
}
