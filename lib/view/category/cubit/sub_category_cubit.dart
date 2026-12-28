import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:thredo/base/session_bound_cubit.dart';
import 'package:thredo/model/product_filters.dart';
import 'package:thredo/services/product_catalog.dart';
import 'package:thredo/view/category/cubit/sub_category_state.dart';

class SubCategoryCubit extends Cubit<SubCategoryState> with SessionBoundCubit<SubCategoryState> {
  SubCategoryCubit(this.categoryId) : super(const SubCategoryInitialState());

  final String categoryId;

  static const int _pageSize = 10;

  int _page = 1;
  int _productsRequestId = 0;
  int _filtersRequestId = 0;

  SubCategoryStateData get _dataState =>
      state is SubCategoryStateData ? (state as SubCategoryStateData) : const SubCategoryStateData();

  Future<void> init() async {
    if (!isSessionActive || _dataState.products.isNotEmpty || _dataState.isInitialLoading) return;
    await Future.wait([_replaceProducts(), fetchFilters()]);
  }

  Future<void> refreshProducts() async {
    if (!isSessionActive) return;
    await Future.wait([_replaceProducts(keepRows: true), fetchFilters(force: true)]);
  }

  Future<void> fetchFilters({bool force = false}) async {
    if (!isSessionActive || (!force && (_dataState.filtersLoaded || _dataState.isFiltersLoading))) return;
    final requestId = ++_filtersRequestId;
    bool current() => isSessionActive && requestId == _filtersRequestId;
    emit(_dataState.copyWith(isFiltersLoading: true, clearFiltersLoadError: true));
    final options = await ProductCatalog.filterOptions(current);
    if (!current()) return;
    final failed = options.companies == null || options.colors == null || options.materials == null;
    emit(
      _dataState.copyWith(
        companies: options.companies,
        colors: options.colors,
        materials: options.materials,
        isFiltersLoading: false,
        filtersLoaded:
            _dataState.filtersLoaded ||
            options.companies != null ||
            options.colors != null ||
            options.materials != null,
        filtersLoadError: failed ? 'Unable to load all filters. Please retry.' : null,
        clearFiltersLoadError: !failed,
      ),
    );
  }

  void setSearchQuery(String query) {
    if (!isSessionActive || query.trim() == _dataState.searchQuery) return;
    // Invalidate the previous request before waiting for the input debounce.
    _productsRequestId++;
    _page = 1;
    emit(
      _dataState.copyWith(
        searchQuery: query.trim(),
        products: const [],
        isInitialLoading: true,
        isLoadingMore: false,
        hasMore: true,
        clearErrorMessage: true,
      ),
    );
  }

  Future<void> executeSearch() => _replaceProducts();

  Future<void> applyFilters(ProductFilters filters) => _replaceProducts(filters: filters);

  Future<void> resetFilterSelections() => applyFilters(noProductFilters);

  Future<void> _replaceProducts({String? query, ProductFilters? filters, bool keepRows = false}) async {
    if (!isSessionActive) return;
    final requestId = ++_productsRequestId;
    if (!keepRows) _page = 1;
    emit(
      _dataState.copyWith(
        searchQuery: query,
        filters: filters,
        products: keepRows ? null : const [],
        isInitialLoading: true,
        isLoadingMore: false,
        hasMore: keepRows ? null : true,
        clearErrorMessage: true,
      ),
    );
    await _fetchProducts(requestId, page: 1, append: false);
  }

  Future<void> loadMoreProducts() async {
    if (!isSessionActive || !_dataState.hasMore || _dataState.isInitialLoading || _dataState.isLoadingMore) return;
    final requestId = ++_productsRequestId;
    emit(_dataState.copyWith(isLoadingMore: true, clearErrorMessage: true));
    await _fetchProducts(requestId, page: _page, append: true);
  }

  Future<void> _fetchProducts(int requestId, {required int page, required bool append}) async {
    bool current() => isSessionActive && requestId == _productsRequestId;
    final criteria = _dataState;
    try {
      final result = await ProductCatalog.products(
        page: page,
        perPage: _pageSize,
        search: criteria.searchQuery,
        filters: criteria.filters,
        categoryId: categoryId,
        previous: append ? criteria.products : const [],
        current: current,
      );
      if (!current()) return;
      _page = result.nextPage ?? page;
      emit(
        _dataState.copyWith(
          products: result.products,
          isInitialLoading: false,
          isLoadingMore: false,
          hasMore: result.nextPage != null,
          clearErrorMessage: true,
        ),
      );
    } catch (_) {
      if (!current()) return;
      emit(
        _dataState.copyWith(
          isInitialLoading: false,
          isLoadingMore: false,
          errorMessage: 'Could not load products. Please try again.',
        ),
      );
    }
  }
}
