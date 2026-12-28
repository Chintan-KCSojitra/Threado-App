import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../res/image.dart';
import '../utils/app_cache_manager.dart';
import '../utils/media_resize_url.dart';

class ProfileImageWidget extends StatelessWidget {
  const ProfileImageWidget({
    super.key,
    required this.width,
    required this.height,
    this.userProfileImage,
    this.isBlur = false,
    this.showPadding = true,
    this.isCircle = true,
    this.borderRadius = 0,
    this.fit,
    this.errorWidget,
    this.padding,
  });

  final double height, width, borderRadius;
  final String? userProfileImage;
  final bool isBlur, showPadding, isCircle;
  final BoxFit? fit;
  final Widget? errorWidget;
  final EdgeInsetsGeometry? padding;

  Widget _placeholder() {
    final image = Image.asset(
      PNGImages.imgUserPlaceHolder,
      width: width,
      height: height,
      fit: fit ?? BoxFit.cover,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => SizedBox(width: width, height: height, child: const Icon(Icons.person_outline)),
    );
    return isCircle ? ClipOval(child: image) : ClipRRect(borderRadius: BorderRadius.circular(borderRadius), child: image);
  }

  @override
  Widget build(final BuildContext context) {
    final source = userProfileImage?.trim() ?? '';
    if (source == PNGImages.imgUserPlaceHolder) return _placeholder();
    if (source.isEmpty) return errorWidget ?? _placeholder();
    final cache = AppCacheManager.instance;
    if (!cache.isActive) return errorWidget ?? _placeholder();
    final loadUrl = MediaResizeUrl.resolve(source, AppImageVariant.thumb);
    return CachedNetworkImage(
      key: ValueKey(cache.keyFor(loadUrl)),
      cacheKey: cache.keyFor(loadUrl),
      memCacheWidth: 300,
      memCacheHeight: 300,
      imageUrl: loadUrl,
      cacheManager: cache,
      imageBuilder: (final context, final imageProvider) => Material(
        shadowColor: Colors.black.withValues(alpha: 0.4),
        color: Colors.white,
        borderRadius: isCircle ? null : BorderRadius.circular(borderRadius),
        type: isCircle ? MaterialType.circle : MaterialType.button,
        child: Container(
          padding: showPadding ? padding ?? const EdgeInsets.all(10) : null,
          child: Container(
            height: height,
            width: width,
            decoration: BoxDecoration(
              shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
              borderRadius: isCircle ? null : BorderRadius.circular(borderRadius),
              image: DecorationImage(image: imageProvider, fit: fit ?? BoxFit.fill),
            ),
          ),
        ),
      ),
      placeholder: (_, _) => _placeholder(),
      errorWidget: (_, _, _) => errorWidget ?? _placeholder(),
    );
  }
}
