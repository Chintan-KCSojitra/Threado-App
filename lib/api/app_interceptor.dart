import 'package:dio/dio.dart';
import 'package:thredo/api/dio_helper.dart';

import '../app_config.dart';
import '../res/strings.dart';
import '../utils/app_utils.dart';
import '../utils/shared_preference_util.dart';

class AppInterceptor extends Interceptor {
  @override
  Future onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    _addCommonHeaders(options);
    return handler.next(options);
  }

  void _addCommonHeaders(RequestOptions options) {
    if (options.extra.containsKey('header')) {
      if (options.extra['header'] == true) {
        options.headers[ApiConfig.authorizationTokenKey] = _getAuthorizationToken();
      }
    }
    if (options.extra.containsKey('language')) {
      options.headers[ApiConfig.acceptLanguageKey] = AppConfig.defaultLanguage;
    }
  }

  String _getAuthorizationToken() {
    return "Bearer ${SharedPreferenceUtil.getString(kPrefDeviceToken)}";
  }

  @override
  Future onResponse(Response response, ResponseInterceptorHandler handler) async {
    if (response.statusCode == 401) {
      await _handle401(options: response.requestOptions, response: response, responseHandler: handler);
      return;
    }
    return handler.next(response);
  }

  @override
  Future onError(DioException err, ErrorInterceptorHandler handler) async {
    if (_is401Error(err)) {
      await _handle401(options: err.requestOptions, error: err, errorHandler: handler);
      return;
    }
    return handler.next(err);
  }

  bool _is401Error(DioException error) {
    return (error.type == DioExceptionType.badResponse && (error.response?.statusCode == 401)) ||
        (error.type == DioExceptionType.badResponse &&
            (error.message == 'TokenExpired' || error.message == 'Authorization error'));
  }

  bool _shouldTriggerSessionExpiry(RequestOptions options) {
    final isHeader = options.extra['header'] == true;
    if (!isHeader) return false;

    final isLoggedIn = SharedPreferenceUtil.getBool(kPrefIsLogin);
    if (!isLoggedIn) return false;

    final path = options.path.toLowerCase();
    if (path.contains('user/auth/send-otp') ||
        path.contains('user/auth/verify-otp') ||
        path.contains('user/auth/resend-otp') ||
        path.contains('user/images/list')) {
      return false;
    }

    return true;
  }

  Future<void> _handle401({
    required RequestOptions options,
    Response? response,
    DioException? error,
    ResponseInterceptorHandler? responseHandler,
    ErrorInterceptorHandler? errorHandler,
  }) async {
    if (!_shouldTriggerSessionExpiry(options)) {
      if (responseHandler != null && response != null) {
        responseHandler.next(response);
      } else if (errorHandler != null && error != null) {
        errorHandler.next(error);
      }
      return;
    }

    int retryCount = (options.extra['_401RetryCount'] as int?) ?? 0;
    if (retryCount < 3) {
      retryCount++;
      options.extra['_401RetryCount'] = retryCount;

      await Future.delayed(const Duration(milliseconds: 500));
      await SharedPreferenceUtil.getInstance();

      final token = SharedPreferenceUtil.getString(kPrefDeviceToken);
      if (token.isNotEmpty) {
        options.headers[ApiConfig.authorizationTokenKey] = "Bearer $token";
      }

      try {
        final retriedResponse = await DioHelper.dio.fetch(options);
        if (retriedResponse.statusCode != 401) {
          if (responseHandler != null) {
            responseHandler.resolve(retriedResponse);
          } else if (errorHandler != null) {
            errorHandler.resolve(retriedResponse);
          }
          return;
        }
      } catch (e) {
        if (e is DioException && e.response?.statusCode != 401) {
          if (errorHandler != null) {
            errorHandler.next(e);
          } else if (responseHandler != null && e.response != null) {
            responseHandler.resolve(e.response!);
          }
          return;
        }
      }
    }

    // 3 retries failed -> trigger session expiration / logout
    _handleError();

    if (responseHandler != null && response != null) {
      responseHandler.next(response);
    } else if (errorHandler != null && error != null) {
      errorHandler.next(error);
    }
  }

  void _handleError() {
    AppUtils.instance.handleUnauthenticatedSession();
  }
}
