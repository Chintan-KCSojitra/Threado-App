import 'package:thredo/model/product_list_response.dart';
import 'package:thredo/model/thread_match_response.dart';

abstract class ThreadMatchState {}

class ThreadMatchStateData extends ThreadMatchState {
  ThreadMatchStateData({
    this.pickedImagePath,
    this.products = const [],
    this.matches = const [],
    this.detectedColor,
    this.isScanning = false,
    this.hasResult = false,
    this.errorMessage,
  });

  final String? pickedImagePath;
  final List<ProductListData> products;
  final List<MatchScore> matches;
  final DetectedColor? detectedColor;
  final bool isScanning;
  final bool hasResult;
  final String? errorMessage;

  Map<String, MatchScore> get matchScoresMap {
    final map = <String, MatchScore>{};
    for (final m in matches) {
      if (m.productId != null) map[m.productId!] = m;
    }
    return map;
  }

  ThreadMatchStateData copyWith({
    String? pickedImagePath,
    List<ProductListData>? products,
    List<MatchScore>? matches,
    DetectedColor? detectedColor,
    bool? isScanning,
    bool? hasResult,
    String? errorMessage,
    bool clearErrorMessage = false,
    bool clearImage = false,
    bool clearDetectedColor = false,
  }) {
    return ThreadMatchStateData(
      pickedImagePath: clearImage ? null : (pickedImagePath ?? this.pickedImagePath),
      products: products ?? this.products,
      matches: matches ?? this.matches,
      detectedColor: clearDetectedColor ? null : (detectedColor ?? this.detectedColor),
      isScanning: isScanning ?? this.isScanning,
      hasResult: hasResult ?? this.hasResult,
      errorMessage: clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class ThreadMatchInitialState extends ThreadMatchStateData {}
