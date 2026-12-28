import 'dart:convert';

LoginResponse loginResponseFromJson(String str) => LoginResponse.fromJson(json.decode(str));
String loginResponseToJson(LoginResponse data) => json.encode(data.toJson());

class LoginResponse {
  LoginResponse({this.success, this.message, this.data});

  LoginResponse.fromJson(dynamic json) {
    if (json is! Map) return;
    success = json['success'] is bool ? json['success'] as bool : null;
    message = json['message']?.toString();
    data = json['data'] is Map ? LoginData.fromJson(json['data']) : null;
  }
  // Both dispatch paths require an explicit positive acknowledgement.
  // A human-readable message can also describe a rejection.
  static bool otpSent(int? status, dynamic body) =>
      (status == 200 || status == 201) && body is Map && body['success'] == true;

  static const otpThrottled = 'Please wait before requesting another OTP.';

  bool? success;
  String? message;
  LoginData? data;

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

LoginData dataFromJson(String str) => LoginData.fromJson(json.decode(str));
String dataToJson(LoginData data) => json.encode(data.toJson());

class LoginData {
  LoginData({this.accessToken, this.tokenType, this.userId, this.role, this.phone});

  LoginData.fromJson(dynamic json) {
    if (json is! Map) return;
    final token = json['access_token'];
    final type = json['token_type'];
    final id = json['user_id'];
    final rawPhone = json['phone'];
    accessToken = token is String ? token.trim() : null;
    tokenType = type == null ? null : (type is String ? type.trim() : '');
    userId = id is String || id is int ? id.toString().trim() : null;
    role = json['role'] is String ? json['role'] as String : null;
    phone = rawPhone is String || rawPhone is int ? rawPhone.toString().trim() : null;
  }
  String? accessToken;
  String? tokenType;
  String? userId;
  String? role;
  String? phone;

  bool get hasUsableSession {
    final token = accessToken;
    final id = userId;
    return token != null &&
        id != null &&
        RegExp(r'^[\x21-\x7E]+$').hasMatch(token) &&
        !_isPlaceholder(token) &&
        !_isPlaceholder(id) &&
        !RegExp(r'[\s\x00-\x1f\x7f]').hasMatch(id) &&
        (tokenType == null || tokenType?.toLowerCase() == 'bearer');
  }

  static bool _isPlaceholder(String value) => const {'', 'null', 'undefined'}.contains(value.toLowerCase());

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    map['access_token'] = accessToken;
    map['token_type'] = tokenType;
    map['user_id'] = userId;
    map['role'] = role;
    map['phone'] = phone;
    return map;
  }
}
