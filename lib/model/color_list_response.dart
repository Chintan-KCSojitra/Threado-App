class ColorListResponse {
  ColorListResponse({this.success, this.message, this.data});

  ColorListResponse.fromJson(dynamic json) {
    if (json is! Map) return;
    success = json['success'] is bool ? json['success'] as bool : null;
    message = json['message']?.toString();
    if (json['data'] is List) {
      data = [];
      for (final v in (json['data'] as List)) {
        if (v is Map) {
          data?.add(ColorListData.fromJson(v));
        }
      }
    }
  }
  bool? success;
  String? message;
  List<ColorListData>? data;
  ColorListResponse copyWith({bool? success, String? message, List<ColorListData>? data}) =>
      ColorListResponse(success: success ?? this.success, message: message ?? this.message, data: data ?? this.data);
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

class ColorListData {
  ColorListData({this.id, this.name, this.hexCode, this.isActive});

  ColorListData.fromJson(dynamic json) {
    if (json is! Map) return;
    id = json['id']?.toString();
    name = json['name']?.toString();
    final hex = json['hex_code'];
    hexCode = hex is String ? hex.trim() : null;
    isActive = json['is_active'] is bool ? json['is_active'] as bool : null;
  }
  String? id;
  String? name;
  String? hexCode;
  bool? isActive;
  ColorListData copyWith({String? id, String? name, String? hexCode, bool? isActive}) => ColorListData(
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
