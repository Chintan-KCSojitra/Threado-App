import 'package:thredo/model/color_list_response.dart';
import 'package:thredo/model/company_list_response.dart';
import 'package:thredo/model/materials_list_response.dart';
import 'package:thredo/model/product_filters.dart';
import 'package:thredo/model/product_list_response.dart';

abstract class SubCategoryState {
  const SubCategoryState();
}

class SubCategoryStateData extends SubCategoryState {
  const SubCategoryStateData({
    this.products = const [],
    this.companies = const [],
    this.colors = const [],
    this.materials = const [],
    this.filters = noProductFilters,
    this.searchQuery = '',
    this.isInitialLoading = false,
    this.isLoadingMore = false,
    this.isFiltersLoading = false,
    this.filtersLoaded = false,
    this.filtersLoadError,
    this.hasMore = true,
    this.errorMessage,
  });

  final List<ProductListData> products;
  final List<CompanyListData> companies;
  final List<ColorListData> colors;
  final List<MaterialsData> materials;

  final ProductFilters filters;
  final String searchQuery;

  final bool isInitialLoading;
  final bool isLoadingMore;
  final bool isFiltersLoading;
  final bool filtersLoaded;
  final String? filtersLoadError;
  final bool hasMore;
  final String? errorMessage;

  bool get hasActiveFilters => filters != noProductFilters;
  int get activeFilterCount => filters.count;
  bool get isSearching => searchQuery.isNotEmpty;

  ProductFilterSheetState get filterSheetState => ProductFilterSheetState(
    companies: companies,
    colors: colors,
    materials: materials,
    filters: filters,
    isFiltersLoading: isFiltersLoading,
    filtersLoaded: filtersLoaded,
    filtersLoadError: filtersLoadError,
  );

  SubCategoryStateData copyWith({
    List<ProductListData>? products,
    List<CompanyListData>? companies,
    List<ColorListData>? colors,
    List<MaterialsData>? materials,
    ProductFilters? filters,
    String? searchQuery,
    bool? isInitialLoading,
    bool? isLoadingMore,
    bool? isFiltersLoading,
    bool? filtersLoaded,
    String? filtersLoadError,
    bool clearFiltersLoadError = false,
    bool? hasMore,
    String? errorMessage,
    bool clearErrorMessage = false,
    bool clearSearchQuery = false,
  }) {
    return SubCategoryStateData(
      products: products ?? this.products,
      companies: companies ?? this.companies,
      colors: colors ?? this.colors,
      materials: materials ?? this.materials,
      filters: filters ?? this.filters,
      searchQuery: clearSearchQuery ? '' : (searchQuery ?? this.searchQuery),
      isInitialLoading: isInitialLoading ?? this.isInitialLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isFiltersLoading: isFiltersLoading ?? this.isFiltersLoading,
      filtersLoaded: filtersLoaded ?? this.filtersLoaded,
      filtersLoadError: clearFiltersLoadError ? null : (filtersLoadError ?? this.filtersLoadError),
      hasMore: hasMore ?? this.hasMore,
      errorMessage: clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class SubCategoryInitialState extends SubCategoryStateData {
  const SubCategoryInitialState();
}
