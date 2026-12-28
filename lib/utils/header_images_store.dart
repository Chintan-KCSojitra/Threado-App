import 'package:thredo/model/header_image_response.dart';
import 'package:thredo/res/image.dart';

/// Simple in-memory store that holds the header image URLs fetched on splash.
/// Both LoginScreen and OtpVerificationScreen read from here.
class HeaderImagesStore {
  HeaderImagesStore._();

  static const _fallback = [PNGImages.imgThread1, ...headerAssets];
  static List<String> _urls = const [];
  static List<String> _display = _fallback;

  /// Populated by SplashScreen after the API call succeeds.
  static void setUrls(List<String> urls) {
    _urls = List.unmodifiable(urls.map(headerSource).whereType<String>().take(10));
    // Each repeated row must span the full 375-unit design width even when
    // filtering an invalid response leaves just one or two 132-unit tiles.
    if (_urls.isEmpty) {
      _display = _fallback;
    } else if (_urls.length < 3) {
      _display = List.unmodifiable([..._urls, ...headerAssets.take(3 - _urls.length)]);
    } else {
      _display = _urls;
    }
  }

  /// Returns the fetched URLs, or an empty list if not yet loaded.
  static List<String> get urls => _urls;

  static bool get hasData => _urls.isNotEmpty;

  // Preserve the original six artwork positions when the network fails.
  static List<String> get displayImages => _display;
}
