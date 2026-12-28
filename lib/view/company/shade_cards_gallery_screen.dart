import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:thredo/l10n/app_localizations.dart';
import 'package:thredo/model/company_list_response.dart';
import 'package:thredo/model/list_page.dart';
import 'package:thredo/res/color.dart';
import 'package:thredo/res/style.dart';
import 'package:thredo/services/event_service.dart';
import 'package:thredo/services/screenshot_detector.dart';
import 'package:thredo/utils/color_parser.dart';
import 'package:thredo/utils/navigation_utils.dart';
import 'package:thredo/utils/web_uri.dart';
import 'package:thredo/view/company/cubit/company_cubit.dart';
import 'package:thredo/view/productDetail/ar_match_screen.dart';
import 'package:thredo/widget/app_cached_image.dart';
import 'package:thredo/widget/app_loader.dart';
import 'package:thredo/widget/common_appbar.dart';
import 'package:thredo/widget/common_widgets.dart';
import 'package:thredo/widget/text_widget.dart';

class ShadeCardsGalleryScreen extends StatefulWidget {
  final String companyName;
  final String? companyId;
  final List<ShadeCards> shadeCards;
  final List<CompanyShadeCardGroup> shadeCardGroups;

  const ShadeCardsGalleryScreen({
    super.key,
    required this.companyName,
    this.companyId,
    required this.shadeCards,
    this.shadeCardGroups = const [],
  });

  @override
  State<ShadeCardsGalleryScreen> createState() => _ShadeCardsGalleryScreenState();
}

class _ShadeCardsGalleryScreenState extends State<ShadeCardsGalleryScreen> with SingleTickerProviderStateMixin {
  final CompanyCubit _cubit = CompanyCubit();
  StreamSubscription<String>? _screenshotSubscription;

  bool _isLoading = true;
  bool _loadFailed = false;
  bool _invalidCompanyId = false;
  CompanyShadeCardsData? _shadeCardsData;
  TabController? _tabController;

  @override
  void initState() {
    super.initState();
    _initScreenshotListener();
    _loadShadeCardsData();
  }

  Future<void> _initScreenshotListener() async {
    final subscription = await ScreenshotDetector.listen((event) {
      if (!mounted || !_cubit.isSessionActive) return;
      EventService.trackEvent(eventType: 'screenshot', companyId: widget.companyId, screen: 'shade_card');
    });
    if (!mounted || !_cubit.isSessionActive) {
      await subscription.cancel();
      return;
    }
    _screenshotSubscription = subscription;
  }

  Future<void> _loadShadeCardsData() async {
    if (recordId(widget.companyId) == null) {
      setState(() {
        _isLoading = false;
        _loadFailed = false;
        _invalidCompanyId = true;
        _shadeCardsData = null;
      });
      _syncTabController(false);
      return;
    }

    setState(() {
      _isLoading = true;
      _loadFailed = false;
      _invalidCompanyId = false;
    });
    final data = await _cubit.fetchCompanyShadeCards(widget.companyId);
    if (!mounted) return;

    setState(() {
      _shadeCardsData = data;
      _isLoading = false;
      _loadFailed = data == null;
      _invalidCompanyId = false;
    });
    _syncTabController(_hasFullPalette && _hasGroupedSwatches);
  }

  bool get _isAvailable => _shadeCardsData?.shadeCardEnabled == true;

  bool _belongsToCompany(String? ownerId) {
    final value = ownerId?.trim();
    if (value == null || value.isEmpty) return true;
    final id = recordId(value);
    return id != null && id == recordId(widget.companyId);
  }

  bool _isValidCard(ShadeCards card, {String? expectedGroupId}) {
    final groupId = recordId(card.groupId);
    final expectedGroup = recordId(expectedGroupId);
    return recordId(card.id) != null &&
        _belongsToCompany(card.companyId) &&
        (groupId == null || expectedGroup == null || groupId == expectedGroup);
  }

  List<ShadeCards> get _fullPaletteCards {
    final serverCards = _shadeCardsData?.fullPaletteCards;
    final cards =
        serverCards ??
        widget.shadeCards.where((card) => card.uploadMethod?.toLowerCase() == 'full_palette').toList();
    return _uniqueCards(
      cards.where((card) {
        final method = card.uploadMethod?.toLowerCase();
        return _isValidCard(card) && (method == null || method == 'full_palette');
      }),
    );
  }

