import 'package:flutter/foundation.dart';
import 'package:thredo/model/banner_response.dart';
import 'package:thredo/model/category_list_response.dart';
import 'package:thredo/model/color_list_response.dart';
import 'package:thredo/model/company_list_response.dart';
import 'package:thredo/model/materials_list_response.dart';
import 'package:thredo/model/product_filters.dart';
import 'package:thredo/model/product_list_response.dart';

abstract class HomeState {
  const HomeState();
}

class HomeStateData extends HomeState {
  const HomeStateData({
    this.products = const [],
    this.banners = const [],
    this.categories = const [],
    this.companies = const [],
    this.colors = const [],
    this.materials = const [],
    this.filters = noProductFilters,
    this.isInitialLoading = false,
    this.isCategoriesLoading = false,
    this.isLoadingMore = false,
    this.isFiltersLoading = false,
    this.filtersLoaded = false,
    this.filtersLoadError,
    this.hasMore = true,
    this.errorMessage,
    this.searchQuery = '',
  });

  final List<ProductListData> products;
  final List<BannerData> banners;
  final List<CategoryData> categories;
  final List<CompanyListData> companies;
  final List<ColorListData> colors;
  final List<MaterialsData> materials;

  final ProductFilters filters;

  final bool isInitialLoading;
  final bool isCategoriesLoading;
  final bool isLoadingMore;
  final bool isFiltersLoading;
  final bool filtersLoaded;
  final String? filtersLoadError;
  final bool hasMore;
  final String? errorMessage;
  final String searchQuery;

  bool get isSearching => searchQuery.trim().isNotEmpty;

  bool get hasActiveFilters => filters != noProductFilters;
  int get activeFilterCount => filters.count;

  ProductFilterSheetState get filterSheetState => ProductFilterSheetState(
    companies: companies,
    colors: colors,
    materials: materials,
    filters: filters,
    isFiltersLoading: isFiltersLoading,
    filtersLoaded: filtersLoaded,
    filtersLoadError: filtersLoadError,
  );

  HomeStateData copyWith({
    List<ProductListData>? products,
    List<BannerData>? banners,
    List<CategoryData>? categories,
    List<CompanyListData>? companies,
    List<ColorListData>? colors,
    List<MaterialsData>? materials,
    ProductFilters? filters,
    bool? isInitialLoading,
    bool? isCategoriesLoading,
    bool? isLoadingMore,
    bool? isFiltersLoading,
    bool? filtersLoaded,
    String? filtersLoadError,
    bool clearFiltersLoadError = false,
    bool? hasMore,
    String? errorMessage,
    String? searchQuery,
    bool clearErrorMessage = false,
  }) {
    return HomeStateData(
      products: products ?? this.products,
      banners: banners ?? this.banners,
      categories: categories ?? this.categories,
      companies: companies ?? this.companies,
      colors: colors ?? this.colors,
      materials: materials ?? this.materials,
      filters: filters ?? this.filters,
      isInitialLoading: isInitialLoading ?? this.isInitialLoading,
      isCategoriesLoading: isCategoriesLoading ?? this.isCategoriesLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isFiltersLoading: isFiltersLoading ?? this.isFiltersLoading,
      filtersLoaded: filtersLoaded ?? this.filtersLoaded,
      filtersLoadError: clearFiltersLoadError ? null : (filtersLoadError ?? this.filtersLoadError),
      hasMore: hasMore ?? this.hasMore,
      errorMessage: clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is HomeStateData &&
        listEquals(other.products, products) &&
        listEquals(other.banners, banners) &&
        listEquals(other.categories, categories) &&
        listEquals(other.companies, companies) &&
        listEquals(other.colors, colors) &&
        listEquals(other.materials, materials) &&
        other.filters == filters &&
        other.isInitialLoading == isInitialLoading &&
        other.isCategoriesLoading == isCategoriesLoading &&
        other.isLoadingMore == isLoadingMore &&
        other.isFiltersLoading == isFiltersLoading &&
        other.filtersLoaded == filtersLoaded &&
        other.filtersLoadError == filtersLoadError &&
        other.hasMore == hasMore &&
        other.errorMessage == errorMessage &&
        other.searchQuery == searchQuery;
  }

  @override
  int get hashCode => Object.hash(
    Object.hashAll(products),
    Object.hashAll(banners),
    Object.hashAll(categories),
    Object.hashAll(companies),
    Object.hashAll(colors),
    Object.hashAll(materials),
    filters,
    isInitialLoading,
    isCategoriesLoading,
    isLoadingMore,
    isFiltersLoading,
    filtersLoaded,
    filtersLoadError,
    hasMore,
    errorMessage,
    searchQuery,
  );
}

class HomeInitialState extends HomeStateData {
  const HomeInitialState();
}
