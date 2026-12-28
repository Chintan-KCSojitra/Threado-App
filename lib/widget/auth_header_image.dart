import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:thredo/model/header_image_response.dart';
import 'package:thredo/res/color.dart';
import 'package:thredo/res/image.dart';
import 'package:thredo/widget/app_cached_image.dart';

/// Shared artwork for the phone and OTP screens. Neither an unknown asset
/// name nor a failed network load may break authentication.
class AuthHeaderImage extends StatelessWidget {
  const AuthHeaderImage({super.key, required this.source, required this.height});

  final String source;
  final double height;

  @override
  Widget build(BuildContext context) {
    final value = headerSource(source);
    final local = headerAssets.contains(value);
    final fallback = Image.asset(
      local && value != null ? value : PNGImages.imgThread1,
      fit: BoxFit.cover,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => const ColoredBox(color: colorE6E6E6),
    );
    return Container(
      width: 120.w,
      height: height,
      margin: EdgeInsets.only(right: 12.w),
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(16.r), color: colorF2F2F2),
      clipBehavior: Clip.antiAlias,
      child: value == null || local
          ? fallback
          : AppCachedImage(
              imageUrl: value,
              publicHeader: true,
              useMemCache: true,
              memCacheWidth: 360,
              fit: BoxFit.cover,
              width: 120.w,
              height: height,
              placeholderColor: colorF2F2F2,
              errorWidget: fallback,
            ),
    );
  }
}
