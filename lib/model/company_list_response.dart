import '../utils/numeric_value.dart';
import '../utils/web_uri.dart';
import 'list_page.dart';
import 'shade_card_response.dart';

export 'shade_card_response.dart';

class CompanyListResponse {
  CompanyListResponse({this.success, this.message, this.data, this.pagination});

  CompanyListResponse.fromJson(dynamic json) {
    if (json is! Map) return;
    success = json['success'] is bool
        ? json['success'] as bool
        : (json['success']?.toString().toLowerCase() == 'true'
              ? true
              : (json['success']?.toString().toLowerCase() == 'false' ? false : null));
    message = json['message']?.toString();
    if (json['data'] is List) {
      data = [];
      for (final v in (json['data'] as List)) {
        if (v is Map) {
          data?.add(CompanyListData.fromJson(v));
        }
      }
    }
    pagination = (json['pagination'] is Map) ? Pagination.fromJson(json['pagination']) : null;
  }
  bool? success;
  String? message;
  List<CompanyListData>? data;
  Pagination? pagination;
  CompanyListResponse copyWith({bool? success, String? message, List<CompanyListData>? data, Pagination? pagination}) =>
      CompanyListResponse(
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
        : (json['has_next']?.toString().toLowerCase() == 'true'
              ? true
              : (json['has_next']?.toString().toLowerCase() == 'false' ? false : null));
    hasPrev = json['has_prev'] is bool
        ? json['has_prev'] as bool
        : (json['has_prev']?.toString().toLowerCase() == 'true'
              ? true
              : (json['has_prev']?.toString().toLowerCase() == 'false' ? false : null));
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

class CompanyListData {
  CompanyListData({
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
    this.shadeCardEnabled,
    this.shadeCards,
    this.shadeCardGroups,
    this.averageRating,
    this.reviewCount,
    this.userReview,
    this.reviews,
    this.createdAt,
  });

  CompanyListData.fromJson(dynamic json) {
    if (json is! Map) return;
    id = recordId(json['id']);
    name = json['name']?.toString();
    description = json['description']?.toString();
    logoUrl = json['logo_url']?.toString();
    bannerUrl = json['banner_url'];
    address = json['address']?.toString();
    city = json['city']?.toString();
    state = json['state']?.toString();
    country = json['country']?.toString();
    pincode = json['pincode']?.toString();
    email = json['email']?.toString();
    phone = json['phone']?.toString();
    website = supplierLink(json['website']);
    isActive = json['is_active'] is bool
        ? json['is_active'] as bool
        : (json['is_active']?.toString().toLowerCase() == 'true'
              ? true
              : (json['is_active']?.toString().toLowerCase() == 'false' ? false : null));
    instagramUrl = supplierLink(json['instagram_url']);
    facebookUrl = supplierLink(json['facebook_url']);
    twitterUrl = supplierLink(json['twitter_url']);
    youtubeUrl = supplierLink(json['youtube_url']);
    linkedinUrl = supplierLink(json['linkedin_url']);
    whatsappNumber = json['whatsapp_number']?.toString();
    shadeCardEnabled = json['shade_card_enabled'] is bool
        ? json['shade_card_enabled'] as bool
        : (json['shade_card_enabled']?.toString().toLowerCase() == 'true'
              ? true
              : (json['shade_card_enabled']?.toString().toLowerCase() == 'false' ? false : null));
    if (json['shade_cards'] is List) {
      shadeCards = [];
      for (final v in (json['shade_cards'] as List)) {
        if (v is Map) {
          shadeCards?.add(ShadeCards.fromJson(v));
        }
      }
    }
    if (json['shade_card_groups'] is List) {
      shadeCardGroups = [];
      for (final v in (json['shade_card_groups'] as List)) {
        if (v is Map) {
          shadeCardGroups?.add(CompanyShadeCardGroup.fromJson(v));
        }
      }
    }
    averageRating = finiteNumber(json['average_rating'], min: 0, max: 5);
    reviewCount = nonNegativeCount(json['review_count']);
    userReview = json['user_review'] is Map ? CompanyReview.fromJson(json['user_review']) : null;
    if (json['reviews'] is List) {
      reviews = [];
      for (final v in (json['reviews'] as List)) {
        if (v is Map) {
          reviews?.add(CompanyReview.fromJson(v));
        }
      }
    }
    createdAt = json['created_at']?.toString();
  }
  String? id;
  String? name;
  String? description;
  String? logoUrl;
  dynamic bannerUrl;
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
  bool? shadeCardEnabled;
  List<ShadeCards>? shadeCards;
  List<CompanyShadeCardGroup>? shadeCardGroups;
  num? averageRating;
  num? reviewCount;

  num? get displayRating => finiteNumber(averageRating, min: 0, max: 5);
  int? get displayReviewCount => nonNegativeCount(reviewCount);
  CompanyReview? userReview;
  List<CompanyReview>? reviews;
  String? createdAt;

  bool get canOpenShadeCards => shadeCardEnabled == true && recordId(id) != null;

  bool get hasUserReviewed => userReview != null;

  List<CompanyReview> get sortedReviews {
    final list = List<CompanyReview>.from(reviews ?? const []);
    list.sort((a, b) {
      final aDate = DateTime.tryParse(a.createdAt ?? '') ?? DateTime(1970);
      final bDate = DateTime.tryParse(b.createdAt ?? '') ?? DateTime(1970);
      return bDate.compareTo(aDate);
    });
    return list;
  }

  CompanyListData copyWith({
    String? id,
    String? name,
    String? description,
    String? logoUrl,
    dynamic bannerUrl,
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
    bool? shadeCardEnabled,
    List<ShadeCards>? shadeCards,
    List<CompanyShadeCardGroup>? shadeCardGroups,
    num? averageRating,
    num? reviewCount,
    CompanyReview? userReview,
    List<CompanyReview>? reviews,
    String? createdAt,
  }) => CompanyListData(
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
    shadeCardEnabled: shadeCardEnabled ?? this.shadeCardEnabled,
    shadeCards: shadeCards ?? this.shadeCards,
    shadeCardGroups: shadeCardGroups ?? this.shadeCardGroups,
    averageRating: averageRating ?? this.averageRating,
    reviewCount: reviewCount ?? this.reviewCount,
    userReview: userReview ?? this.userReview,
    reviews: reviews ?? this.reviews,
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
    map['shade_card_enabled'] = shadeCardEnabled;
    if (shadeCards != null) {
      map['shade_cards'] = shadeCards?.map((v) => v.toJson()).toList();
    }
    if (shadeCardGroups != null) {
      map['shade_card_groups'] = shadeCardGroups?.map((v) => v.toJson()).toList();
    }
    map['average_rating'] = averageRating;
    map['review_count'] = reviewCount;
    if (userReview != null) {
      map['user_review'] = userReview!.toJson();
    }
    if (reviews != null) {
      map['reviews'] = reviews?.map((v) => v.toJson()).toList();
    }
    map['created_at'] = createdAt;
    return map;
  }
}

class CompanyReview {
  CompanyReview({
    this.id,
    this.companyId,
    this.userId,
    this.rating,
    this.reviewText,
    this.isApproved,
    this.helpfulCount,
    this.createdAt,
    this.updatedAt,
    this.user,
  });

  CompanyReview.fromJson(dynamic json) {
    if (json is! Map) return;
    id = json['id']?.toString();
    companyId = json['company_id']?.toString();
    userId = json['user_id']?.toString();
    rating = finiteNumber(json['rating'], min: 1, max: 5);
    reviewText = json['review_text']?.toString();
    isApproved = json['is_approved'] is bool ? json['is_approved'] as bool : null;
    helpfulCount = nonNegativeCount(json['helpful_count']);
    createdAt = json['created_at']?.toString();
    updatedAt = json['updated_at']?.toString();
    user = json['user'] is Map ? ReviewUser.fromJson(json['user']) : null;
  }

  String? id;
  String? companyId;
  String? userId;
  num? rating;

  num? get displayRating => finiteNumber(rating, min: 1, max: 5);
  String? reviewText;
  bool? isApproved;
  num? helpfulCount;
  String? createdAt;
  String? updatedAt;
  ReviewUser? user;

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['id'] = id;
    map['company_id'] = companyId;
    map['user_id'] = userId;
    map['rating'] = rating;
    map['review_text'] = reviewText;
    map['is_approved'] = isApproved;
    map['helpful_count'] = helpfulCount;
    map['created_at'] = createdAt;
    map['updated_at'] = updatedAt;
    if (user != null) {
      map['user'] = user!.toJson();
    }
    return map;
  }
}

class ReviewUser {
  ReviewUser({this.id, String? name}) : name = _publicLabel(name);

  ReviewUser.fromJson(dynamic json)
    : id = json is Map ? json['id']?.toString() : null,
      name = json is Map ? _publicLabel(json['name']) : null;

  final String? id;
  final String? name;

  // The same public projection is used for compact and expanded reviews.
  // Do not retain contact fields or substitute them for an absent alias.
  static String? _publicLabel(dynamic value) {
    if (value is! String) return null;
    final label = value.trim();
    if (label.isEmpty || label.contains('@') || RegExp(r'\p{Nd}', unicode: true).allMatches(label).length >= 7) {
      return null;
    }
    return label;
  }

  String? get displayName => name;

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
}
