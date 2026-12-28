import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:thredo/base/base_stateful_widget_state.dart';
import 'package:thredo/model/product_list_response.dart' hide Colors;
import 'package:thredo/res/color.dart';
import 'package:thredo/res/image.dart';
import 'package:thredo/res/style.dart';
import 'package:thredo/utils/navigation_utils.dart';
import 'package:thredo/view/category/cubit/sub_category_cubit.dart';
import 'package:thredo/view/category/cubit/sub_category_state.dart';
import 'package:thredo/view/productDetail/product_reel_screen.dart';
import 'package:thredo/widget/app_cached_image.dart';
import 'package:thredo/widget/app_loader.dart';
import 'package:thredo/widget/common_appbar.dart';
import 'package:thredo/widget/common_widgets.dart';
import 'package:thredo/widget/edit_text_widget.dart';
import 'package:thredo/widget/product_filter_bottom_sheet.dart';
import 'package:thredo/widget/text_widget.dart';

class SubCategoryScreen extends StatelessWidget {
  final String categoryId;
  final String categoryName;

  const SubCategoryScreen({super.key, required this.categoryId, required this.categoryName});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => SubCategoryCubit(categoryId)..init(),
      child: _SubCategoryView(categoryName: categoryName),
    );
  }
}

class _SubCategoryView extends StatefulWidget {
  final String categoryName;
  const _SubCategoryView({required this.categoryName});

  @override
  State<_SubCategoryView> createState() => _SubCategoryScreenState();
}

