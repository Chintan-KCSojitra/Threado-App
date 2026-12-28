import 'package:thredo/utils/web_uri.dart';

class ProductListResponse {
  ProductListResponse({this.success, this.message, this.data, this.pagination});

  ProductListResponse.fromJson(dynamic json) {
    if (json is! Map) return;
    success = json['success'] is bool ? json['success'] as bool : null;
    message = json['message']?.toString();
    if (json['data'] is List) {
      data = [];
      for (final v in (json['data'] as List)) {
        if (v is Map) {
          data?.add(ProductListData.fromJson(v));
        }
      }
    }
    pagination = (json['pagination'] is Map) ? Pagination.fromJson(json['pagination']) : null;
  }
  bool? success;
  String? message;
  List<ProductListData>? data;
  Pagination? pagination;
  ProductListResponse copyWith({bool? success, String? message, List<ProductListData>? data, Pagination? pagination}) =>
      ProductListResponse(
        success: success ?? this.success,
        message: message ?? this.message,
        data: data ?? this.data,
        pagination: pagination ?? this.pagination,
      );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['success'] = success;
    map['message'] = message;
    if (data != null) {
      map['data'] = data?.map((v) => v.toJson()).toList();
    }
    if (pagination != null) {
      map['pagination'] = pagination?.toJson();
    }
    return map;
  }
}

class Pagination {
  Pagination({this.page, this.perPage, this.total, this.totalPages, this.hasNext, this.hasPrev});

  Pagination.fromJson(dynamic json) {
    if (json is! Map) return;
    page = json['page'] is num ? json['page'] as num : num.tryParse(json['page']?.toString() ?? '');
    perPage = json['per_page'] is num ? json['per_page'] as num : num.tryParse(json['per_page']?.toString() ?? '');
    total = json['total'] is num ? json['total'] as num : num.tryParse(json['total']?.toString() ?? '');
    totalPages = json['total_pages'] is num
        ? json['total_pages'] as num
        : num.tryParse(json['total_pages']?.toString() ?? '');
    hasNext = json['has_next'] is bool ? json['has_next'] as bool : null;
    hasPrev = json['has_prev'] is bool ? json['has_prev'] as bool : null;
  }
  num? page;
  num? perPage;
  num? total;
  num? totalPages;
  bool? hasNext;
  bool? hasPrev;
  Pagination copyWith({num? page, num? perPage, num? total, num? totalPages, bool? hasNext, bool? hasPrev}) =>
      Pagination(
        page: page ?? this.page,
        perPage: perPage ?? this.perPage,
        total: total ?? this.total,
        totalPages: totalPages ?? this.totalPages,
        hasNext: hasNext ?? this.hasNext,
        hasPrev: hasPrev ?? this.hasPrev,
      );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['page'] = page;
    map['per_page'] = perPage;
    map['total'] = total;
    map['total_pages'] = totalPages;
    map['has_next'] = hasNext;
    map['has_prev'] = hasPrev;
    return map;
  }
}

