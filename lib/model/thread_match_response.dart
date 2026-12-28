import '../utils/numeric_value.dart';
import 'product_list_response.dart';

class ThreadMatchResponse {
  ThreadMatchResponse({this.success, this.message, this.products, this.matches, this.detectedColor});

  ThreadMatchResponse.fromJson(dynamic json) {
    if (json is! Map) return;
    success = json['success'] is bool ? json['success'] as bool : null;
    message = json['message']?.toString();

    final dataJson = json['data'];
    if (dataJson is List) {
      // Legacy / default include_scores=false response format
      products = [];
      for (final v in dataJson) {
        if (v is Map) products?.add(ProductListData.fromJson(v));
      }
    } else if (dataJson is Map) {
      // Extended include_scores=true response format
      if (dataJson['products'] is List) {
        products = [];
        for (final v in (dataJson['products'] as List)) {
          if (v is Map) products?.add(ProductListData.fromJson(v));
        }
      }
      if (dataJson['matches'] is List) {
        matches = [];
        for (final v in (dataJson['matches'] as List)) {
          if (v is Map) matches?.add(MatchScore.fromJson(v));
        }
      }
      detectedColor = dataJson['detected_color'] is Map ? DetectedColor.fromJson(dataJson['detected_color']) : null;
    }
  }

  bool? success;
  String? message;
  List<ProductListData>? products;
  List<MatchScore>? matches;
  DetectedColor? detectedColor;
}

class MatchScore {
  MatchScore({this.productId, this.score, this.confidencePct});

  MatchScore.fromJson(dynamic json) {
    if (json is! Map) return;
    productId = json['product_id']?.toString();
    score = finiteNumber(json['score']);
    confidencePct = finiteNumber(json['confidence_pct'], min: 0, max: 100);
  }

  String? productId;
  num? score;
  num? confidencePct;

  int? get displayConfidence => finiteNumber(confidencePct, min: 0, max: 100)?.round();
}

class DetectedColor {
  DetectedColor({this.colors, this.primaryHex, this.colorFamily, this.isMulticolor});

  DetectedColor.fromJson(dynamic json) {
    if (json is! Map) return;
    primaryHex = json['primary_hex'] is String ? json['primary_hex'] as String : null;
    colorFamily = json['color_family']?.toString();
    isMulticolor = json['is_multicolor'] is bool ? json['is_multicolor'] as bool : null;
    if (json['colors'] is List) {
      colors = [];
      for (final v in (json['colors'] as List)) {
        if (v is Map) colors?.add(DetectedColorItem.fromJson(v));
      }
    }
  }

  List<DetectedColorItem>? colors;
  String? primaryHex;
  String? colorFamily;
  bool? isMulticolor;
}

class DetectedColorItem {
  DetectedColorItem({this.hex, this.weight, this.colorFamily});

  DetectedColorItem.fromJson(dynamic json) {
    if (json is! Map) return;
    hex = json['hex']?.toString();
    weight = finiteNumber(json['weight']);
    colorFamily = json['color_family']?.toString();
  }

  String? hex;
  num? weight;
  String? colorFamily;
}
