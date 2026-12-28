import 'package:thredo/app_config.dart';

class CompanyShadeCardsResponse {
  CompanyShadeCardsResponse({this.success, this.message, this.data});

  CompanyShadeCardsResponse.fromJson(dynamic json) {
    if (json is! Map) return;
    success = json['success'] is bool ? json['success'] as bool : null;
    message = json['message']?.toString();
    data = json['data'] is Map ? CompanyShadeCardsData.fromJson(json['data']) : null;
  }

  bool? success;
  String? message;
  CompanyShadeCardsData? data;

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['success'] = success;
    map['message'] = message;
    if (data != null) {
      map['data'] = data?.toJson();
    }
    return map;
  }
}

class CompanyShadeCardsData {
  CompanyShadeCardsData({
    this.companyId,
    this.companyName,
    this.shadeCardEnabled,
    this.fullPaletteCards,
    this.singlePaletteGroups,
    this.ungroupedSingleCards,
  });

  CompanyShadeCardsData.fromJson(dynamic json) {
    if (json is! Map) return;
    companyId = json['company_id']?.toString();
    companyName = json['company_name']?.toString();
    shadeCardEnabled = json['shade_card_enabled'] is bool ? json['shade_card_enabled'] as bool : null;
    if (json['full_palette_cards'] is List) {
      fullPaletteCards = [];
      for (final v in (json['full_palette_cards'] as List)) {
        if (v is Map) fullPaletteCards?.add(ShadeCards.fromJson(v));
      }
    }
    if (json['single_palette_groups'] is List) {
      singlePaletteGroups = [];
      for (final v in (json['single_palette_groups'] as List)) {
        if (v is Map) singlePaletteGroups?.add(CompanyShadeCardGroup.fromJson(v));
      }
    }
    if (json['ungrouped_single_cards'] is List) {
      ungroupedSingleCards = [];
      for (final v in (json['ungrouped_single_cards'] as List)) {
        if (v is Map) ungroupedSingleCards?.add(ShadeCards.fromJson(v));
      }
    }
  }

  String? companyId;
  String? companyName;
  bool? shadeCardEnabled;
  List<ShadeCards>? fullPaletteCards;
  List<CompanyShadeCardGroup>? singlePaletteGroups;
  List<ShadeCards>? ungroupedSingleCards;

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['company_id'] = companyId;
    map['company_name'] = companyName;
    map['shade_card_enabled'] = shadeCardEnabled;
    if (fullPaletteCards != null) {
      map['full_palette_cards'] = fullPaletteCards?.map((v) => v.toJson()).toList();
    }
    if (singlePaletteGroups != null) {
      map['single_palette_groups'] = singlePaletteGroups?.map((v) => v.toJson()).toList();
    }
    if (ungroupedSingleCards != null) {
      map['ungrouped_single_cards'] = ungroupedSingleCards?.map((v) => v.toJson()).toList();
    }
    return map;
  }
}

class CompanyShadeCardGroup {
  CompanyShadeCardGroup({
    this.id,
    this.companyId,
    this.name,
    this.description,
    this.uploadMethod,
    this.sortOrder,
    this.isActive,
    this.cards,
    this.createdAt,
  });

  CompanyShadeCardGroup.fromJson(dynamic json) {
    if (json is! Map) return;
    id = json['id']?.toString();
    companyId = json['company_id']?.toString();
    name = json['name']?.toString();
    description = json['description']?.toString();
    uploadMethod = json['upload_method']?.toString();
    sortOrder = json['sort_order'] is num
        ? json['sort_order'] as num
        : num.tryParse(json['sort_order']?.toString() ?? '');
    isActive = json['is_active'] is bool ? json['is_active'] as bool : null;
    if (json['cards'] is List) {
      cards = [];
      for (final v in (json['cards'] as List)) {
        if (v is Map) cards?.add(ShadeCards.fromJson(v));
      }
    }
    createdAt = json['created_at']?.toString();
  }

  String? id;
  String? companyId;
  String? name;
  String? description;
  String? uploadMethod;
  num? sortOrder;
  bool? isActive;
  List<ShadeCards>? cards;
  String? createdAt;

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['id'] = id;
    map['company_id'] = companyId;
    map['name'] = name;
    map['description'] = description;
    map['upload_method'] = uploadMethod;
    map['sort_order'] = sortOrder;
    map['is_active'] = isActive;
    if (cards != null) {
      map['cards'] = cards?.map((v) => v.toJson()).toList();
    }
    map['created_at'] = createdAt;
    return map;
  }
}