class ProductListData {
  ProductListData({
    this.id,
    this.name,
    this.description,
    this.price,
    this.stock,
    this.isActive,
    this.companyId,
    this.categoryId,
    this.category,
    this.company,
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

  ProductListData.fromJson(dynamic json) {
    if (json is! Map) return;
    id = json['id']?.toString();
    name = json['name']?.toString();
    description = json['description']?.toString();
    price = json['price'] is num
        ? json['price']
        : (json['price'] != null ? num.tryParse(json['price'].toString()) : null);
    stock = json['stock'] is num
        ? json['stock']
        : (json['stock'] != null ? num.tryParse(json['stock'].toString()) : null);
    isActive = json['is_active'] is bool ? json['is_active'] : (json['is_active']?.toString().toLowerCase() == 'true');
    companyId = json['company_id']?.toString();
    categoryId = json['category_id']?.toString();
    category = json['category'] is Map ? Category.fromJson(json['category']) : null;
    company = json['company'] is Map ? Company.fromJson(json['company']) : null;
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
    meter = json['meter'] is num
        ? json['meter']
        : (json['meter'] != null ? num.tryParse(json['meter'].toString()) : null);
    packing = json['packing']?.toString();
    pis = json['pis']?.toString();
    grossWeight = json['gross_weight'] is num
        ? json['gross_weight']
        : (json['gross_weight'] != null ? num.tryParse(json['gross_weight'].toString()) : null);
    netWeight = json['net_weight'] is num
        ? json['net_weight']
        : (json['net_weight'] != null ? num.tryParse(json['net_weight'].toString()) : null);
    tubeSize = json['tube_size']?.toString();
    minQuantity = json['min_quantity'] is num
        ? json['min_quantity']
        : (json['min_quantity'] != null ? num.tryParse(json['min_quantity'].toString()) : null);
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
  String? categoryId;
  Category? category;
  Company? company;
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

  ProductListData copyWith({
    String? id,
    String? name,
    String? description,
    num? price,
    num? stock,
    bool? isActive,
    String? companyId,
    String? categoryId,
    Category? category,
    Company? company,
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
  }) => ProductListData(
    id: id ?? this.id,
    name: name ?? this.name,
    description: description ?? this.description,
    price: price ?? this.price,
    stock: stock ?? this.stock,
    isActive: isActive ?? this.isActive,
    companyId: companyId ?? this.companyId,
    categoryId: categoryId ?? this.categoryId,
    category: category ?? this.category,
    company: company ?? this.company,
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
    map['category_id'] = categoryId;
    if (category != null) {
      map['category'] = category?.toJson();
    }
    if (company != null) {
      map['company'] = company?.toJson();
    }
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

class Company {
  Company({
    this.id,
    this.name,
    this.description,
    this.logoUrl,
    this.bannerUrl,
    this.address,
    this.city,
    this.state,
    this.country,
    this.pincode,
    this.email,
    this.phone,
    this.website,
    this.isActive,
    this.instagramUrl,
    this.facebookUrl,
    this.twitterUrl,
    this.youtubeUrl,
    this.linkedinUrl,
    this.whatsappNumber,
    this.createdAt,
  });

  Company.fromJson(dynamic json) {
    if (json is! Map) return;
    id = json['id']?.toString();
    name = json['name']?.toString();
    description = json['description']?.toString();
    logoUrl = json['logo_url']?.toString();
    bannerUrl = json['banner_url']?.toString();
    address = json['address']?.toString();
    city = json['city']?.toString();
    state = json['state']?.toString();
    country = json['country']?.toString();
    pincode = json['pincode']?.toString();
    email = json['email']?.toString();
    phone = json['phone']?.toString();
    website = supplierLink(json['website']);
    isActive = json['is_active'] is bool ? json['is_active'] as bool : null;
    instagramUrl = supplierLink(json['instagram_url']);
    facebookUrl = supplierLink(json['facebook_url']);
    twitterUrl = supplierLink(json['twitter_url']);
    youtubeUrl = supplierLink(json['youtube_url']);
    linkedinUrl = supplierLink(json['linkedin_url']);
    whatsappNumber = json['whatsapp_number']?.toString();
    createdAt = json['created_at']?.toString();
  }
  String? id;
  String? name;
  String? description;
  String? logoUrl;
  String? bannerUrl;
  String? address;
  String? city;
  String? state;
  String? country;
  String? pincode;
  String? email;
  String? phone;
  String? website;
  bool? isActive;
  String? instagramUrl;
  String? facebookUrl;
  String? twitterUrl;
  String? youtubeUrl;
  String? linkedinUrl;
  String? whatsappNumber;
  String? createdAt;
  Company copyWith({
    String? id,
    String? name,
    String? description,
    String? logoUrl,
    String? bannerUrl,
    String? address,
    String? city,
    String? state,
    String? country,
    String? pincode,
    String? email,
    String? phone,
    String? website,
    bool? isActive,
    String? instagramUrl,
    String? facebookUrl,
    String? twitterUrl,
    String? youtubeUrl,
    String? linkedinUrl,
    String? whatsappNumber,
    String? createdAt,
  }) => Company(
    id: id ?? this.id,
    name: name ?? this.name,
    description: description ?? this.description,
    logoUrl: logoUrl ?? this.logoUrl,
    bannerUrl: bannerUrl ?? this.bannerUrl,
    address: address ?? this.address,
    city: city ?? this.city,
    state: state ?? this.state,
    country: country ?? this.country,
    pincode: pincode ?? this.pincode,
    email: email ?? this.email,
    phone: phone ?? this.phone,
    website: website ?? this.website,
    isActive: isActive ?? this.isActive,
    instagramUrl: instagramUrl ?? this.instagramUrl,
    facebookUrl: facebookUrl ?? this.facebookUrl,
    twitterUrl: twitterUrl ?? this.twitterUrl,
    youtubeUrl: youtubeUrl ?? this.youtubeUrl,
    linkedinUrl: linkedinUrl ?? this.linkedinUrl,
    whatsappNumber: whatsappNumber ?? this.whatsappNumber,
    createdAt: createdAt ?? this.createdAt,
  );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['id'] = id;
    map['name'] = name;
    map['description'] = description;
    map['logo_url'] = logoUrl;
    map['banner_url'] = bannerUrl;
    map['address'] = address;
    map['city'] = city;
    map['state'] = state;
    map['country'] = country;
    map['pincode'] = pincode;
    map['email'] = email;
    map['phone'] = phone;
    map['website'] = website;
    map['is_active'] = isActive;
    map['instagram_url'] = instagramUrl;
    map['facebook_url'] = facebookUrl;
    map['twitter_url'] = twitterUrl;
    map['youtube_url'] = youtubeUrl;
    map['linkedin_url'] = linkedinUrl;
    map['whatsapp_number'] = whatsappNumber;
    map['created_at'] = createdAt;
    return map;
  }
}

class Category {
  Category({this.id, this.name, this.description, this.imageUrl, this.isActive, this.createdAt});

  Category.fromJson(dynamic json) {
    if (json is! Map) return;
    id = json['id']?.toString();
    name = json['name']?.toString();
    description = json['description']?.toString();
    imageUrl = json['image_url']?.toString();
    isActive = json['is_active'] is bool ? json['is_active'] as bool : null;
    createdAt = json['created_at']?.toString();
  }
  String? id;
  String? name;
  String? description;
  String? imageUrl;
  bool? isActive;
  String? createdAt;
  Category copyWith({
    String? id,
    String? name,
    String? description,
    String? imageUrl,
    bool? isActive,
    String? createdAt,
  }) => Category(
    id: id ?? this.id,
    name: name ?? this.name,
    description: description ?? this.description,
    imageUrl: imageUrl ?? this.imageUrl,
    isActive: isActive ?? this.isActive,
    createdAt: createdAt ?? this.createdAt,
  );
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['id'] = id;
    map['name'] = name;
    map['description'] = description;
    map['image_url'] = imageUrl;
    map['is_active'] = isActive;
    map['created_at'] = createdAt;
    return map;
  }
}
