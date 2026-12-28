import 'dart:async';

import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:thredo/model/list_page.dart';

/// Bridges server page numbers to the paging widget. One displayed batch may
/// consume several pages when all rows are ineligible or already visible.
class CompanyPaging<T> {
  CompanyPaging({required this.load, required this.decode});

  final Future<ListPage> Function(int page) load;
  final T? Function(Map row) decode;
  final _seen = <String>{};
  int? _next = 1;
  int _generation = 0;
  Completer<void>? _refresh;

  late final controller = PagingController<int, T>(
    getNextPageKey: (state) => state.keys?.isNotEmpty == true ? _next : 1,
    fetchPage: _fetch,
  );

  Future<List<T>> _fetch(int first) async {
    final generation = _generation;
    var page = first;
    final batch = <String, T>{};
    final skippedPages = <String>{};
    try {
      while (generation == _generation) {
        final result = await load(page);
        if (generation != _generation) return [];
        for (final row in result.rows) {
          final id = recordId(row['id']);
          if (id == null || _seen.contains(id) || batch.containsKey(id)) continue;
          final item = decode(row);
          if (item != null) batch[id] = item;
        }
        final next = result.nextPage;
        if (batch.isNotEmpty || next == null) {
          _next = next;
          _seen.addAll(batch.keys);
          return batch.values.toList(growable: false);
        }
        // A legacy endpoint ignoring page can otherwise repeat forever.
        if (!result.hasPageNumber &&
            !skippedPages.add(result.rows.map((row) => recordId(row['id'])).join('\u0000'))) {
          throw const FormatException('Repeated supplier page');
        }
        page = next;
      }
      return [];
    } on Exception {
      rethrow;
    } catch (_) {
      throw const FormatException('Invalid supplier response');
    } finally {
      if (generation == _generation) _finishRefresh();
    }
  }

  void _finishRefresh() {
    _refresh?.complete();
    _refresh = null;
  }

  void cancel() {
    _generation++;
    _finishRefresh();
    controller.cancel();
  }

  Future<void> refresh() {
    cancel();
    _next = 1;
    _seen.clear();
    final pending = _refresh = Completer<void>();
    controller.refresh();
    controller.fetchNextPage();
    return pending.future;
  }

  void dispose() {
    _generation++;
    _finishRefresh();
    controller.dispose();
  }
}
