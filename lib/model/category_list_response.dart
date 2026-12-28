class CategoryListResponse {
  CategoryListResponse({this.success, this.message, this.data, this.pagination});

  CategoryListResponse.fromJson(dynamic json) {
    if (json is! Map) return;
    success = json['success'] is bool
        ? json['success'] as bool
        : (json['success']?.toString().toLowerCase() == 'true' ? true : null);
    message = json['message']?.toString();
    if (json['data'] is List) {
      data = [];
      for (final v in (json['data'] as List)) {
        if (v is Map) {
          data?.add(CategoryData.fromJson(v));
        }
      }
    }
    pagination = (json['pagination'] is Map) ? Pagination.fromJson(json['pagination']) : null;
  }
  bool? success;
  String? message;
  List<CategoryData>? data;
  Pagination? pagination;
  CategoryListResponse copyWith({bool? success, String? message, List<CategoryData>? data, Pagination? pagination}) =>
      CategoryListResponse(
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
    hasNext = json['has_next'] is bool
        ? json['has_next'] as bool
        : (json['has_next']?.toString().toLowerCase() == 'true' ? true : null);
    hasPrev = json['has_prev'] is bool
        ? json['has_prev'] as bool
        : (json['has_prev']?.toString().toLowerCase() == 'true' ? true : null);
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

class CategoryData {
  CategoryData({this.id, this.name, this.description, this.imageUrl, this.isActive, this.createdAt});

  CategoryData.fromJson(dynamic json) {
    if (json is! Map) return;
    id = json['id']?.toString();
    name = json['name']?.toString();
    description = json['description']?.toString();
    imageUrl = json['image_url']?.toString();
    isActive = json['is_active'] is bool ? json['is_active'] : (json['is_active']?.toString().toLowerCase() == 'true');
    createdAt = json['created_at']?.toString();
  }
  String? id;
  String? name;
  String? description;
  String? imageUrl;
  bool? isActive;
  String? createdAt;
  CategoryData copyWith({
    String? id,
    String? name,
    String? description,
    String? imageUrl,
    bool? isActive,
    String? createdAt,
  }) => CategoryData(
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
