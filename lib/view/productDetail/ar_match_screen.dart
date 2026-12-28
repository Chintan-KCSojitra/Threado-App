import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:thredo/model/company_list_response.dart';
import 'package:thredo/res/color.dart';
import 'package:thredo/utils/web_uri.dart';
import 'package:thredo/res/style.dart';
import 'package:thredo/view/productDetail/widgets/product_detail_image_loader.dart';
import 'package:thredo/widget/app_cached_image.dart';
import 'package:thredo/widget/app_loader.dart';
import 'package:thredo/widget/common_widgets.dart';
import 'package:thredo/widget/text_widget.dart';

class ARMatchScreen extends StatefulWidget {
  final String productImageUrl;

  /// Selected shade card from company profile picker — shown beside camera.
  final ShadeCards? selectedShadeCard;

  const ARMatchScreen({super.key, required this.productImageUrl, this.selectedShadeCard});

  @override
  State<ARMatchScreen> createState() => _ARMatchScreenState();
}

class _ARMatchScreenState extends State<ARMatchScreen> with WidgetsBindingObserver {
  // ── Camera & Media ────────────────────────────────────────────────────────
  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  bool _isCameraInitialized = false;
  bool _permissionDenied = false;
  bool _isTorchOn = false;
  String? _cameraError;
  int _cameraEpoch = 0;

  double _minZoomLevel = 1.0;
  double _maxZoomLevel = 1.0;
  double _currentZoomLevel = 1.0;
  double _baseZoomLevel = 1.0;

  final ImagePicker _picker = ImagePicker();
  String? _pickedImagePath;