class _SubCategoryScreenState extends BaseStatefulWidgetState<_SubCategoryView> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onSearchChanged(String value) {
    context.read<SubCategoryCubit>().setSearchQuery(value);
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted && _searchController.text == value) _submitSearch();
    });
  }

  void _submitSearch() {
    _searchDebounce?.cancel();
    context.read<SubCategoryCubit>().executeSearch();
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  Future<void> _openFilterSheet() async {
    if (ModalRoute.of(context)?.isCurrent != true) return;
    final cubit = context.read<SubCategoryCubit>();
    final applied = await showProductFilterBottomSheet(
      context,
      (_) => BlocBuilder<SubCategoryCubit, SubCategoryState>(
        bloc: cubit,
        builder: (_, state) {
          if (state is! SubCategoryStateData) return const SizedBox.shrink();
          return ProductFilterBottomSheet(
            filterState: state.filterSheetState,
            onRetry: () => cubit.fetchFilters(force: true),
          );
        },
      ),
    );
    if (!mounted || !cubit.isSessionActive || applied == null) return;
    _searchDebounce?.cancel();
    final loading = cubit.applyFilters(applied);
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    await loading;
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final maxExtent = _scrollController.position.maxScrollExtent;
    final currentExtent = _scrollController.offset;
    if (currentExtent >= (maxExtent - 320)) {
      context.read<SubCategoryCubit>().loadMoreProducts();
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  @override
  PreferredSizeWidget? buildAppBar(BuildContext context) {
    return CommonAppBar(title: widget.categoryName, leadingIc: SVGImages.icArrowBack);
  }

  @override
  Widget buildBody(BuildContext context) {
    final gridDelegate = SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: 2,
      mainAxisSpacing: 14,
      crossAxisSpacing: 14,
      mainAxisExtent: 260.h,
    );

    return Container(
      width: screenSize.width,
      height: screenSize.height,
      color: backgroundColor,
      padding: EdgeInsets.symmetric(horizontal: 20.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          heightBox(20.h),
          BlocBuilder<SubCategoryCubit, SubCategoryState>(
            buildWhen: (prev, next) {
              if (prev is! SubCategoryStateData || next is! SubCategoryStateData) {
                return true;
              }
              return prev.activeFilterCount != next.activeFilterCount;
            },
            builder: (context, state) {
              final filterCount = state is SubCategoryStateData ? state.activeFilterCount : 0;
              return ValueListenableBuilder<TextEditingValue>(
                valueListenable: _searchController,
                builder: (context, value, _) {
                  return TextEditingWidget(
                    controller: _searchController,
                    hint: 'Search Product',
                    textInputAction: TextInputAction.search,
                    onChanged: _onSearchChanged,
                    onFieldSubmitted: (_) => _submitSearch(),
                    suffixIconWidget: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          onTap: _openFilterSheet,
                          child: Badge(
                            isLabelVisible: filterCount > 0,
                            label: Text('$filterCount'),
                            backgroundColor: colorCEAB8D,
                            textColor: color010103,
                            child: SvgPicture.asset(SVGImages.icFilter),
                          ),
                        ),
                        widthBox(16.w),
                        if (value.text.isNotEmpty)
                          GestureDetector(
                            onTap: () {
                              _searchController.clear();
                              context.read<SubCategoryCubit>().setSearchQuery('');
                              _submitSearch();
                            },
                            child: Icon(Icons.close_rounded, size: 20.sp, color: color79747E),
                          ),
                        widthBox(8.w),
                        GestureDetector(onTap: _submitSearch, child: SvgPicture.asset(SVGImages.icSearch)),
                        widthBox(16.w),
                      ],
                    ),
                  );
                },
              );
            },
          ),

          heightBox(20.h),
          Expanded(
            child: RefreshIndicator(
              color: colorPrimary,
              onRefresh: () {
                _searchDebounce?.cancel();
                return context.read<SubCategoryCubit>().refreshProducts();
              },
              child: CustomScrollView(
                controller: _scrollController,
                physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                slivers: [
                  BlocBuilder<SubCategoryCubit, SubCategoryState>(
                    builder: (context, state) {
                      if (state is! SubCategoryStateData) {
                        return const SliverToBoxAdapter(child: SizedBox.shrink());
                      }
                      final categoryState = state;
                      final products = categoryState.products;

                      if (categoryState.isInitialLoading && products.isEmpty) {
                        return SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.only(top: 40.h),
                            child: AppLoader.centered(accentColor: colorCEAB8D),
                          ),
                        );
                      }

                      if (products.isEmpty) {
                        final emptyText =
                            categoryState.errorMessage ??
                            (categoryState.isSearching || categoryState.hasActiveFilters
                                ? 'No products match your search or filters'
                                : 'No products found');
                        return SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.only(top: 40.h),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    categoryState.isSearching || categoryState.hasActiveFilters
                                        ? Icons.search_off_rounded
                                        : Icons.inventory_2_outlined,
                                    size: 48.sp,
                                    color: colorD9D9D9,
                                  ),
                                  heightBox(12.h),
                                  Padding(
                                    padding: EdgeInsets.symmetric(horizontal: 24.w),
                                    child: TextWidget(
                                      text: emptyText,
                                      textAlign: TextAlign.center,
                                      textStyle: BaseTextStyle.text500.copyWith(fontSize: 14.sp, color: color79747E),
                                    ),
                                  ),
                                  if (categoryState.errorMessage != null)
                                    TextButton(onPressed: _submitSearch, child: const Text('Retry')),
                                  if (categoryState.hasActiveFilters) ...[
                                    heightBox(16.h),
                                    GestureDetector(
                                      onTap: () => context.read<SubCategoryCubit>().resetFilterSelections(),
                                      child: Container(
                                        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
                                        decoration: BoxDecoration(
                                          color: colorE7E3DA,
                                          borderRadius: BorderRadius.circular(20.r),
                                        ),
                                        child: TextWidget(
                                          text: 'Clear filters',
                                          textStyle: BaseTextStyle.text600.copyWith(
                                            fontSize: 13.sp,
                                            color: color010103,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        );
                      }

                      return SliverMainAxisGroup(
                        slivers: [
                          SliverGrid(
                            gridDelegate: gridDelegate,
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                final product = products[index];
                                return _buildCategoryItem(product, index, products);
                              },
                              childCount: products.length,
                              addAutomaticKeepAlives: true,
                              addRepaintBoundaries: true,
                            ),
                          ),
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 14.h),
                              child: Center(
                                child: categoryState.isLoadingMore
                                    ? const AppLoader.small(accentColor: colorCEAB8D)
                                    : categoryState.hasMore
                                    ? TextButton(
                                        onPressed: context.read<SubCategoryCubit>().loadMoreProducts,
                                        child: Text(categoryState.errorMessage == null ? 'Load more' : 'Retry'),
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryItem(ProductListData product, int index, List<ProductListData> products) {
    final String firstMediaUrl = product.displayThumbnailUrl;
    return GestureDetector(
      onTap: () {
        navigate(
          enterPage: ProductReelScreen(productList: products, initialIndex: index),
        );
      },
      child: Container(
        decoration: BoxDecoration(color: colorF7F7F7, borderRadius: BorderRadius.circular(16.r)),
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(13.r),
              child: firstMediaUrl.isEmpty
                  ? Container(width: 165.w, height: 160.h, color: colorE6E6E6)
                  : AppCachedImage(
                      useMemCache: true,
                      memCacheWidth: 480,
                      imageUrl: firstMediaUrl,
                      fit: BoxFit.cover,
                      width: 165.w,
                      height: 160.h,
                    ),
            ),
            heightBox(12.h),
            TextWidget(
              maxLines: 1,
              textOverflow: TextOverflow.ellipsis,
              text: product.company?.name,
              textStyle: BaseTextStyle.text400.copyWith(fontSize: 14.sp, color: color79747E),
            ),
            heightBox(6.h),
            Flexible(
              child: TextWidget(
                maxLines: 2,
                textOverflow: TextOverflow.ellipsis,
                text: product.name,
                textStyle: BaseTextStyle.text600.copyWith(fontSize: 14.sp, color: color09064A),
              ),
            ),
            heightBox(3.h),
          ],
        ),
      ),
    );
  }
}