class ShadeCardColor {
  ShadeCardColor({this.id, this.name, this.hexCode, this.isActive});

  ShadeCardColor.fromJson(dynamic json) {
    if (json is! Map) return;
    id = json['id']?.toString();
    name = json['name']?.toString();
    hexCode = json['hex_code']?.toString();
    isActive = json['is_active'] is bool ? json['is_active'] as bool : null;
  }

  String? id;
  String? name;
  String? hexCode;
  bool? isActive;

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['id'] = id;
    map['name'] = name;
    map['hex_code'] = hexCode;
    map['is_active'] = isActive;
    return map;
  }
}

class ShadeCards {
  final String? id;
  final String? companyId;
  final String? groupId;
  final String? _imageUrl;
  final dynamic name;
  final String? uploadMethod;
  final String? colorId;
  final String? hexCode;
  final String? colorFamily;
  final num? sortOrder;
  final ShadeCardColor? color;
  final String? createdAt;

  ShadeCards({
    this.id,
    this.companyId,
    this.groupId,
    String? imageUrl,
    this.name,
    this.uploadMethod,
    this.colorId,
    this.hexCode,
    this.colorFamily,
    this.sortOrder,
    this.color,
    this.createdAt,
  }) : _imageUrl = imageUrl;

  ShadeCards.fromJson(dynamic json)
      : id = (json is Map) ? json['id']?.toString() : null,
        companyId = (json is Map) ? json['company_id']?.toString() : null,
        groupId = (json is Map) ? json['group_id']?.toString() : null,
        _imageUrl = (json is Map)
            ? (json['image_url']?.toString() ??
                json['url']?.toString() ??
                json['image']?.toString() ??
                json['shade_card_url']?.toString() ??
                json['file_path']?.toString() ??
                json['thumbnail_url']?.toString() ??
                json['media_url']?.toString())
            : null,
        name = (json is Map) ? json['name']?.toString() : null,
        uploadMethod = (json is Map) ? json['upload_method']?.toString() : null,
        colorId = (json is Map) ? json['color_id']?.toString() : null,
        hexCode = (json is Map) ? json['hex_code']?.toString() : null,
        colorFamily = (json is Map) ? json['color_family']?.toString() : null,
        sortOrder = (json is Map)
            ? (json['sort_order'] is num
                ? json['sort_order'] as num
                : num.tryParse(json['sort_order']?.toString() ?? ''))
            : null,
        color = (json is Map && json['color'] is Map) ? ShadeCardColor.fromJson(json['color']) : null,
        createdAt = (json is Map) ? json['created_at']?.toString() : null;

  String? get imageUrl => normalizeUrl(_imageUrl);

  static String? normalizeUrl(String? rawUrl) {
    if (rawUrl == null) return null;
    var trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return null;

    if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
      if (trimmed.startsWith('/')) {
        trimmed = '${ApiConfig.domain}$trimmed';
      } else {
        trimmed = '${ApiConfig.domain}/$trimmed';
      }
    }

    if (trimmed.startsWith('http://')) {
      trimmed = trimmed.replaceFirst('http://', 'https://');
    }

    return trimmed;
  }

  ShadeCards copyWith({
    String? id,
    String? companyId,
    String? groupId,
    String? imageUrl,
    dynamic name,
    String? uploadMethod,
    String? colorId,
    String? hexCode,
    String? colorFamily,
    num? sortOrder,
    ShadeCardColor? color,
    String? createdAt,
  }) => ShadeCards(
    id: id ?? this.id,
    companyId: companyId ?? this.companyId,
    groupId: groupId ?? this.groupId,
    imageUrl: imageUrl ?? this.imageUrl,
    name: name ?? this.name,
    uploadMethod: uploadMethod ?? this.uploadMethod,
    colorId: colorId ?? this.colorId,
    hexCode: hexCode ?? this.hexCode,
    colorFamily: colorFamily ?? this.colorFamily,
    sortOrder: sortOrder ?? this.sortOrder,
    color: color ?? this.color,
    createdAt: createdAt ?? this.createdAt,
  );

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['id'] = id;
    map['company_id'] = companyId;
    map['group_id'] = groupId;
    map['image_url'] = imageUrl;
    map['name'] = name;
    map['upload_method'] = uploadMethod;
    map['color_id'] = colorId;
    map['hex_code'] = hexCode;
    map['color_family'] = colorFamily;
    map['sort_order'] = sortOrder;
    if (color != null) {
      map['color'] = color?.toJson();
    }
    map['created_at'] = createdAt;
    return map;
  }
}