  List<CompanyShadeCardGroup> get _singlePaletteGroups {
    final serverGroups = _shadeCardsData?.singlePaletteGroups;
    final groups =
        serverGroups ??
        widget.shadeCardGroups.where((group) {
          final method = group.uploadMethod?.toLowerCase();
          return method == null || method == 'single_palette';
        }).toList();
    final usedCardIds = <String>{
      for (final card in _fullPaletteCards)
        ?recordId(card.id),
    };
    final result = <CompanyShadeCardGroup>[];
    for (final group in groups) {
      final id = recordId(group.id);
      final method = group.uploadMethod?.toLowerCase();
      if (id == null || !_belongsToCompany(group.companyId) || group.isActive == false) continue;
      if (method != null && method != 'single_palette') continue;
      final cards = _uniqueCards(
        (group.cards ?? const <ShadeCards>[]).where((card) => _isValidCard(card, expectedGroupId: id)),
      ).where((card) => usedCardIds.add(recordId(card.id)!)).toList(growable: false);
      if (cards.isEmpty) continue;
      result.add(
        CompanyShadeCardGroup(
          id: group.id,
          companyId: group.companyId,
          name: group.name,
          description: group.description,
          uploadMethod: group.uploadMethod,
          sortOrder: group.sortOrder,
          isActive: group.isActive,
          cards: cards,
          createdAt: group.createdAt,
        ),
      );
    }
    return result;
  }

  List<ShadeCards> get _ungroupedSingleCards {
    final serverCards = _shadeCardsData?.ungroupedSingleCards;
    final cards =
        serverCards ??
        widget.shadeCards.where((card) {
          return card.uploadMethod?.toLowerCase() == 'single_palette' &&
              (card.groupId == null || card.groupId!.trim().isEmpty);
        }).toList();
    final usedCardIds = <String>{
      for (final card in _fullPaletteCards)
        ?recordId(card.id),
      for (final group in _singlePaletteGroups)
        for (final card in group.cards ?? const <ShadeCards>[])
          ?recordId(card.id),
    };
    return _uniqueCards(
      cards.where((card) {
        final method = card.uploadMethod?.toLowerCase();
        return _isValidCard(card) &&
            (method == null || method == 'single_palette') &&
            (card.groupId == null || card.groupId!.trim().isEmpty);
      }),
    ).where((card) => !usedCardIds.contains(recordId(card.id))).toList(growable: false);
  }

  bool get _hasFullPalette => _isAvailable && _fullPaletteCards.isNotEmpty;
  bool get _hasGroupedSwatches => _isAvailable && (_singlePaletteGroups.isNotEmpty || _ungroupedSingleCards.isNotEmpty);

  static List<ShadeCards> _uniqueCards(Iterable<ShadeCards> cards) {
    final seen = <String>{};
    final result = <ShadeCards>[];
    for (final card in cards) {
      final id = recordId(card.id);
      if (id != null && seen.add(id)) result.add(card);
    }
    return result;
  }

  void _syncTabController(bool showTabs) {
    if (showTabs) {
      _tabController ??= TabController(length: 2, vsync: this);
    } else {
      _tabController?.dispose();
      _tabController = null;
    }
  }

