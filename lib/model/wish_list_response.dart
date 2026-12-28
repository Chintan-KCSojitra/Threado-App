class WishListResponse {
  WishListResponse({this.success, this.message, this.data});

  WishListResponse.fromJson(dynamic json) {
    if (json is! Map) return;
    success = json['success'] is bool ? json['success'] as bool : null;
    message = json['message']?.toString();
    if (json['data'] is List) {
      data = [];
      for (final v in (json['data'] as List)) {
        if (v is Map) {
          data?.add(WishListData.fromJson(v));
        }
      }
    }
  }
  bool? success;
  String? message;
  List<WishListData>? data;
  WishListResponse copyWith({bool? success, String? message, List<WishListData>? data}) =>
      WishListResponse(success: success ?? this.success, message: message ?? this.message, data: data ?? this.data);
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['success'] = success;
    map['message'] = message;
    if (data != null) {
      map['data'] = data?.map((v) => v.toJson()).toList();
    }
    return map;
  }
}

class WishListData {
  WishListData({this.id, this.userId, this.productId, this.createdAt, this.product});

  WishListData.fromJson(dynamic json) {
    if (json is! Map) return;
    id = json['id']?.toString();
    userId = json['user_id']?.toString();
    productId = json['product_id']?.toString();
    createdAt = json['created_at']?.toString();
    product = json['product'] is Map ? Product.fromJson(json['product']) : null;
  }
  String? id;
  String? userId;
  String? productId;
  String? createdAt;
  Product? product;
  WishListData copyWith({String? id, String? userId, String? productId, String? createdAt, Product? product}) =>
      WishListData(
        id: id ?? this.id,
        userId: userId ?? this.userId,
        productId: productId ?? this.productId,
        createdAt: createdAt ?? this.createdAt,
        product: product ?? this.product,
      );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['id'] = id;
    map['user_id'] = userId;
    map['product_id'] = productId;
    map['created_at'] = createdAt;
    if (product != null) {
      map['product'] = product?.toJson();
    }
    return map;
  }
}

class Product {
  Product({
    this.id,
    this.name,
    this.description,
    this.price,
    this.stock,
    this.isActive,
    this.companyId,
    this.createdAt,
    this.media,
    this.colors,
    this.materials,
    this.denier,
    this.meter,
    this.packing,
    this.pis,
    this.grossWeight,
    this.netWeight,
    this.tubeSize,
    this.minQuantity,
    this.stockDetails,
    this.manufacturingTime,
  });

  Product.fromJson(dynamic json) {
    if (json is! Map) return;
    id = json['id']?.toString();
    name = json['name']?.toString();
    description = json['description']?.toString();
    price = json['price'] is num ? json['price'] as num : num.tryParse(json['price']?.toString() ?? '');
    stock = json['stock'] is num ? json['stock'] as num : num.tryParse(json['stock']?.toString() ?? '');
    isActive = json['is_active'] is bool ? json['is_active'] as bool : null;
    companyId = json['company_id']?.toString();
    createdAt = json['created_at']?.toString();
    if (json['images'] is List) {
      images = [];
      for (final v in (json['images'] as List)) {
        if (v is Map) images?.add(Media.fromJson(v));
      }
    }
    if (json['videos'] is List) {
      videos = [];
      for (final v in (json['videos'] as List)) {
        if (v is Map) videos?.add(Media.fromJson(v));
      }
    }
    if (json['media'] is List) {
      media = [];
      for (final v in (json['media'] as List)) {
        if (v is Map) media?.add(Media.fromJson(v));
      }
    }
    if (json['colors'] is List) {
      colors = [];
      for (final v in (json['colors'] as List)) {
        if (v is Map) colors?.add(Colors.fromJson(v));
      }
    }
    if (json['materials'] is List) {
      materials = [];
      for (final v in (json['materials'] as List)) {
        if (v is Map) materials?.add(Materials.fromJson(v));
      }
    }
    denier = json['denier']?.toString();
    meter = json['meter'] is num ? json['meter'] as num : num.tryParse(json['meter']?.toString() ?? '');
    packing = json['packing']?.toString();
    pis = json['pis']?.toString();
    grossWeight = json['gross_weight'] is num
        ? json['gross_weight'] as num
        : num.tryParse(json['gross_weight']?.toString() ?? '');
    netWeight = json['net_weight'] is num
        ? json['net_weight'] as num
        : num.tryParse(json['net_weight']?.toString() ?? '');
    tubeSize = json['tube_size']?.toString();
    minQuantity = json['min_quantity'] is num
        ? json['min_quantity'] as num
        : num.tryParse(json['min_quantity']?.toString() ?? '');
    stockDetails = json['stock_details']?.toString();
    manufacturingTime = json['manufacturing_time']?.toString();
  }
  String? id;
  String? name;
  String? description;
  num? price;
  num? stock;
  bool? isActive;
  String? companyId;
  String? createdAt;
  List<Media>? images;
  List<Media>? videos;
  List<Media>? media;
  List<Colors>? colors;
  List<Materials>? materials;
  String? denier;
  num? meter;
  String? packing;
  String? pis;
  num? grossWeight;
  num? netWeight;
  String? tubeSize;
  num? minQuantity;
  String? stockDetails;
  String? manufacturingTime;

