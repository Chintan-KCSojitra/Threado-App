import 'package:thredo/api/dio_helper.dart';
import 'package:thredo/app_config.dart';
import 'package:thredo/model/color_list_response.dart';
import 'package:thredo/model/company_list_response.dart';
import 'package:thredo/model/list_page.dart';
import 'package:thredo/model/materials_list_response.dart';
import 'package:thredo/model/product_filters.dart';
import 'package:thredo/model/product_list_response.dart';

/// The Cubit owns the request lifetime. Every continuation uses the original
/// criteria and checks ownership before issuing another authenticated request.
class ProductCatalog {
  static Future<({List<ProductListData> products, int? nextPage, int? totalPages})> products({
    required int page,
    required int perPage,
    required String search,
    required ProductFilters filters,
    required List<ProductListData> previous,
    required bool Function() current,
    String? categoryId,
  }) async {
    final criteria = {if (search.trim().isNotEmpty) 'q': search.trim(), 'category_id': ?categoryId, ...filters.query};
    final seen = previous.map((product) => product.id).toSet();
    final incoming = <ProductListData>[];
    var cursor = page;
    while (current()) {
      final response = await DioHelper.getData(
        url: ApiConfig.productListEP,
        query: {'page': cursor, 'per_page': perPage, ...criteria},
        isHeader: true,
        forceRefresh: true,
      );
      final result = ListPage.read(response.statusCode, response.data, page: cursor, perPage: perPage);
      for (final row in result.rows) {
        final id = recordId(row['id']);
        if (id == null) throw const FormatException('Missing product ID');
        if (seen.add(id)) incoming.add(ProductListData.fromJson(row)..id = id);
      }
      final next = result.nextPage;
      if (next == null || incoming.isNotEmpty) {
        // The catalog may have shrunk since Home selected a discovery page.
        if (cursor > 1 && page > 1 && previous.isEmpty && incoming.isEmpty) {
          cursor = 1;
          page = 1;
          continue;
        }
        return (products: [...previous, ...incoming], nextPage: next, totalPages: result.totalPages);
      }
      if (!result.hasPageNumber) throw const FormatException('Product page did not advance');
      cursor = next;
    }
    throw const FormatException('Search superseded');
  }

  static Future<({List<CompanyListData>? companies, List<ColorListData>? colors, List<MaterialsData>? materials})>
  filterOptions(bool Function() current) async {
    final (companies, colors, materials) = await (
      _options(ApiConfig.companyListEP, CompanyListData.fromJson, current, perPage: 100),
      _options(ApiConfig.colorsEP, ColorListData.fromJson, current),
      _options(ApiConfig.materialsEP, MaterialsData.fromJson, current),
    ).wait;
    return (companies: companies, colors: colors, materials: materials);
  }

  // A failed facet is distinct from a successful empty list. The other two
  // remain usable, and a retry must not discard an applied selection.
  static Future<List<T>?> _options<T>(
    String url,
    T Function(dynamic) parse,
    bool Function() current, {
    int? perPage,
  }) async {
    var page = 1;
    final options = <String, T>{};
    try {
      while (current()) {
        final response = await DioHelper.getData(
          url: url,
          query: {if (page > 1 || perPage != null) 'page': page, 'per_page': ?perPage},
          isHeader: true,
        );
        final result = ListPage.read(response.statusCode, response.data, page: page, perPage: perPage);
        final before = options.length;
        for (final row in result.rows) {
          final id = recordId(row['id']);
          if (id != null) options.putIfAbsent(id, () => parse(row));
        }
        final next = result.nextPage;
        if (next == null) return options.values.toList(growable: false);
        if (!result.hasPageNumber && before == options.length) return null;
        page = next;
      }
    } catch (_) {
      return null;
    }
    return null;
  }
}
