import 'package:flutter/foundation.dart';
import 'package:thredo/services/event_service.dart';
import 'package:thredo/utils/shared_preference_util.dart';
import 'package:url_launcher/url_launcher.dart';

class WhatsappUtils {
  /// Normalizes a phone number for WhatsApp (removes non-digits, adds 91 if 10-digit).
  static String normalizePhoneNumber(String? rawNumber) {
    final number = (rawNumber ?? '').trim();
    if (number.isEmpty) return '';

    // Remove spaces, -, (), + and any other non-digit characters
    var digits = number.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return '';

    // Convert 10-digit number to international format with country code 91
    if (digits.length == 10) {
      digits = '91$digits';
    } else if (digits.length == 11 && digits.startsWith('0')) {
      digits = '91${digits.substring(1)}';
    }

    if (digits.length < 7 || digits.length > 15) {
      return '';
    }

    return digits;
  }

  /// Builds a standard product inquiry message.
  static String buildInquiryMessage({
    required String productName,
    required String companyName,
    required String productId,
  }) {
    return '''Hello,

I am interested in:

Product:
${productName.trim()}

Company:
${companyName.trim()}

Product ID:
${productId.trim()}

Please share:

• Price
• MOQ
• Delivery Time
• Available Colors
• Stock Availability

Thank you.
Sent via Threado''';
  }

  /// Launches WhatsApp with a specific phone number and optional message.
  /// Tries installed handlers and web fallbacks on Android and iOS.
  static Future<bool> launchWhatsApp({
    required String phoneNumber,
    String? message,
    String? productId,
    String? companyId,
    String? screen,
    dynamic meta,
  }) async {
    final generation = SharedPreferenceUtil.generation;
    final normalizedNumber = normalizePhoneNumber(phoneNumber);
    if (normalizedNumber.isEmpty) {
      if (kDebugMode) debugPrint('WhatsApp destination unavailable.');
      return false;
    }

    final encodedMessage = message != null ? Uri.encodeComponent(message) : '';

    final uris = [
      Uri.parse('whatsapp://send?phone=$normalizedNumber&text=$encodedMessage'),
      Uri.parse('https://wa.me/$normalizedNumber?text=$encodedMessage'),
      Uri.parse('https://api.whatsapp.com/send?phone=$normalizedNumber&text=$encodedMessage'),
    ];

    bool launchedSuccess = false;
    for (final uri in uris) {
      if (generation != SharedPreferenceUtil.generation) return false;
      try {
        if (await canLaunchUrl(uri)) {
          if (generation != SharedPreferenceUtil.generation) return false;
          final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
          if (launched) {
            launchedSuccess = true;
            break;
          }
        }
      } catch (e) {
        if (kDebugMode) debugPrint('WhatsApp handler check failed (${e.runtimeType}).');
      }

      if (generation != SharedPreferenceUtil.generation) return false;
      // Direct launch fallback without canLaunchUrl check (handles OS intent filters)
      try {
        final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
        if (launched) {
          launchedSuccess = true;
          break;
        }
      } catch (e) {
        if (kDebugMode) debugPrint('WhatsApp launch failed (${e.runtimeType}).');
      }
    }

    if (launchedSuccess && generation == SharedPreferenceUtil.generation) {
      EventService.trackEvent(
        eventType: 'whatsapp_share',
        productId: productId,
        companyId: companyId,
        screen: screen ?? 'product_detail',
        platform: 'whatsapp',
        meta: meta,
      );
    }

    return launchedSuccess;
  }

  /// Opens WhatsApp with the approved inquiry text. The current URL launcher
  /// cannot attach media, so this method does not claim to send an image.
  static Future<bool> shareProductInquiryToWhatsApp({
    required String phoneNumber,
    required String message,
    String? productId,
    String? companyId,
    String? screen,
  }) {
    return launchWhatsApp(
      phoneNumber: phoneNumber,
      message: message,
      productId: productId,
      companyId: companyId,
      screen: screen,
    );
  }

  /// Returns the first candidate that can be normalized as a WhatsApp number.
  static String? firstUsablePhoneNumber(Iterable<String?> candidates) {
    for (final candidate in candidates) {
      if (normalizePhoneNumber(candidate).isNotEmpty) return candidate;
    }
    return null;
  }
}
