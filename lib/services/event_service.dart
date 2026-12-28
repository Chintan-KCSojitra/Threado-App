import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:thredo/api/dio_helper.dart';
import 'package:thredo/app_config.dart';
import 'package:thredo/model/event_request.dart';

class EventService {
  EventService._();

  /// Sends a user event (e.g. WhatsApp share, screenshot, screen view, click) to `POST /api/v1/user/events`.
  /// Runs asynchronously without throwing exceptions to ensure background event logging doesn't disrupt UI flows.
  static Future<bool> trackEvent({
    required String eventType,
    String? productId,
    String? companyId,
    String? screen,
    String? platform,
    String? referrer,
    dynamic meta,
  }) async {
    try {
      final defaultPlatform = platform ?? (Platform.isAndroid ? 'android' : (Platform.isIOS ? 'ios' : 'web'));

      final request = TrackEventRequest(
        eventType: eventType,
        productId: productId,
        companyId: companyId,
        screen: screen,
        platform: defaultPlatform,
        referrer: referrer,
        meta: meta,
      );

      final response = await DioHelper.postData(url: ApiConfig.logEventEP, data: request.toJson(), isHeader: true);

      return response.statusCode == 200 || response.statusCode == 201;
    } catch (error) {
      if (kDebugMode) debugPrint('Event delivery failed (${error.runtimeType}).');
      return false;
    }
  }
}
