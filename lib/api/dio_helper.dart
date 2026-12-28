import 'package:dio/dio.dart';
import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';
import 'package:flutter/foundation.dart';

import '../app_config.dart';
import '../res/strings.dart';
import '../utils/shared_preference_util.dart';
import 'app_interceptor.dart';

class DioHelper {
  static bool _initialized = false;

  static final Dio dio = Dio()
    ..transformer = BackgroundTransformer()
    ..options = BaseOptions(
      connectTimeout: const Duration(seconds: 120),
      receiveTimeout: const Duration(seconds: 120),
      sendTimeout: const Duration(seconds: 120),
      baseUrl: ApiConfig.baseUrl,
    );

  static Future<void> init() async {
    if (_initialized) return;
    final interceptors = <Interceptor>[
      AppInterceptor(),
      DioCacheInterceptor(options: _cache),
    ];
    if (kDebugMode) interceptors.insert(0, _RequestDiagnostics());
    dio.interceptors.addAll(interceptors);
    SharedPreferenceUtil.sessionChanges.addListener(_cancelPending);
    _initialized = true;
  }

  static final _cache = CacheOptions(
    store: MemCacheStore(maxSize: 10485760, maxEntrySize: 1048576),
    policy: CachePolicy.noCache,
  );
  static final _pending = <CancelToken>{};

  static void _cancelPending() {
    for (final token in _pending.toList(growable: false)) {
      token.cancel('Session changed');
    }
  }

  static Future<Response<dynamic>> postData({
    required final String url,
    final Map<dynamic, dynamic>? data,
    final FormData? formData,
    final bool isHeader = false,
    final bool isLanguage = true,
    final bool enableCache = false,
    final Duration? cacheDuration,
    final CachePolicy cachePolicy = CachePolicy.refresh,
    final bool forceRefresh = false,
  }) => _request(
    'POST',
    url,
    data: formData ?? data,
    isHeader: isHeader,
    isLanguage: isLanguage,
    enableCache: enableCache,
    cacheDuration: cacheDuration,
    cachePolicy: cachePolicy,
    forceRefresh: forceRefresh,
  );

  static Future<Response<dynamic>> deleteData({
    required final String url,
    final Map<dynamic, dynamic>? data,
    final bool isHeader = false,
    final bool isLanguage = true,
    final bool enableCache = false,
    final Duration? cacheDuration,
    final CachePolicy cachePolicy = CachePolicy.refresh,
    final bool forceRefresh = false,
  }) => _request(
    'DELETE',
    url,
    data: data,
    isHeader: isHeader,
    isLanguage: isLanguage,
    enableCache: enableCache,
    cacheDuration: cacheDuration,
    cachePolicy: cachePolicy,
    forceRefresh: forceRefresh,
  );

  static Future<Response<dynamic>> putData({
    required final String url,
    required final Map<String, dynamic> data,
    final Map<String, dynamic>? query,
    final String? token,
  }) => _request(
    'PUT',
    url,
    data: data,
    query: query,
    headers: {'X-Authorization': token ?? ''},
  );

  static Future<Response<dynamic>> getData({
    required final String url,
    final Map<String, dynamic>? query,
    final bool isHeader = false,
    final bool enableCache = true,
    final Duration? cacheDuration,
    final CachePolicy cachePolicy = CachePolicy.refresh,
    final bool forceRefresh = false,
  }) => _request(
    'GET',
    url,
    query: query,
    isHeader: isHeader,
    enableCache: enableCache,
    cacheDuration: cacheDuration,
    cachePolicy: cachePolicy,
    forceRefresh: forceRefresh,
  );

  static Future<Response<dynamic>> _request(
    String method,
    String url, {
    Object? data,
    Map<String, dynamic>? query,
    Map<String, dynamic>? headers,
    bool isHeader = false,
    bool isLanguage = true,
    bool enableCache = false,
    Duration? cacheDuration,
    CachePolicy cachePolicy = CachePolicy.refresh,
    bool forceRefresh = false,
  }) async {
    final generation = SharedPreferenceUtil.generation;
    final language = AppConfig.defaultLanguage;
    final token = isHeader ? SharedPreferenceUtil.getString(kPrefDeviceToken) : '';
    final request = RequestOptions(path: url, method: method);
    if (isHeader && (!SharedPreferenceUtil.isAuthenticated || token.isEmpty)) {
      throw AppInterceptor.cancelled(request);
    }

    // No account data or failed mutation can be supplied by an older cache hit.
    // Future public GETs may opt in, scoped to this generation and locale.
    final cacheable = method == 'GET' && !isHeader && enableCache && !forceRefresh;
    final options = cacheable
        ? _cache.copyWith(
            policy: cachePolicy,
            maxStale: cacheDuration ?? const Duration(seconds: 30),
            keyBuilder: ({required Uri url, Map<String, String>? headers, Object? body}) =>
                '$generation:$language:${CacheOptions.defaultCacheKeyBuilder(url: url)}',
          )
        : _cache;
    final cancelToken = CancelToken();
    _pending.add(cancelToken);
    const limit = Duration(seconds: 120);
    try {
      final response = await dio.request<dynamic>(
        url,
        data: data,
        queryParameters: query,
        cancelToken: cancelToken,
        options: Options(
          method: method,
          extra: {
            ...options.toExtra(),
            'header': isHeader,
            AppInterceptor.generationKey: generation,
          },
          headers: {
            ...?headers,
            if (isLanguage || isHeader) ApiConfig.acceptLanguageKey: language,
            if (isHeader) ApiConfig.authorizationTokenKey: 'Bearer $token',
          },
          validateStatus: (status) => status != null && status < 500,
          connectTimeout: const Duration(seconds: 30),
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 30),
          contentType: data is FormData ? Headers.multipartFormDataContentType : Headers.jsonContentType,
          responseType: ResponseType.json,
          followRedirects: true,
          maxRedirects: 5,
        ),
      ).timeout(limit, onTimeout: () {
        cancelToken.cancel('Request deadline exceeded');
        throw DioException.receiveTimeout(timeout: limit, requestOptions: request);
      });
      if (generation != SharedPreferenceUtil.generation ||
          ((isHeader || isLanguage) && language != AppConfig.defaultLanguage)) {
        throw AppInterceptor.cancelled(response.requestOptions);
      }
      return response;
    } finally {
      _pending.remove(cancelToken);
    }
  }
}

/// Only local counters, elapsed time, HTTP status and Dio error categories are safe here.
class _RequestDiagnostics extends Interceptor {
  int _nextId = 0;
  static const _key = 'threado.requestTiming';

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    options.extra[_key] = (++_nextId, Stopwatch()..start());
    handler.next(options);
  }

  void _finish(RequestOptions options, int? status, DioExceptionType? type) {
    final timing = options.extra.remove(_key);
    if (timing is (int, Stopwatch)) {
      timing.$2.stop();
      debugPrint('HTTP #${timing.$1} ${status ?? type?.name ?? 'unknown'} ${timing.$2.elapsedMilliseconds}ms');
    }
  }

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    _finish(response.requestOptions, response.statusCode, null);
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _finish(err.requestOptions, err.response?.statusCode, err.type);
    handler.next(err);
  }
}
