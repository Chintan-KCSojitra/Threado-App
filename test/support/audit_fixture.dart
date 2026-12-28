import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:thredo/api/dio_helper.dart';
import 'package:thredo/res/strings.dart';
import 'package:thredo/utils/shared_preference_util.dart';

/// Mount the production widget tree without running main, Firebase or store checks.
/// The default adapter rejects every request. Individual cases supply a local stub.
class AuditFixture implements HttpClientAdapter {
  static const _paths = MethodChannel('plugins.flutter.io/path_provider');
  static const _screenshots = MethodChannel('screenshot_detector');
  static late Directory _mediaRoot;
  static const _connectivity = MethodChannel('dev.fluttercommunity.plus/connectivity');
  static const _changes = MethodChannel('dev.fluttercommunity.plus/connectivity_status');
  static final _messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  static late HttpClientAdapter _original;
  static late String _baseUrl;

  static Future<void> install() async {
    _original = DioHelper.dio.httpClientAdapter;
    _baseUrl = DioHelper.dio.options.baseUrl;
    DioHelper.dio
      ..httpClientAdapter = AuditFixture()
      ..options.baseUrl = 'https://fixture.invalid/';
    _mediaRoot = await Directory.systemTemp.createTemp('threado_fixture_');
    bindChannels();
    SharedPreferences.setMockInitialValues({kPrefIsLogin: true, kPrefAppLocaleCode: 'en'});
    const user = {'user_id': 'fixture-a', 'access_token': 'fixture-a-only', 'token_type': 'Bearer'};
    FlutterSecureStorage.setMockInitialValues({kPrefUserData: jsonEncode(user), kPrefDeviceToken: 'fixture-a-only'});
    await SharedPreferenceUtil.getInstance();
    await DioHelper.init();
  }

  // The widget binding clears handlers between tests. Reinstall them before
  // each case, including the path provider used by image prefetch.
  static void bindChannels() {
    _messenger.setMockMethodCallHandler(_connectivity, (_) async => <String>['none']);
    _messenger.setMockMethodCallHandler(_changes, (_) async => null);
    _messenger.setMockMethodCallHandler(_screenshots, (_) async => null);
    _messenger.setMockMethodCallHandler(_paths, (call) async {
      switch (call.method) {
        case 'getTemporaryDirectory':
        case 'getApplicationSupportDirectory':
        case 'getApplicationCacheDirectory':
          return _mediaRoot.path;
        default:
          throw MissingPluginException('Unexpected fixture path request.');
      }
    });
  }

  static Future<void> dispose() async {
    DioHelper.dio
      ..httpClientAdapter = _original
      ..options.baseUrl = _baseUrl;
    _messenger.setMockMethodCallHandler(_connectivity, null);
    _messenger.setMockMethodCallHandler(_changes, null);
    _messenger.setMockMethodCallHandler(_screenshots, null);
    _messenger.setMockMethodCallHandler(_paths, null);
    if (await _mediaRoot.exists()) await _mediaRoot.delete(recursive: true);
  }

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) {
    throw StateError('No offline response was configured for this scenario.');
  }

  @override
  void close({bool force = false}) {}
}