  @override
  void dispose() {
    _screenshotSubscription?.cancel();
    _tabController?.dispose();
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final fullCards = _fullPaletteCards;
    final groups = _singlePaletteGroups;
    final ungrouped = _ungroupedSingleCards;
    final hasFull = _hasFullPalette;
    final hasGrouped = _hasGroupedSwatches;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: CommonAppBar(title: l10n.shadeCardPickerTitle, centerTitle: true),
      body: SafeArea(
        child: Column(
          children: [
            // Header Section
            Padding(
              padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 8.h),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextWidget(
                    text: widget.companyName.toUpperCase(),
                    textStyle: BaseTextStyle.text700.copyWith(fontSize: 18.sp, color: const Color(0xFF09064A)),
                  ),
                  heightBox(4.h),
                  TextWidget(
                    text: l10n.shadeCardPickerSubtitle,
                    textStyle: BaseTextStyle.text400.copyWith(
                      fontSize: 13.sp,
                      color: const Color(0xFF79747E),
                      height: 1.3,
                    ),
                  ),
                  heightBox(2.h),
                  TextWidget(
                    text: "Tap a shade card to start matching",
                    textStyle: BaseTextStyle.text400.copyWith(fontSize: 13.sp, color: const Color(0xFFCEAB8D)),
                  ),
                ],
              ),
            ),

            // Tab Bar if both Full Palette and Grouped Swatches exist
            if (_tabController != null && hasFull && hasGrouped)
              Container(
                margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
                decoration: BoxDecoration(color: const Color(0xFFF2F2F7), borderRadius: BorderRadius.circular(8.r)),
                child: TabBar(
                  controller: _tabController,
                  indicator: BoxDecoration(color: colorCEAB8D, borderRadius: BorderRadius.circular(8.r)),
                  labelColor: Colors.white,
                  unselectedLabelColor: const Color(0xFF79747E),
                  labelStyle: BaseTextStyle.text600.copyWith(fontSize: 13.sp),
                  tabs: const [
                    Tab(text: "Full Palette"),
                    Tab(text: "Shades by Group"),
                  ],
                ),
              ),

            if (_isLoading)
              const Expanded(
                child: Center(child: CircularProgressIndicator(color: colorCEAB8D)),
              )
            else if (_loadFailed)
              Expanded(child: _buildLoadError())
            else if (_invalidCompanyId)
              Expanded(child: _buildUnavailableState('Supplier identifier is unavailable.'))
            else if (!_isAvailable)
              Expanded(child: _buildUnavailableState('Shade cards are not available for this company.'))
            else if (_tabController != null && hasFull && hasGrouped)
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [_buildFullPaletteGrid(fullCards), _buildGroupedSwatchesView(groups, ungrouped)],
                ),
              )
            else if (hasGrouped && !hasFull)
              Expanded(child: _buildGroupedSwatchesView(groups, ungrouped))
            else
              Expanded(child: _buildFullPaletteGrid(fullCards)),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadError() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.wifi_off_rounded, size: 42, color: Color(0xFF79747E)),
          heightBox(12.h),
          const TextWidget(
            text: 'Shade cards could not be loaded.',
            textStyle: TextStyle(color: Color(0xFF79747E)),
          ),
          TextButton(onPressed: _loadShadeCardsData, child: const Text('Try again')),
        ],
      ),
    );
  }

  Widget _buildUnavailableState(String message) {
    return Center(
      child: TextWidget(
        text: message,
        textStyle: const TextStyle(color: Color(0xFF79747E)),
      ),
    );
  }

  Widget _buildFullPaletteGrid(List<ShadeCards> cards) {
    if (cards.isEmpty) {
      return Center(
        child: TextWidget(
          text: 'No shade cards available',
          textStyle: BaseTextStyle.text500.copyWith(fontSize: 14.sp, color: const Color(0xFF79747E)),
        ),
      );
    }

    final dpr = MediaQuery.devicePixelRatioOf(context);
    final itemWidth = (1.sw - 20.w - 12.w) / 3;
    final memCacheWidth = (itemWidth * dpr).round().clamp(240, 480);

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      scrollCacheExtent: const ScrollCacheExtent.pixels(500),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
          sliver: SliverMasonryGrid.count(
            crossAxisCount: 3,
            mainAxisSpacing: 6.h,
            crossAxisSpacing: 6.w,
            itemBuilder: (context, index) {
              final card = cards[index];
              return _buildShadeCardTile(card, itemWidth, memCacheWidth);
            },
            childCount: cards.length,
          ),
        ),
        SliverToBoxAdapter(child: heightBox(20.h)),
      ],
    );
  }

  Widget _buildGroupedSwatchesView(List<CompanyShadeCardGroup> groups, List<ShadeCards> ungrouped) {
    if (groups.isEmpty && ungrouped.isEmpty) {
      return Center(
        child: TextWidget(
          text: 'No shade groups available',
          textStyle: BaseTextStyle.text500.copyWith(fontSize: 14.sp, color: const Color(0xFF79747E)),
        ),
      );
    }

    final dpr = MediaQuery.devicePixelRatioOf(context);
    final itemWidth = (1.sw - 20.w - 12.w) / 3;
    final memCacheWidth = (itemWidth * dpr).round().clamp(240, 480);

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
      children: [
        for (final group in groups) ...[
          Padding(
            padding: EdgeInsets.symmetric(vertical: 8.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextWidget(
                  text: group.name ?? 'Shade Group',
                  textStyle: BaseTextStyle.text700.copyWith(fontSize: 15.sp, color: const Color(0xFF09064A)),
                ),
                if ((group.description ?? '').isNotEmpty) ...[
                  heightBox(2.h),
                  TextWidget(
                    text: group.description!,
                    textStyle: BaseTextStyle.text400.copyWith(fontSize: 12.sp, color: const Color(0xFF79747E)),
                  ),
                ],
              ],
            ),
          ),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 8.h,
              crossAxisSpacing: 8.w,
              childAspectRatio: 0.75,
            ),
            itemCount: group.cards?.length ?? 0,
            itemBuilder: (context, idx) {
              final card = group.cards![idx];
              return _buildShadeCardTile(card, itemWidth, memCacheWidth);
            },
          ),
          heightBox(12.h),
        ],

        if (ungrouped.isNotEmpty) ...[
          Padding(
            padding: EdgeInsets.symmetric(vertical: 8.h),
            child: TextWidget(
              text: 'Single Swatches',
              textStyle: BaseTextStyle.text700.copyWith(fontSize: 15.sp, color: const Color(0xFF09064A)),
            ),
          ),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 8.h,
              crossAxisSpacing: 8.w,
              childAspectRatio: 0.75,
            ),
            itemCount: ungrouped.length,
            itemBuilder: (context, idx) {
              final card = ungrouped[idx];
              return _buildShadeCardTile(card, itemWidth, memCacheWidth);
            },
          ),
        ],
      ],
    );
  }

  Widget _buildShadeCardTile(ShadeCards card, double itemWidth, int memCacheWidth) {
    final cardName = card.name?.toString() ?? '';
    final hexCode = card.hexCode ?? card.color?.hexCode;
    final colorLabel = card.color?.name ?? card.colorFamily;

    final parsedColor = parseHexColor(hexCode);

    final hasColorInfo = parsedColor != null || (colorLabel != null && colorLabel.isNotEmpty);

    return RepaintBoundary(
      child: InkWell(
        borderRadius: BorderRadius.circular(8.r),
        onTap: _cubit.isSessionActive && recordId(card.id) != null && webUri(card.imageUrl) != null
            ? () {
                EventService.trackEvent(
                  eventType: 'click',
                  companyId: widget.companyId,
                  screen: 'shade_card',
                  meta: {'card_id': card.id, 'card_name': cardName},
                );
                navigate(
                  enterPage: ARMatchScreen(productImageUrl: '', selectedShadeCard: card),
                );
              }
            : null,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8.r),
            border: Border.all(color: const Color(0xFFE5E5EA)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: hasColorInfo
                    ? BorderRadius.vertical(top: Radius.circular(8.r))
                    : BorderRadius.circular(8.r),
                child: webUri(card.imageUrl) == null
                    ? _buildUnavailableCardImage(itemWidth)
                    : AppCachedImage(
                        imageUrl: webUri(card.imageUrl)!.toString(),
                        useResize: false,
                        width: itemWidth,
                        fit: BoxFit.fitWidth,
                        alignment: Alignment.topCenter,
                        useMemCache: false,
                        fadeInDuration: Duration.zero,
                        placeholder: _buildShadeCardPlaceholder(cardName, itemWidth),
                        placeholderColor: colorF2F2F2,
                        errorWidget: _buildUnavailableCardImage(itemWidth),
                      ),
              ),
              if (hasColorInfo)
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 4.h),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (parsedColor != null) ...[
                        Container(
                          width: 10.r,
                          height: 10.r,
                          decoration: BoxDecoration(
                            color: parsedColor,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.black12, width: 0.5),
                          ),
                        ),
                        widthBox(4.w),
                      ],
                      if (colorLabel != null && colorLabel.isNotEmpty)
                        Flexible(
                          child: TextWidget(
                            text: colorLabel.toUpperCase(),
                            maxLines: 1,
                            textOverflow: TextOverflow.ellipsis,
                            textStyle: BaseTextStyle.text600.copyWith(fontSize: 9.sp, color: const Color(0xFF48484A)),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUnavailableCardImage(double width) {
    return SizedBox(
      width: width,
      height: width * 1.35,
      child: const ColoredBox(
        color: colorF2F2F2,
        child: Center(child: Icon(Icons.image_not_supported_outlined, color: Color(0xFF79747E))),
      ),
    );
  }

  Widget _buildShadeCardPlaceholder(String label, double width) {
    return Container(
      width: width,
      height: width * 1.35,
      decoration: BoxDecoration(color: const Color(0xFFF2F2F2), borderRadius: BorderRadius.circular(8.r)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Expanded(
            child: Center(child: AppLoader.small(accentColor: colorCEAB8D)),
          ),
          if (label.isNotEmpty)
            Padding(
              padding: EdgeInsets.fromLTRB(4.w, 0, 4.w, 10.h),
              child: TextWidget(
                text: label,
                maxLines: 2,
                textOverflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                textStyle: BaseTextStyle.text400.copyWith(fontSize: 10.sp, color: const Color(0xFF79747E)),
              ),
            ),
        ],
      ),
    );
  }
}
