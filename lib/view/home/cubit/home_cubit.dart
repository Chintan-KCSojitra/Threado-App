import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:thredo/api/dio_helper.dart';
import 'package:thredo/app_config.dart';
import 'package:thredo/base/session_bound_cubit.dart';
import 'package:thredo/model/banner_response.dart';
import 'package:thredo/model/category_list_response.dart';
import 'package:thredo/model/product_filters.dart';
import 'package:thredo/services/product_catalog.dart';
import 'package:thredo/view/home/cubit/home_state.dart';
import 'package:thredo/view/wishlist/cubit/wish_list_cubit.dart';

class HomeCubit extends Cubit<HomeState> with SessionBoundCubit<HomeState> {
  HomeCubit() : super(const HomeInitialState());

  final wishlist = WishListCubit.forSession;

  static const int _pageSize = 30;

  int _page = 1;
  int _productsRequestId = 0;
  int _filtersRequestId = 0;
  int _homeRequestId = 0;
  int _discoveryPages = 1;

  HomeStateData get _dataState => state is HomeStateData ? (state as HomeStateData) : const HomeStateData();

  Future<void> loadInitialProducts() async {
    if (!isSessionActive || _dataState.products.isNotEmpty || _dataState.isInitialLoading) return;
    await _loadHome(refresh: false);
  }

  Future<void> refreshProducts() => _loadHome(refresh: true);

  Future<void> _loadHome({required bool refresh}) async {
    if (!isSessionActive) return;
    final requestId = ++_homeRequestId;
    emit(_dataState.copyWith(isCategoriesLoading: true));
    await Future.wait([
      if (!_dataState.isSearching) _fetchBanners(requestId, forceRefresh: refresh),
      _fetchCategories(requestId, forceRefresh: refresh),
      _replaceProducts(keepRows: refresh),
      refresh ? wishlist.getWishList() : wishlist.ensureLoaded(),
      fetchFilters(force: refresh),
    ]);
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

  Future<void> searchProducts(String query) => _replaceProducts(query: query.trim());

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
    final discover = keepRows && !_dataState.isSearching && !_dataState.hasActiveFilters;
    final page = discover && _discoveryPages > 1 ? Random().nextInt(_discoveryPages) + 1 : 1;
    await _fetchProducts(requestId, page: page, append: false);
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
        previous: append ? criteria.products : const [],
        current: current,
      );
      if (!current()) return;
      // Variety belongs only to the unfiltered discovery preview.
      if (!append && !criteria.isSearching && !criteria.hasActiveFilters) {
        final count = result.totalPages;
        _discoveryPages = count != null && count > 0 && count <= 0xFFFFFFFF ? count : 1;
        result.products.shuffle();
      }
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

  Future<void> _fetchBanners(int requestId, {bool forceRefresh = false}) async {
    try {
      final result = await DioHelper.getData(url: ApiConfig.bannerEP, isHeader: true, forceRefresh: forceRefresh);
      if (!isSessionActive || requestId != _homeRequestId) return;
      if (result.statusCode == 200) {
        final response = BannerResponse.fromJson(result.data);
        emit(_dataState.copyWith(banners: response.data ?? const <BannerData>[]));
      }
    } catch (_) {
      // Keep current banners on failure
    }
  }

  Future<void> _fetchCategories(int requestId, {bool forceRefresh = false}) async {
    try {
      int page = 1;
      const int perPage = 100;
      final List<CategoryData> allCategories = [];
      bool hasNext = true;

      while (hasNext) {
        final result = await DioHelper.getData(
          url: ApiConfig.categoryListEP,
          query: {'page': page, 'per_page': perPage},
          isHeader: true,
          forceRefresh: forceRefresh,
        );
        if (!isSessionActive || requestId != _homeRequestId) return;
        if (result.statusCode == 200) {
          final response = CategoryListResponse.fromJson(result.data);
          final incoming = response.data ?? const <CategoryData>[];
          allCategories.addAll(incoming);
          hasNext = (response.pagination?.hasNext ?? false) && incoming.isNotEmpty;
          page++;
        } else {
          break;
        }
      }

      if (!isSessionActive || requestId != _homeRequestId) return;
      emit(_dataState.copyWith(categories: allCategories, isCategoriesLoading: false));
    } catch (_) {
      if (isSessionActive && requestId == _homeRequestId) {
        emit(_dataState.copyWith(isCategoriesLoading: false));
      }
    }
  }
}
