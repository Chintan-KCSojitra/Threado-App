import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:thredo/res/color.dart';
import 'package:thredo/utils/app_cache_manager.dart';
import 'package:thredo/utils/media_resize_url.dart';
import 'package:thredo/view/productDetail/widgets/product_detail_image_placeholder.dart';

enum ProductDetailImageMode {
  /// 1200px preview first, then crossfade to original.
  detail,

  /// Original only — AR Match centre-crop at 2.8× needs full resolution.
  arMatch,
}

/// Progressive, blink-free loader for product detail and AR Match images.
class ProductDetailImageLoader extends StatefulWidget {
  const ProductDetailImageLoader({
    super.key,
    required this.imageUrl,
    this.thumbnailUrl,
    this.mode = ProductDetailImageMode.detail,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.filterQuality = FilterQuality.high,
    this.onImageReady,
  });

  final String imageUrl;
  final String? thumbnailUrl;
  final ProductDetailImageMode mode;
  final BoxFit fit;
  final Alignment alignment;
  final FilterQuality filterQuality;
  final VoidCallback? onImageReady;

  static Future<void> warmCache(String? imageUrl, [String? thumbnailUrl]) async {
    final original = imageUrl?.trim() ?? '';
    if (original.isEmpty) return;

    final cache = AppCacheManager.instance;
    final thumb = (thumbnailUrl?.trim().isNotEmpty == true)
        ? thumbnailUrl!.trim()
        : MediaResizeUrl.resolve(original, AppImageVariant.large);

    for (final url in {if (thumb.isNotEmpty) thumb, original}) {
      if (!cache.isActive) return;
      try {
        await cache.getSingleFile(url, key: cache.keyFor(url)).timeout(const Duration(seconds: 45));
      } catch (error) {
        if (cache.isActive) AppCacheManager.reportFailure('prefetch', error);
      }
    }
  }

  static Future<void> precacheInContext(BuildContext context, String? imageUrl, [String? thumbnailUrl]) async {
    final original = imageUrl?.trim() ?? '';
    if (original.isEmpty || !context.mounted) return;

    final cache = AppCacheManager.instance;
    final thumb = (thumbnailUrl?.trim().isNotEmpty == true)
        ? thumbnailUrl!.trim()
        : MediaResizeUrl.resolve(original, AppImageVariant.large);

    for (final url in {if (thumb.isNotEmpty) thumb, original}) {
      if (!context.mounted || !cache.isActive) return;
      try {
        await precacheImage(
          CachedNetworkImageProvider(url, cacheManager: cache, cacheKey: cache.keyFor(url)),
          context,
          onError: (error, _) {
            if (cache.isActive) AppCacheManager.reportFailure('decode', error);
          },
        );
      } catch (error) {
        if (cache.isActive) AppCacheManager.reportFailure('precache', error);
      }
    }
  }

  @override
  State<ProductDetailImageLoader> createState() => _ProductDetailImageLoaderState();
}

class _ProductDetailImageLoaderState extends State<ProductDetailImageLoader> {
  final _cache = AppCacheManager.instance;
  int _revision = 0;
  bool _failed = false;
  bool _previewVisible = false;
  bool _originalVisible = false;

  @override
  void initState() {
    super.initState();
    unawaited(ProductDetailImageLoader.warmCache(widget.imageUrl, widget.thumbnailUrl));
  }

  @override
  void didUpdateWidget(ProductDetailImageLoader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl || oldWidget.thumbnailUrl != widget.thumbnailUrl) {
      _revision++;
      _failed = false;
      _previewVisible = false;
      _originalVisible = false;
      unawaited(ProductDetailImageLoader.warmCache(widget.imageUrl, widget.thumbnailUrl));
    }
  }

  void _onPreviewReady() {
    if (_previewVisible || !mounted) return;
    setState(() => _previewVisible = true);
  }

  void _onOriginalReady() {
    if (_originalVisible || !mounted) return;
    setState(() => _originalVisible = true);
    widget.onImageReady?.call();
  }

  @override
  Widget build(BuildContext context) {
    final original = widget.imageUrl.trim();
    if (original.isEmpty || !_cache.isActive) return _buildError();

    final showPlaceholder = !_previewVisible && !_originalVisible;

    if (widget.mode == ProductDetailImageMode.arMatch) {
      return Stack(
        fit: StackFit.expand,
        children: [
          if (showPlaceholder) const ColoredBox(color: Color(0x42000000)),
          _buildNetworkLayer(
            url: original,
            memCacheWidth: 1440,
            memCacheHeight: null,
            opacity: 1,
            isReady: _originalVisible,
            onReady: _onOriginalReady,
            filterQuality: widget.filterQuality,
          ),
        ],
      );
    }

    final preview = (widget.thumbnailUrl?.trim().isNotEmpty == true)
        ? widget.thumbnailUrl!.trim()
        : MediaResizeUrl.resolve(original, AppImageVariant.large);
    final usePreview = preview.isNotEmpty && preview != original;

    return Stack(
      fit: StackFit.expand,
      children: [
        if (showPlaceholder) _failed ? _buildError() : const ProductDetailImagePlaceholder(),
        if (usePreview)
          _buildNetworkLayer(
            url: preview,
            memCacheWidth: AppImageVariant.large.width,
            memCacheHeight: null,
            opacity: _originalVisible ? 0 : 1,
            isReady: _previewVisible,
            onReady: _onPreviewReady,
            filterQuality: FilterQuality.medium,
          ),
        _buildNetworkLayer(
          url: original,
          memCacheWidth: 1440,
          memCacheHeight: null,
          opacity: _originalVisible ? 1 : 0,
          isReady: _originalVisible,
          onReady: _onOriginalReady,
          filterQuality: widget.filterQuality,
        ),
      ],
    );
  }

  Widget _buildNetworkLayer({
    required String url,
    required int? memCacheWidth,
    required int? memCacheHeight,
    required double opacity,
    required bool isReady,
    required VoidCallback onReady,
    required FilterQuality filterQuality,
  }) {
    final revision = _revision;
    return AnimatedOpacity(
      opacity: opacity,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOut,
      child: CachedNetworkImage(
        key: ValueKey(_cache.keyFor(url)),
        imageUrl: url,
        cacheKey: _cache.keyFor(url),
        cacheManager: _cache,
        fit: widget.fit,
        alignment: widget.alignment,
        width: double.infinity,
        height: double.infinity,
        memCacheWidth: memCacheWidth,
        memCacheHeight: memCacheHeight,
        fadeInDuration: Duration.zero,
        fadeOutDuration: Duration.zero,
        placeholder: (_, _) => const SizedBox.shrink(),
        errorWidget: (_, _, _) {
          if (!_failed && url == widget.imageUrl.trim()) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && _cache.isActive && revision == _revision && !_failed) {
                setState(() => _failed = true);
              }
            });
          }
          return widget.mode == ProductDetailImageMode.arMatch ? _buildError() : const SizedBox.shrink();
        },
        imageBuilder: (context, imageProvider) {
          if (!isReady) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && _cache.isActive && revision == _revision) onReady();
            });
          }
          return Image(
            image: imageProvider,
            fit: widget.fit,
            alignment: widget.alignment,
            width: double.infinity,
            height: double.infinity,
            filterQuality: filterQuality,
            gaplessPlayback: true,
            errorBuilder: (context, error, stackTrace) => _buildError(),
          );
        },
      ),
    );
  }

  Widget _buildError() {
    return ColoredBox(
      color: colorE6E6E6,
      child: Center(
        child: Icon(Icons.broken_image_outlined, color: colorD9D9D9, size: 32.sp),
      ),
    );
  }
}
