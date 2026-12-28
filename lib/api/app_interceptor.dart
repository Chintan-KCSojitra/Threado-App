import 'package:dio/dio.dart';

import '../app_config.dart';
import '../utils/app_utils.dart';
import '../utils/shared_preference_util.dart';

/// Authorization is fixed when the operation starts, before Dio queues it.
/// No refresh contract exists, so a challenge is terminal, including for uploads.
class AppInterceptor extends Interceptor {
  static const generationKey = 'threado.requestGeneration';

  static bool _stale(RequestOptions options) {
    final generation = options.extra[generationKey];
    return generation != null && generation != SharedPreferenceUtil.generation;
  }

  static DioException cancelled(RequestOptions options) =>
      DioException.requestCancelled(requestOptions: options, reason: 'Session changed');

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (_stale(options) ||
        (options.extra['header'] == true &&
            (!SharedPreferenceUtil.isAuthenticated ||
                options.extra[generationKey] == null ||
                !options.headers.containsKey(ApiConfig.authorizationTokenKey)))) {
      handler.reject(cancelled(options));
      return;
    }
    handler.next(options);
  }

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    final options = response.requestOptions;
    if (_stale(options)) {
      handler.reject(cancelled(options));
      return;
    }
    handler.next(response);
    if (response.statusCode == 401) _expireIfProtected(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final options = err.requestOptions;
    if (_stale(options)) {
      handler.next(cancelled(options));
      return;
    }
    handler.next(err);
    if (err.response?.statusCode == 401) _expireIfProtected(options);
  }

  void _expireIfProtected(RequestOptions options) {
    final generation = options.extra[generationKey];
    if (options.extra['header'] != true || generation is! int || _stale(options)) return;
    final path = options.path.split('?').first;
    if (const {ApiConfig.sendOtpEP, ApiConfig.verifyOtpEP, ApiConfig.resendOtpEP, ApiConfig.imageListEP}.contains(path)) {
      return;
    }
    AppUtils.instance.handleUnauthenticatedSession(generation: generation);
  }
}