  List<Media> get imageList {
    if (images != null && images!.isNotEmpty) return images!;
    return media?.where((m) => (m.mediaType ?? '').toLowerCase() == 'image').toList() ?? [];
  }

  List<Media> get videoList {
    if (videos != null && videos!.isNotEmpty) return videos!;
    return media?.where((m) => (m.mediaType ?? '').toLowerCase() == 'video').toList() ?? [];
  }

  List<Media> get sortedMedia {
    final imgs = imageList;
    final vids = videoList;
    if (imgs.isNotEmpty || vids.isNotEmpty) {
      return [...imgs, ...vids];
    }
    if (media != null && media!.isNotEmpty) {
      final imgItems = <Media>[];
      final vidItems = <Media>[];
      for (final m in media!) {
        final mType = (m.mediaType ?? '').toLowerCase();
        final url = (m.url ?? '').toLowerCase();
        final isVideo =
            mType.contains('video') ||
            url.endsWith('.mp4') ||
            url.endsWith('.mov') ||
            url.endsWith('.webm') ||
            url.endsWith('.m3u8');
        if (isVideo) {
          vidItems.add(m);
        } else {
          imgItems.add(m);
        }
      }
      return [...imgItems, ...vidItems];
    }
    return [];
  }

  Media? get primaryMedia {
    final imgs = imageList;
    if (imgs.isNotEmpty) {
      for (final m in imgs) {
        if (m.isPrimary ?? false) return m;
      }
      return imgs.first;
    }
    final sorted = sortedMedia;
    if (sorted.isNotEmpty) return sorted.first;
    return null;
  }

  String get displayThumbnailUrl {
    final pm = primaryMedia;
    return pm?.displayThumbnailUrl ?? '';
  }

  String get displayUrl {
    final pm = primaryMedia;
    return pm?.displayUrl ?? '';
  }

  Product copyWith({
    String? id,
    String? name,
    String? description,
    num? price,
    num? stock,
    bool? isActive,
    String? companyId,
    String? createdAt,
    List<Media>? media,
    List<Colors>? colors,
    List<Materials>? materials,
    String? denier,
    num? meter,
    String? packing,
    String? pis,
    num? grossWeight,
    num? netWeight,
    String? tubeSize,
    num? minQuantity,
    String? stockDetails,
    String? manufacturingTime,
  }) => Product(
    id: id ?? this.id,
    name: name ?? this.name,
    description: description ?? this.description,
    price: price ?? this.price,
    stock: stock ?? this.stock,
    isActive: isActive ?? this.isActive,
    companyId: companyId ?? this.companyId,
    createdAt: createdAt ?? this.createdAt,
    media: media ?? this.media,
    colors: colors ?? this.colors,
    materials: materials ?? this.materials,
    denier: denier ?? this.denier,
    meter: meter ?? this.meter,
    packing: packing ?? this.packing,
    pis: pis ?? this.pis,
    grossWeight: grossWeight ?? this.grossWeight,
    netWeight: netWeight ?? this.netWeight,
    tubeSize: tubeSize ?? this.tubeSize,
    minQuantity: minQuantity ?? this.minQuantity,
    stockDetails: stockDetails ?? this.stockDetails,
    manufacturingTime: manufacturingTime ?? this.manufacturingTime,
  );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['id'] = id;
    map['name'] = name;
    map['description'] = description;
    map['price'] = price;
    map['stock'] = stock;
    map['is_active'] = isActive;
    map['company_id'] = companyId;
    map['created_at'] = createdAt;
    if (media != null) {
      map['media'] = media?.map((v) => v.toJson()).toList();
    }
    if (colors != null) {
      map['colors'] = colors?.map((v) => v.toJson()).toList();
    }
    if (materials != null) {
      map['materials'] = materials?.map((v) => v.toJson()).toList();
    }
    map['denier'] = denier;
    map['meter'] = meter;
    map['packing'] = packing;
    map['pis'] = pis;
    map['gross_weight'] = grossWeight;
    map['net_weight'] = netWeight;
    map['tube_size'] = tubeSize;
    map['min_quantity'] = minQuantity;
    map['stock_details'] = stockDetails;
    map['manufacturing_time'] = manufacturingTime;
    return map;
  }
}

