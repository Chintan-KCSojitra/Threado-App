import 'package:thredo/model/company_list_response.dart';

class CompanyReviewsResponse {
  CompanyReviewsResponse({this.success, this.message, this.data, this.pagination});

  CompanyReviewsResponse.fromJson(dynamic json) {
    if (json is! Map) return;
    success = json['success'] is bool ? json['success'] as bool : null;
    message = json['message']?.toString();
    if (json['data'] is List) {
      data = [];
      for (final v in (json['data'] as List)) {
        if (v is Map) {
          data?.add(CompanyReview.fromJson(v));
        }
      }
    }
    pagination = json['pagination'] is Map ? Pagination.fromJson(json['pagination']) : null;
  }

  bool? success;
  String? message;
  List<CompanyReview>? data;
  Pagination? pagination;
}
