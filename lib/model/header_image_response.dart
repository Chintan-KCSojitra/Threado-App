class HeaderImageResponse {
  HeaderImageResponse({this.success, this.message, this.data});

  HeaderImageResponse.fromJson(dynamic json) {
    if (json is! Map) return;
    success = json['success'] as bool?;
    message = json['message']?.toString();
    if (json['data'] is List) {
      data = (json['data'] as List).map((v) => v.toString()).toList();
    } else {
      data = [];
    }
  }
  bool? success;
  String? message;
  List<String>? data;
  HeaderImageResponse copyWith({bool? success, String? message, List<String>? data}) =>
      HeaderImageResponse(success: success ?? this.success, message: message ?? this.message, data: data ?? this.data);
  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['success'] = success;
    map['message'] = message;
    map['data'] = data;
    return map;
  }
}