class Materials {
  Materials({this.id, this.name, this.description, this.isActive});

  Materials.fromJson(dynamic json) {
    if (json is! Map) return;
    id = json['id']?.toString();
    name = json['name']?.toString();
    description = json['description']?.toString();
    isActive = json['is_active'] is bool ? json['is_active'] as bool : null;
  }
  String? id;
  String? name;
  String? description;
  bool? isActive;
  Materials copyWith({String? id, String? name, String? description, bool? isActive}) => Materials(
    id: id ?? this.id,
    name: name ?? this.name,
    description: description ?? this.description,
    isActive: isActive ?? this.isActive,
  );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['id'] = id;
    map['name'] = name;
    map['description'] = description;
    map['is_active'] = isActive;
    return map;
  }
}

class Colors {
  Colors({this.id, this.name, this.hexCode, this.isActive});

  Colors.fromJson(dynamic json) {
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
  Colors copyWith({String? id, String? name, String? hexCode, bool? isActive}) => Colors(
    id: id ?? this.id,
    name: name ?? this.name,
    hexCode: hexCode ?? this.hexCode,
    isActive: isActive ?? this.isActive,
  );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['id'] = id;
    map['name'] = name;
    map['hex_code'] = hexCode;
    map['is_active'] = isActive;
    return map;
  }
}

class Media {
  Media({this.id, this.mediaType, this.url, this.thumbnailUrl, this.title, this.isPrimary, this.sortOrder});

  Media.fromJson(dynamic json) {
    if (json is! Map) return;
    id = json['id']?.toString();
    mediaType = json['media_type']?.toString();
    url = json['url']?.toString();
    thumbnailUrl = json['thumbnail_url'];
    title = json['title'];
    isPrimary = json['is_primary'] is bool ? json['is_primary'] as bool : null;
    sortOrder = json['sort_order'] is num
        ? json['sort_order'] as num
        : num.tryParse(json['sort_order']?.toString() ?? '');
  }
  String? id;
  String? mediaType;
  String? url;
  dynamic thumbnailUrl;
  dynamic title;
  bool? isPrimary;
  num? sortOrder;
  Media copyWith({
    String? id,
    String? mediaType,
    String? url,
    dynamic thumbnailUrl,
    dynamic title,
    bool? isPrimary,
    num? sortOrder,
  }) => Media(
    id: id ?? this.id,
    mediaType: mediaType ?? this.mediaType,
    url: url ?? this.url,
    thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
    title: title ?? this.title,
    isPrimary: isPrimary ?? this.isPrimary,
    sortOrder: sortOrder ?? this.sortOrder,
  );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['id'] = id;
    map['media_type'] = mediaType;
    map['url'] = url;
    map['thumbnail_url'] = thumbnailUrl;
    map['title'] = title;
    map['is_primary'] = isPrimary;
    map['sort_order'] = sortOrder;
    return map;
  }

  String? get thumbnailUrlString {
    if (thumbnailUrl is String && (thumbnailUrl as String).trim().isNotEmpty) {
      return (thumbnailUrl as String).trim();
    }
    return null;
  }

  /// Prefers WebP [thumbnailUrl] if available, otherwise falls back to full-res [url].
  String get displayThumbnailUrl {
    final thumb = thumbnailUrlString;
    if (thumb != null && thumb.isNotEmpty) return thumb;
    return (url ?? '').trim();
  }

  /// Returns full-resolution [url] or fallback thumbnail if [url] is empty.
  String get displayUrl {
    final original = (url ?? '').trim();
    if (original.isNotEmpty) return original;
    return thumbnailUrlString ?? '';
  }
}
