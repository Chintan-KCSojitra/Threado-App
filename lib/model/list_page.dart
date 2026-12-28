/// A server page is independent of how many rows a view can display.
class ListPage {
  const ListPage._(this.rows, this.nextPage, this.hasPageNumber, this.totalPages);

  final List<Map> rows;
  final int? nextPage;
  final bool hasPageNumber;
  final int? totalPages;

  factory ListPage.read(int? status, dynamic body, {required int page, int? perPage}) {
    if (status != 200 || body is! Map || body['success'] != true || body['data'] is! List) {
      throw const FormatException('Invalid list response');
    }
    final data = body['data'] as List;
    if (data.any((row) => row is! Map)) throw const FormatException('Invalid list item');
    final meta = body['pagination'];
    if (meta != null && meta is! Map) throw const FormatException('Invalid pagination');
    final returned = _count(meta?['page']) ?? page;
    if (returned != page || page < 1) throw const FormatException('Unexpected page');
    final limit = _count(meta?['per_page']) ?? perPage;
    if (limit == 0) throw const FormatException('Invalid page size');
    final pages = _count(meta?['total_pages']);
    final total = _count(meta?['total']);
    final more = meta?['has_next'];
    final hasNext = switch (more) {
      true || 'true' => true,
      false || 'false' => false,
      null when pages != null => page < pages,
      null when total != null && limit != null => page * limit < total,
      null => limit != null && data.length >= limit,
      _ => throw const FormatException('Invalid next page flag'),
    };
    if (hasNext && pages != null && page >= pages) {
      throw const FormatException('Inconsistent final page');
    }
    return ListPage._(data.cast<Map>(), hasNext ? page + 1 : null, meta?['page'] != null, pages);
  }

  static int? _count(Object? raw) {
    if (raw == null) return null;
    final value = raw is int
        ? raw
        : raw is String
        ? int.tryParse(raw.trim())
        : null;
    if (value == null || value < 0) throw const FormatException('Invalid count');
    return value;
  }
}

/// IDs are opaque. Never convert nulls, collections or path fragments into IDs.
String? recordId(Object? raw) {
  if (raw is! String && raw is! int) return null;
  final id = raw.toString().trim();
  if (const {'', '.', '..', 'null', 'undefined'}.contains(id.toLowerCase()) ||
      RegExp(r'[/\\?#\s\x00-\x1f\x7f]').hasMatch(id)) {
    return null;
  }
  return id;
}