  bool get _isCompanyMode => widget.selectedShadeCard != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ProductDetailImageLoader.warmCache(widget.productImageUrl);
    _checkPermission();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      _disposeCamera();
    } else if (state == AppLifecycleState.resumed) {
      if (!_permissionDenied && _pickedImagePath == null && _controller == null) {
        _initCamera();
      }
    }
  }

  Future<void> _disposeCamera() async {
    _cameraEpoch++;
    final controller = _controller;
    _controller = null;
    if (mounted) {
      setState(() {
        _isCameraInitialized = false;
        _isTorchOn = false;
      });
    } else {
      _isCameraInitialized = false;
      _isTorchOn = false;
    }
    try {
      await controller?.dispose();
    } catch (e) {
      debugPrint('Camera dispose error: ${e.runtimeType}');
    }
  }

  // ── Camera setup ──────────────────────────────────────────────────────────

  Future<void> _checkPermission() async {
    try {
      final status = await Permission.camera.request();
      if (!mounted) return;
      if (status.isGranted) {
        await _initCamera();
      } else {
        setState(() => _permissionDenied = true);
      }
    } catch (e) {
      debugPrint('Permission error: ${e.runtimeType}');
      if (mounted) setState(() => _cameraError = 'Unable to access camera');
    }
  }

  Future<void> _initCamera() async {
    final epoch = ++_cameraEpoch;
    if (mounted) {
      setState(() => _cameraError = null);
    }

    CameraController? controller;
    try {
      _cameras = await availableCameras();
      if (!mounted || epoch != _cameraEpoch) return;
      if (_cameras.isEmpty) {
        setState(() => _cameraError = 'No camera available on this device');
        return;
      }

      final back = _cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => _cameras.first,
      );
      controller = CameraController(
        back,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await controller.initialize();
      if (!mounted || epoch != _cameraEpoch) {
        await controller.dispose();
        return;
      }

      final minZoom = await controller.getMinZoomLevel();
      if (!mounted || epoch != _cameraEpoch) {
        await controller.dispose();
        return;
      }
      final maxZoom = await controller.getMaxZoomLevel();
      if (!mounted || epoch != _cameraEpoch) {
        await controller.dispose();
        return;
      }

      await _controller?.dispose();
      _controller = controller;
      _minZoomLevel = minZoom;
      _maxZoomLevel = maxZoom;
      _currentZoomLevel = 1.0.clamp(minZoom, maxZoom);
      setState(() {
        _isCameraInitialized = true;
        _cameraError = null;
      });
    } catch (e) {
      debugPrint('Camera init error: ${e.runtimeType}');
      try {
        await controller?.dispose();
      } catch (_) {}
      if (mounted && epoch == _cameraEpoch) {
        setState(() {
          _isCameraInitialized = false;
          _cameraError = 'Failed to initialize camera';
        });
      }
    }
  }

  Future<void> _toggleTorch() async {
    final controller = _controller;
    if (controller == null || !_isCameraInitialized || !controller.value.isInitialized || _pickedImagePath != null) {
      return;
    }
    try {
      HapticFeedback.lightImpact();
      final next = !_isTorchOn;
      await controller.setFlashMode(next ? FlashMode.torch : FlashMode.off);
      if (mounted) setState(() => _isTorchOn = next);
    } catch (e) {
      debugPrint('Torch toggle error: ${e.runtimeType}');
    }
  }

  void _handleScaleStart(ScaleStartDetails details) {
    _baseZoomLevel = _currentZoomLevel;
  }

  void _handleScaleUpdate(ScaleUpdateDetails details) {
    final controller = _controller;
    if (controller == null || !_isCameraInitialized || !controller.value.isInitialized || _pickedImagePath != null) {
      return;
    }

    final newZoomLevel = (_baseZoomLevel * details.scale).clamp(_minZoomLevel, _maxZoomLevel);
    if (newZoomLevel != _currentZoomLevel) {
      _currentZoomLevel = newZoomLevel;
      controller.setZoomLevel(_currentZoomLevel).catchError((Object e) {
        debugPrint('Zoom error: ${e.runtimeType}');
      });
      setState(() {});
    }
  }

  // ── Media Actions ─────────────────────────────────────────────────────────

  Future<void> _takePhoto() async {
    final controller = _controller;
    if (controller == null || !_isCameraInitialized || !controller.value.isInitialized || _pickedImagePath != null) {
      return;
    }
    try {
      HapticFeedback.mediumImpact();
      final photo = await controller.takePicture();
      if (mounted) {
        setState(() => _pickedImagePath = photo.path);
      }
    } catch (e) {
      debugPrint('Error taking photo: ${e.runtimeType}');
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      HapticFeedback.lightImpact();
      final photo = await _picker.pickImage(source: ImageSource.gallery);
      if (photo != null && mounted) {
        setState(() => _pickedImagePath = photo.path);
      }
    } catch (e) {
      debugPrint('Gallery pick error: ${e.runtimeType}');
    }
  }

  @override
  void dispose() {
    _cameraEpoch++;
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    _controller = null;
    super.dispose();
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: _isCompanyMode ? _buildCompanyLayout() : _buildProductLayout(),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // COMPANY MODE — split layout
  // ══════════════════════════════════════════════════════════════════════════

  Widget _buildCompanyLayout() {
    final topPad = MediaQuery.of(context).padding.top;
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return Stack(
      fit: StackFit.expand,
      children: [
        Container(color: Colors.black),

        // ── Split row ─────────────────────────────────────────────────────
        Positioned.fill(
          top: topPad + 56.h,
          bottom: bottomPad + 48.h,
          child: Row(
            children: [
              // Left — selected shade card (40% width)
              SizedBox(
                width: MediaQuery.of(context).size.width * 0.40,
                child: Padding(
                  padding: EdgeInsets.only(left: 16.w),
                  child: _buildSelectedShadeCardPanel(),
                ),
              ),

              // Right — camera (60% width)
              Expanded(child: _buildCameraPanel()),
            ],
          ),
        ),

        _buildCompanyTopBar(topPad),
        _buildBottomControls(bottomPad),
      ],
    );
  }

  Widget _buildSelectedShadeCardPanel() {
    final card = widget.selectedShadeCard!;
    final imageUrl = card.imageUrl ?? '';
    final cardName = (card.name?.toString() ?? '').trim();

    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextWidget(
            text: cardName.isEmpty ? 'Shade Card' : cardName,
            maxLines: 2,
            textOverflow: TextOverflow.ellipsis,
            textStyle: BaseTextStyle.text600.copyWith(fontSize: 12.sp, color: colorWhite, height: 1.35),
          ),
          heightBox(8.h),
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(color: colorWhite, borderRadius: BorderRadius.circular(10.r)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(9.r),
                child: LayoutBuilder(
                  builder: (context, viewerConstraints) {
                    final viewportWidth = viewerConstraints.maxWidth;
                    final viewportHeight = viewerConstraints.maxHeight;
                    return InteractiveViewer(
                      minScale: 1.0,
                      maxScale: 10.0,
                      constrained: false,
                      boundaryMargin: EdgeInsets.zero,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minWidth: viewportWidth, maxWidth: viewportWidth),
                        child: _buildShadeCardImage(
                          imageUrl: imageUrl,
                          width: viewportWidth,
                          placeholderHeight: viewportHeight,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShadeCardImage({required String imageUrl, required double width, required double placeholderHeight}) {
    final uri = webUri(imageUrl);
    if (uri == null) return _unavailableReference(width, placeholderHeight);

    final fallbackWidget = _unavailableReference(width, placeholderHeight);
    return AppCachedImage(
      imageUrl: uri.toString(),
      // Keep original uncropped image; cap memCacheWidth to stay within GPU GL_MAX_TEXTURE_SIZE while remaining crisp at 10x zoom.
      useResize: false,
      width: width,
      fit: BoxFit.fitWidth,
      alignment: Alignment.topCenter,
      useMemCache: true,
      memCacheWidth: 1200,
      fadeInDuration: Duration.zero,
      placeholderColor: colorF2F2F2,
      placeholder: SizedBox(
        width: width,
        height: placeholderHeight,
        child: const ColoredBox(
          color: colorF2F2F2,
          child: Center(child: AppLoader.small(accentColor: colorCEAB8D)),
        ),
      ),
      imageBuilder: (context, imageProvider) => Image(
        image: imageProvider,
        width: width,
        fit: BoxFit.fitWidth,
        alignment: Alignment.topCenter,
        filterQuality: FilterQuality.high,
        errorBuilder: (context, error, stackTrace) => fallbackWidget,
      ),
      errorWidget: fallbackWidget,
    );
  }

  Widget _unavailableReference(double width, double height) {
    return SizedBox(
      width: width,
      height: height,
      child: const ColoredBox(
        color: colorF2F2F2,
        child: Center(child: Icon(Icons.image_not_supported_outlined, color: Color(0xFF79747E))),
      ),
    );
  }

  Widget _buildCameraPanel() {
    if (_pickedImagePath != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12.r),
        child: InteractiveViewer(
          minScale: 1.0,
          maxScale: 10.0,
          child: Image.file(
            File(_pickedImagePath!),
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
          ),
        ),
      );
    }

    if (_permissionDenied) return _buildPermissionDenied();
    if (_cameraError != null) return _buildCameraErrorWidget();
    final controller = _controller;
    if (!_isCameraInitialized || controller == null || !controller.value.isInitialized) {
      return Center(
        child: AppLoader.small(accentColor: colorE7E3DA, trackColor: colorE7E3DA.withValues(alpha: 0.3)),
      );
    }
    final previewSize = controller.value.previewSize;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12.r),
      child: Stack(
        fit: StackFit.expand,
        children: [
          FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: previewSize?.height ?? 9,
              height: previewSize?.width ?? 16,
              child: CameraPreview(controller),
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onScaleStart: _handleScaleStart,
            onScaleUpdate: _handleScaleUpdate,
            child: Container(color: Colors.transparent),
          ),
        ],
      ),
    );
  }

  Widget _buildCompanyTopBar(double topPad) {
    return Positioned(
      top: topPad + 8.h,
      left: 16.w,
      right: 16.w,
      child: Row(
        children: [
          _pill(
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Padding(
                padding: EdgeInsets.all(10.w),
                child: Icon(Icons.arrow_back_ios_new_rounded, color: colorWhite, size: 18.sp),
              ),
            ),
          ),
          const Spacer(),
          _pill(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
              child: TextWidget(
                text: 'Thread Match',
                textStyle: BaseTextStyle.text600.copyWith(color: colorWhite, fontSize: 13.sp),
              ),
            ),
          ),
          const Spacer(),
          if (_pickedImagePath == null) ...[
            _pill(
              active: _isTorchOn,
              child: GestureDetector(
                onTap: _toggleTorch,
                child: Padding(
                  padding: EdgeInsets.all(10.w),
                  child: Icon(
                    _isTorchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                    color: _isTorchOn ? colorE7E3DA : colorWhite,
                    size: 18.sp,
                  ),
                ),
              ),
            ),
          ] else
            widthBox(40.w),
        ],
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════════
  // PRODUCT-DETAIL MODE — original full-screen layout (unchanged)
  // ══════════════════════════════════════════════════════════════════════════

  Widget _buildProductLayout() {
    final topPad = MediaQuery.of(context).padding.top;
    final bottomPad = MediaQuery.of(context).padding.bottom;
    final windowSize = MediaQuery.of(context).size.width * 0.72;

    return Stack(
      fit: StackFit.expand,
      children: [
        _buildCamera(),
        _buildVignette(windowSize),
        Center(child: _buildCropWindow(windowSize)),
        _buildTopBar(topPad),
        _buildBottomControls(bottomPad),
      ],
    );
  }

  Widget _buildCamera() {
    if (_pickedImagePath != null) {
      return SizedBox.expand(
        child: InteractiveViewer(
          minScale: 1.0,
          maxScale: 10.0,
          child: Image.file(
            File(_pickedImagePath!),
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
          ),
        ),
      );
    }

    if (_permissionDenied) return _buildPermissionDenied();
    if (_cameraError != null) return _buildCameraErrorWidget();
    final controller = _controller;
    if (!_isCameraInitialized || controller == null || !controller.value.isInitialized) {
      return const ColoredBox(
        color: Colors.black,
        child: Center(
          child: AppLoader.small(accentColor: colorE7E3DA, trackColor: Color(0x4DE7E3DA)),
        ),
      );
    }
    final previewSize = controller.value.previewSize;
    return Stack(
      fit: StackFit.expand,
      children: [
        FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: previewSize?.height ?? 9,
            height: previewSize?.width ?? 16,
            child: CameraPreview(controller),
          ),
        ),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onScaleStart: _handleScaleStart,
          onScaleUpdate: _handleScaleUpdate,
          child: Container(color: Colors.transparent),
        ),
      ],
    );
  }

  Widget _buildPermissionDenied() {
    return ColoredBox(
      color: Colors.black,
      child: Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 40.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.no_photography_outlined, color: Colors.white38, size: 52.sp),
              SizedBox(height: 20.h),
              TextWidget(
                text: 'Camera Access Required',
                textAlign: TextAlign.center,
                textStyle: BaseTextStyle.text600.copyWith(color: colorWhite, fontSize: 18.sp),
              ),
              SizedBox(height: 8.h),
              TextWidget(
                text: 'Allow camera access to match thread colours against real fabric.',
                textAlign: TextAlign.center,
                textStyle: BaseTextStyle.text400.copyWith(color: Colors.white54, fontSize: 13.sp, height: 1.5),
              ),
              SizedBox(height: 28.h),
              GestureDetector(
                onTap: openAppSettings,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 32.w, vertical: 14.h),
                  decoration: BoxDecoration(color: colorE7E3DA, borderRadius: BorderRadius.circular(14.r)),
                  child: TextWidget(
                    text: 'Open Settings',
                    textStyle: BaseTextStyle.text600.copyWith(color: color09064A, fontSize: 14.sp),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCameraErrorWidget() {
    return ColoredBox(
      color: Colors.black,
      child: Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.videocam_off_outlined, color: Colors.white54, size: 44.sp),
              SizedBox(height: 12.h),
              TextWidget(
                text: _cameraError ?? 'Camera unavailable',
                textAlign: TextAlign.center,
                textStyle: BaseTextStyle.text500.copyWith(color: Colors.white70, fontSize: 13.sp),
              ),
              SizedBox(height: 16.h),
              GestureDetector(
                onTap: _initCamera,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
                  decoration: BoxDecoration(color: colorE7E3DA, borderRadius: BorderRadius.circular(12.r)),
                  child: TextWidget(
                    text: 'Retry',
                    textStyle: BaseTextStyle.text600.copyWith(color: color09064A, fontSize: 13.sp),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVignette(double windowSize) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _VignettePainter(windowSize: windowSize),
        child: const SizedBox.expand(),
      ),
    );
  }

  Widget _buildCropWindow(double windowSize) {
    return SizedBox(
      width: windowSize,
      height: 100,
      child: ClipRect(child: InteractiveViewer(minScale: 1.0, maxScale: 10.0, child: _buildThreadImage(windowSize))),
    );
  }

  /// Product-detail crop: 2.8× zoom into the centre of the thread image.
  Widget _buildThreadImage(double size) {
    const double zoomFactor = 2.8;
    final double renderSize = size * zoomFactor;
    final uri = webUri(widget.productImageUrl);
    final Widget img = uri == null
        ? SizedBox(
            width: renderSize,
            height: renderSize,
            child: const ColoredBox(
              color: colorF2F2F2,
              child: Center(child: Icon(Icons.image_not_supported_outlined, color: Color(0xFF79747E))),
            ),
          )
        : SizedBox(
            width: renderSize,
            height: renderSize,
            child: ProductDetailImageLoader(
              imageUrl: uri.toString(),
              mode: ProductDetailImageMode.arMatch,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              filterQuality: FilterQuality.high,
            ),
          );
    return ClipRect(
      child: OverflowBox(maxWidth: renderSize, maxHeight: renderSize, alignment: Alignment.center, child: img),
    );
  }

  Widget _buildTopBar(double topPad) {
    return Positioned(
      top: topPad + 8.h,
      left: 16.w,
      right: 16.w,
      child: Row(
        children: [
          _pill(
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Padding(
                padding: EdgeInsets.all(10.w),
                child: Icon(Icons.arrow_back_ios_new_rounded, color: colorWhite, size: 18.sp),
              ),
            ),
          ),
          const Spacer(),
          _pill(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
              child: TextWidget(
                text: 'Thread Match',
                textStyle: BaseTextStyle.text600.copyWith(color: colorWhite, fontSize: 13.sp),
              ),
            ),
          ),
          const Spacer(),
          if (_pickedImagePath == null) ...[
            _pill(
              active: _isTorchOn,
              child: GestureDetector(
                onTap: _toggleTorch,
                child: Padding(
                  padding: EdgeInsets.all(10.w),
                  child: Icon(
                    _isTorchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                    color: _isTorchOn ? colorE7E3DA : colorWhite,
                    size: 18.sp,
                  ),
                ),
              ),
            ),
          ] else
            widthBox(40.w),
        ],
      ),
    );
  }

  Widget _buildBottomControls(double bottomPad) {
    return Positioned(
      bottom: bottomPad + 20.h,
      left: 0,
      right: 0,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildBottomHint(0),
          heightBox(24.h),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Gallery Button
              GestureDetector(
                onTap: _pickFromGallery,
                child: Container(
                  width: 52.w,
                  height: 52.w,
                  decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.45), shape: BoxShape.circle),
                  child: Icon(Icons.photo_library_outlined, color: colorWhite, size: 24.sp),
                ),
              ),
              widthBox(28.w),

              // Main Shutter / Reset Button
              GestureDetector(
                onTap: _pickedImagePath != null ? () => setState(() => _pickedImagePath = null) : _takePhoto,
                child: Container(
                  width: 76.w,
                  height: 76.w,
                  padding: EdgeInsets.all(4.w),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3.w),
                  ),
                  child: Container(
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    child: Icon(
                      _pickedImagePath != null ? Icons.close_rounded : Icons.camera_alt_rounded,
                      color: color09064A,
                      size: 32.sp,
                    ),
                  ),
                ),
              ),

              // Symmetry spacer
              widthBox(28.w),
              SizedBox(width: 52.w),
            ],
          ),
          heightBox(12.h),
        ],
      ),
    );
  }

  Widget _buildBottomHint(double bottomPad) {
    return Center(
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: 16.w),
        padding: EdgeInsets.symmetric(horizontal: 18.w, vertical: 9.h),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.info_outline_rounded, color: colorE7E3DA, size: 13.sp),
            SizedBox(width: 6.w),
            Flexible(
              child: TextWidget(
                text: _pickedImagePath != null
                    ? 'Comparing with selected photo'
                    : 'Point camera at fabric to match thread colour',
                maxLines: 2,
                textAlign: TextAlign.center,
                textOverflow: TextOverflow.ellipsis,
                textStyle: BaseTextStyle.text400.copyWith(color: Colors.white70, fontSize: 11.sp),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Shared helpers ────────────────────────────────────────────────────────

  Widget _pill({required Widget child, bool active = false}) {
    return Container(
      decoration: BoxDecoration(
        color: active ? colorE7E3DA.withValues(alpha: 0.2) : Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(50.r),
      ),
      child: child,
    );
  }
}

// ── Painters ──────────────────────────────────────────────────────────────────

class _VignettePainter extends CustomPainter {
  const _VignettePainter({required this.windowSize});

  final double windowSize;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final half = windowSize / 2;
    final outer = Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    final hole = Path()..addRect(Rect.fromLTRB(cx - half, cy - half, cx + half, cy + half));
    canvas.drawPath(
      Path.combine(PathOperation.difference, outer, hole),
      Paint()..color = Colors.black.withValues(alpha: 0),
    );
  }

  @override
  bool shouldRepaint(_VignettePainter old) => old.windowSize != windowSize;
}
