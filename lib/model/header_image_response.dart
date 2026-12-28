import 'package:thredo/res/image.dart';
import 'package:thredo/utils/web_uri.dart';

const headerAssets = {
  PNGImages.imgThread1,
  PNGImages.imgThread3,
  PNGImages.imgThread4,
  PNGImages.imgThread5,
  PNGImages.imgThread6,
};

String? headerSource(Object? raw) {
  if (raw is! String) return null;
  final value = raw.trim();
  return headerAssets.contains(value) ? value : webUri(value)?.toString();
}

class HeaderImageResponse {
  HeaderImageResponse({this.success, this.message, this.data});

  HeaderImageResponse.fromJson(dynamic json) {
    if (json is! Map) return;
    success = json['success'] is bool ? json['success'] as bool : null;
    message = json['message']?.toString();
    if (json['data'] is List && (!json.containsKey('success') || success == true)) {
      data = (json['data'] as List).map(headerSource).whereType<String>().take(10).toList();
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
