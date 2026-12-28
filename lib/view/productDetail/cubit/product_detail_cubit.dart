import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:thredo/api/dio_helper.dart';
import 'package:thredo/app_config.dart';
import 'package:thredo/base/session_bound_cubit.dart';
import 'package:thredo/model/company_list_response.dart';
import 'package:thredo/model/product_list_response.dart' hide Colors;
import 'package:thredo/utils/helper.dart';
import 'package:thredo/view/productDetail/cubit/product_detail_state.dart';
import 'package:thredo/view/wishlist/cubit/wish_list_cubit.dart';

class ProductDetailCubit extends Cubit<ProductDetailState> with SessionBoundCubit<ProductDetailState> {
  ProductDetailCubit(ProductListData product) : super(ProductDetailStateData(product: product)) {
    _initialize(product);
  }

  ProductDetailStateData get dataState => state as ProductDetailStateData;

  void _safeEmit(ProductDetailState newState) {
    if (isSessionActive) emit(newState);
  }

  void _initialize(ProductListData product) {
    _safeEmit(dataState.copyWith(mediaList: _buildMediaList(product)));
  }

  List<ProductMediaItem> _buildMediaList(ProductListData product) {
    final imageItems = <ProductMediaItem>[];
    final videoItems = <ProductMediaItem>[];

    final mediaListSource = product.sortedMedia.isNotEmpty ? product.sortedMedia : (product.media ?? <Media>[]);

    for (final media in mediaListSource) {
      final url = (media.url ?? '').trim();
      if (url.isEmpty) continue;
      final item = ProductMediaItem(
        url: url,
        thumbnailUrl: media.thumbnailUrlString,
        type: _isVideoMedia(media) ? ProductMediaType.video : ProductMediaType.image,
      );
      if (item.type == ProductMediaType.image) {
        imageItems.add(item);
      } else {
        videoItems.add(item);
      }
    }
    return [...imageItems, ...videoItems];
  }

  bool _isVideoMedia(Media media) {
    final mediaType = (media.mediaType ?? '').toLowerCase();
    final url = (media.url ?? '').toLowerCase();
    return mediaType.contains('video') ||
        url.endsWith('.mp4') ||
        url.endsWith('.mov') ||
        url.endsWith('.webm') ||
        url.endsWith('.m3u8');
  }

  void onPageChanged(int index) {
    _safeEmit(dataState.copyWith(currentPage: index, currentIndex: index, videoHasError: false, videoLoading: false));
  }

  void setVideoLoading(bool value) {
    _safeEmit(dataState.copyWith(videoLoading: value));
  }

  void setVideoError(bool value) {
    _safeEmit(dataState.copyWith(videoHasError: value));
  }

  final wishlist = WishListCubit.forSession;

  Future<void> screenCaptureEvent(String productId) async {
    if (!isSessionActive) return;
    final requestParam = {
      'event_type': 'product_screen_shot',
      'product_id': productId,
      'platform': Platform.isIOS ? 'ios' : 'android',
    };
    try {
      await DioHelper.postData(url: ApiConfig.logEventEP, data: requestParam, isHeader: true);
    } catch (_) {
      // Ignore analytics errors
    }
  }

  Future<void> logProductEvent(String eventType, String productId) async {
    if (!isSessionActive) return;
    final requestParam = {
      'event_type': eventType,
      'product_id': productId,
      'platform': Platform.isIOS ? 'ios' : 'android',
    };
    try {
      await DioHelper.postData(url: ApiConfig.logEventEP, data: requestParam, isHeader: true);
    } catch (_) {
      // Ignore analytics errors
    }
  }

  Future<void> whatsappClickEvent(String productId) async {
    if (!isSessionActive) return;
    await logProductEvent('whatsapp_button_click', productId);
  }

  Future<CompanyListData?> fetchCompanyDetails() async {
    if (!isSessionActive) return null;
    final companyId = dataState.product.companyId;
    if (companyId == null || companyId.trim().isEmpty) {
      showMessage(message: 'Company ID is not available');
      return null;
    }

    _safeEmit(dataState.copyWith(isCompanyLoading: true));
    try {
      final result = await DioHelper.getData(
        url: '${ApiConfig.companyDetailEP}/$companyId',
        isHeader: true,
        enableCache: false,
        forceRefresh: true,
      );

      if (!isSessionActive) return null;
      if (result.statusCode == 200 && result.data is Map && result.data['data'] is Map) {
        return CompanyListData.fromJson(result.data['data']);
      } else {
        throw Exception('Failed to fetch company details');
      }
    } catch (e) {
      if (isSessionActive) showMessage(message: getErrorMessage(e) ?? 'Failed to fetch company details');
      return null;
    } finally {
      _safeEmit(dataState.copyWith(isCompanyLoading: false));
    }
  }
}
